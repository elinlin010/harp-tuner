# App Store product page header and search results art
# (store/creative_assets/, rendered by tool/store_screenshots/generate.sh),
# placed on the App Store version being submitted through the App Store
# Connect API's asset library, so it goes to App Review with that version.
#
# Apple's API can place art only on a version that is still being edited: an
# approved version can't take new placements, and library art can't be sent
# to review on its own. So art changes ship with the next release.
#
# For each listing language with art (header_<theme>_<app locale>.png and
# search_results_<theme>_<app locale>.png):
#   1. find the image in the app's asset library by its reference name, which
#      carries the file's content hash ("header_maple_ko.png 3f9a1c2b7d4e"),
#      or reserve, upload and commit it (POST /v1/appAssetLibraryImages);
#   2. if the version localization already shows that image, leave it;
#      otherwise delete the placement it inherited from the live version and
#      place the new image (POST /v1/appAssetLibraryPlacements).
#
# Nothing here may stop a release: every failure is reported and the release
# goes on with whatever art the version already had.

require 'digest'
require 'json'
require 'net/http'
require 'uri'

module StoreArt
  ART_DIR = File.expand_path('../store/creative_assets', __dir__)
  THEME = 'maple' # light, the default for new installs; one theme for both slots
  API = 'https://api.appstoreconnect.apple.com'
  # File prefix in store/creative_assets/ => asset library placement type.
  SLOTS = {
    'header' => 'PRODUCT_PAGE_HEADER_ASSET',
    'search_results' => 'APP_STORE_SEARCH_RESULTS_ASSET'
  }.freeze
  # Image states that can't be placed (anything else is in the library and usable).
  UNUSABLE = %w[AWAITING_UPLOAD FAILED REJECTED ARCHIVED].freeze

  class ApiError < StandardError; end

  module_function

  # The art file for an App Store listing language and slot, or nil.
  # `app_locale` maps the listing language to the app locale (en-GB → en).
  def file_for(slot, app_locale)
    path = File.join(ART_DIR, "#{slot}_#{THEME}_#{app_locale}.png")
    File.exist?(path) ? path : nil
  end

  # Library reference name: file name plus the first 12 hex digits of its
  # SHA-256, so changed art is uploaded again and unchanged art is reused.
  def reference_name(path)
    "#{File.basename(path)} #{Digest::SHA256.file(path).hexdigest[0, 12]}"
  end

  # Places the art on every localization of `version` (a
  # Spaceship::ConnectAPI::AppStoreVersion still being edited).
  # `app_locale_for` turns a listing language into an app locale.
  # With dry_run, only reports what it would do.
  def place!(app_id:, version:, app_locale_for:, dry_run: false, log: FastlaneCore::UI)
    localizations = version.get_app_store_version_localizations
    wanted = localizations.flat_map do |loc|
      SLOTS.filter_map do |slot, type|
        path = file_for(slot, app_locale_for.call(loc.locale))
        path && { localization: loc, slot: slot, type: type, path: path }
      end
    end
    missing = localizations.map(&:locale) - wanted.map { |w| w[:localization].locale }.uniq
    log.important("Store art: no art for #{missing.sort.join(', ')}") unless missing.empty?
    return if wanted.empty?

    library = get("/v1/apps/#{app_id}/assetLibrary")['data']
    library = library.first if library.is_a?(Array)
    raise ApiError, 'no asset library for this app' unless library

    images = library_images(library['id'])
    groups = {} # placement type => [placement groups], learned from placements and reference data

    wanted.each do |w|
      loc = w[:localization]
      label = "#{loc.locale} #{w[:slot]}"
      begin
        ref = reference_name(w[:path])
        current = get("/v1/appStoreVersionLocalizations/#{loc.id}/placements",
                      'filter[placementType]' => w[:type], 'include' => 'image')
        placements = current['data'] || []
        placed_refs = (current['included'] || [])
                      .select { |i| i['type'] == 'appAssetLibraryImages' }
                      .to_h { |i| [i['id'], i.dig('attributes', 'referenceName')] }
        placed = placements.map { |p| [p, p.dig('relationships', 'image', 'data', 'id')] }
        placements.each { |p| (groups[w[:type]] ||= []) << p.dig('attributes', 'placementGroup') }

        if placed.any? && placed.all? { |_, image_id| placed_refs[image_id] == ref }
          log.message("Store art: #{label} already shows #{ref}")
          next
        end
        if dry_run
          log.message("Store art (dry run): would place #{ref} on #{label}, replacing #{placed.size} placement(s)")
          next
        end

        targets = placed.map { |p, _| p.dig('attributes', 'placementGroup') }.compact.uniq
        targets = placement_groups(w[:type], groups) if targets.empty?
        raise ApiError, "no placement group known for #{w[:type]}" if targets.empty?
        image = images[ref] ||= upload(library['id'], w[:path], ref, log)

        placed.each { |p, _| delete("/v1/appAssetLibraryPlacements/#{p['id']}") }
        begin
          targets.each { |group| create_placement(image['id'], loc.id, w[:type], group) }
        rescue StandardError
          # Put back what was there, so the page doesn't lose its art.
          placed.each do |p, image_id|
            next unless image_id
            create_placement(image_id, loc.id, w[:type], p.dig('attributes', 'placementGroup')) rescue nil
          end
          raise
        end
        log.success("Store art: #{label} → #{ref}")
      rescue StandardError => e
        log.important("Store art: #{label} not changed: #{e.message}")
      end
    end
  end

  # { reference name => image } for the library's creative images that can be placed.
  def library_images(library_id)
    out = {}
    path = "/v1/appAssetLibraries/#{library_id}/images"
    query = { 'filter[category]' => 'CREATIVE_ASSETS', 'limit' => '200' }
    loop do
      page = get(path, query)
      (page['data'] || []).each do |image|
        attrs = image['attributes'] || {}
        next if UNUSABLE.include?(attrs['state']) || attrs['referenceName'].to_s.empty?
        out[attrs['referenceName']] ||= image
      end
      nxt = page.dig('links', 'next')
      break unless nxt
      uri = URI(nxt)
      path = uri.path
      query = URI.decode_www_form(uri.query.to_s).to_h
    end
    out
  end

  # Reserves, uploads and commits one image; waits until App Store Connect
  # has processed it. Returns the image resource.
  def upload(library_id, path, ref, log)
    bytes = File.binread(path)
    reserved = post('/v1/appAssetLibraryImages', {
      data: {
        type: 'appAssetLibraryImages',
        attributes: { fileName: File.basename(path), fileSize: bytes.bytesize,
                      category: 'CREATIVE_ASSETS', referenceName: ref },
        relationships: { assetLibrary: { data: { type: 'appAssetLibraries', id: library_id } } }
      }
    })['data']
    (reserved.dig('attributes', 'uploadOperations') || []).each do |op|
      part = bytes.byteslice(op['offset'].to_i, op['length'].to_i)
      headers = (op['requestHeaders'] || []).to_h { |h| [h['name'], h['value']] }
      send_bytes(op['method'] || 'PUT', op['url'], part, headers)
    end
    patch("/v1/appAssetLibraryImages/#{reserved['id']}", {
      data: { type: 'appAssetLibraryImages', id: reserved['id'], attributes: { uploaded: true } }
    })
    log.message("Store art: uploaded #{ref}, waiting for App Store Connect to process it")
    deadline = Time.now + 600
    loop do
      image = get("/v1/appAssetLibraryImages/#{reserved['id']}")['data']
      state = image.dig('attributes', 'state')
      if state == 'FAILED'
        details = (image.dig('attributes', 'stateDetails') || []).map { |d| d['code'] || d['message'] }
        raise ApiError, "#{ref} failed processing: #{details.join(', ')}"
      end
      return image unless %w[AWAITING_UPLOAD UPLOAD_COMPLETE].include?(state)
      raise ApiError, "#{ref} still #{state} after 10 minutes" if Time.now > deadline
      sleep(10)
    end
  end

  # Placement groups for a type: those seen on other localizations' placements,
  # else the reference data's group limits for that type.
  def placement_groups(type, seen)
    known = (seen[type] || []).compact.uniq
    return known unless known.empty?

    @ref_groups ||= begin
      ref = get('/v1/appAssetLibraryRefData')['data']
      ref = ref.first if ref.is_a?(Array)
      features = ref&.dig('attributes', 'features') || []
      features.flat_map { |f| f['placementPolicies'] || [] }
              .group_by { |p| p['placementType'] }
              .transform_values { |ps| ps.flat_map { |p| (p['groupLimits'] || []).flat_map { |g| g['groupIds'] || [] } }.uniq }
    end
    seen[type] = @ref_groups[type] || []
  end

  def create_placement(image_id, localization_id, type, group)
    attributes = { placementType: type }
    attributes[:placementGroup] = group if group
    post('/v1/appAssetLibraryPlacements', {
      data: {
        type: 'appAssetLibraryPlacements',
        attributes: attributes,
        relationships: {
          image: { data: { type: 'appAssetLibraryImages', id: image_id } },
          appStoreVersionLocalization: { data: { type: 'appStoreVersionLocalizations', id: localization_id } }
        }
      }
    })
  end

  # ── HTTP ──────────────────────────────────────────────────────────────────

  def token
    t = Spaceship::ConnectAPI.token
    raise ApiError, 'no App Store Connect API token' unless t
    t.refresh! if t.expired?
    t.text
  end

  def get(path, query = {})
    uri = URI(API + path)
    uri.query = URI.encode_www_form(query) unless query.empty?
    request(Net::HTTP::Get.new(uri))
  end

  def post(path, body)
    req = Net::HTTP::Post.new(URI(API + path))
    req.body = JSON.generate(body)
    request(req)
  end

  def patch(path, body)
    req = Net::HTTP::Patch.new(URI(API + path))
    req.body = JSON.generate(body)
    request(req)
  end

  def delete(path)
    request(Net::HTTP::Delete.new(URI(API + path)))
  end

  def request(req)
    req['Authorization'] = "Bearer #{token}"
    req['Content-Type'] = 'application/json' if req.body
    uri = req.uri
    res = Net::HTTP.start(uri.host, uri.port, use_ssl: true, read_timeout: 120) { |http| http.request(req) }
    unless res.is_a?(Net::HTTPSuccess)
      errors = (JSON.parse(res.body)['errors'] rescue nil) || []
      detail = errors.map { |e| [e['code'], e['detail']].compact.join(': ') }.join('; ')
      raise ApiError, "#{req.method} #{uri.path}: HTTP #{res.code} #{detail}".strip
    end
    res.body.to_s.empty? ? {} : JSON.parse(res.body)
  end

  # Upload operation: raw bytes to Apple's upload URL, without the API token.
  def send_bytes(method, url, bytes, headers)
    uri = URI(url)
    klass = Net::HTTP.const_get(method.capitalize)
    req = klass.new(uri)
    headers.each { |k, v| req[k] = v }
    req.body = bytes
    res = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https', read_timeout: 300) { |http| http.request(req) }
    raise ApiError, "upload to #{uri.host}: HTTP #{res.code}" unless res.is_a?(Net::HTTPSuccess)
  end
end
