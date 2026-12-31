#!/usr/bin/env node
// Weekly growth metrics for Harpie (App Store, Google Play, Firebase).
// Run by .github/workflows/metrics.yml; setup in plan/METRICS-SETUP.md.
//
//   node tool/metrics/fetch.mjs --out <dir>                 full run for last week
//   node tool/metrics/fetch.mjs --out <dir> --week 2026-11-23   a given Mon–Sun week
//   node tool/metrics/fetch.mjs --out <dir> --reviews-only  only collect new reviews
//   (backfill: run with --week for each older Monday; the workflow's
//   backfill_weeks input does this, oldest first)
//   node tool/metrics/fetch.mjs --out <dir> --asc-snapshot  fill past iOS weeks from
//   Apple's one-time history snapshot (first run requests it; run again later)
//   node tool/metrics/fetch.mjs --out <dir> --daily [--daily-from D] [--daily-to D]
//   one row per day and store into data/daily.json (default: the last 14 days up to
//   yesterday; the workflow's daily_from input backfills further)
//
// <dir> is a checkout of the PRIVATE metrics repo. This repo is public, and so
// are its Actions logs: this script never prints a metric, a review or a
// feedback message. It prints one status line per source; error details go to
// <dir>/weeks/<week>/status.json.
//
// Output (rows are what the dashboard's datasets read; history is merged):
//   data/kpis.json       one row per week × platform
//   data/daily.json      one row per day × platform: store traffic, downloads, revenue,
//                        uninstalls and Firebase users (written by --daily)
//   data/countries.json  week × platform × country: product page views, downloads
//   data/sources.json    week × platform × traffic source
//   (kpis.json also has revenue_net_usd, paid_units, refund_units, avg_customer_price_usd)
//   data/languages.json  week × platform × country × device language: app users
//                        (Firebase Analytics), for deciding which languages to add
//   data/funnel.json     week × platform × step (new users, from Firebase Analytics)
//   data/tuning.json     week × platform × harp × mode × outcome: tuning sessions
//                        (mode `mixed` = both modes used; see tuning_modes.json)
//   data/tuning_modes.json  week × platform × harp × mode × outcome: sessions that
//                        used each mode (auto / reference; a session using both
//                        counts once in each), outcome within that mode
//   data/layouts.json    week × platform: which tuner layout people use and switch to
//                        (app 1.6.0+). kind `tuning_users` = users who tuned with the
//                        layout (user property `layout`, set at every tuning start);
//                        kind `switch` = layout_changed by layout picked × source
//                        (offer | settings | switch_back); kind `offer` =
//                        layout_offer_answered by choice (try | not_now | dismissed)
//   data/app_themes.json the last 28 days × platform × theme: which themes people use and pick;
//                        replaced by every --daily run that reaches yesterday, leaves out versions
//                        still in testing. Row: from, to, platform, kind, by, value, theme,
//                        automated, users. kind `use` = active users whose app had the theme (user
//                        property `theme`: set at app open from 2.0.2, at tuning start from 1.5.3);
//                        `tuned` = users who tuned with it; `picked` / `left` = users who changed to
//                        / away from it in the theme picker (theme_changed, every try counts);
//                        `dark_switch` = users who got it from the dark-mode switch. by `all` for
//                        every kind; `use` and `picked` also by `version`, `language` (device
//                        language), `country` and `layout` (classic | device; up to 2.0.3 it is
//                        "(not set)" until the user has tuned or switched layout), named in
//                        `value`. Someone with two themes counts once in each, so don't add users
//                        up. `automated` = probably not a person: see isAutomatedModel. Nobody
//                        chose Maple (new installs) or Linen (installs from before the wood
//                        themes) just by having it: those are the defaults
//   data/retention.json  cohort week × platform × weeks later
//   data/versions.json   week × platform × app version: active users; `testing` = the
//                        version is newer than the newest v<version> tag, so not in the
//                        stores yet (its users are testers and Play's pre-launch devices)
//   data/versions_daily.json  day × platform × app version: active users and `testing` (Firebase
//                        Analytics, written by --daily)
//   data/tuning_versions_daily.json  day × platform × app version: users who tuned, tuning sessions
//                        and how they ended (in_tune | heard | silent | short, see
//                        lib/services/tuning_analytics.dart; `unknown` = sent before GA4 kept the
//                        outcome), and `testing` (written by --daily)
//   data/tuning_versions.json  the last 90 days × platform × app version: the same, plus
//                        users_in_tune (users with at least one in-tune session). by `all`, and by
//                        `harp`, `mode`, `layout` and `install_cohort`, named in `value`. Someone who
//                        updated counts in both versions, so don't add users up. Replaced by every
//                        --daily run that reaches yesterday
//   data/tuning_phones.json  the last 90 days × phone × app version × harp: sessions by outcome, so a
//                        rate can be read without the few phones that retry again and again, and one
//                        phone can be compared before and after an update. A `phone` is a number
//                        given to each device model + country + day of first use (GA4 has no user
//                        id), numbered afresh every run. `tester` = the phone tuned on a build that
//                        never reached the stores (TestFlight, Play internal testing). Replaced
//                        like tuning_versions.json
//   data/tuning_details.json  the last 28 days × platform × app version, replaced by every --daily run
//                        that reaches yesterday, versions still in testing left out. Row: from, to,
//                        platform, version, kind, harp, value, events, users. kind `start` = tuning
//                        sessions by how listening began (tuning_start: tap | auto = by itself on
//                        opening, counted only once a note is heard; app 2.1.0+). Coming back to an app
//                        left listening starts a new session with the same value, so `tap` events are
//                        more than the taps: compare users. `listen_switch` = "Listen on open" turned
//                        on | off in Settings (every change counts). `strings` = sessions with at least
//                        one string in tune, by how many different ones, per harp (lever | pedal; none =
//                        semitones, not strings); harp is null for the other kinds. Events without the
//                        value (older apps, or from before GA4 kept it, Dec 31, 2026) are left
//                        out. Someone with two values or versions counts once in each, so don't add
//                        users up
//   data/crashes_daily.json  day × platform: Crashlytics crash-free users and sessions, crashes,
//                        non-fatal errors and ANRs (written by --daily; Crashlytics keeps 90 days)
//   data/crash_versions_daily.json  day × platform × app version: Crashlytics crashes, crashed
//                        users and users (written by --daily)
//   data/crash_issues.json  the top Crashlytics issues of the last 7 and 28 days, per platform,
//                        replaced by every --daily run
//   data/devices_daily.json  day × platform × device type (phone / tablet / desktop = Mac / other):
//                        App Store downloads (sales report), page views, sessions, deletions and
//                        crashes (iOS analytics); Firebase users, tuning sessions, in-tune sessions;
//                        Crashlytics crashes and users who crashed per form factor (written by --daily;
//                        Firebase rows leave out versions still in testing)
//   data/device_models.json  the last 28 days' device models: Firebase users and tuning sessions,
//                        Crashlytics crashes; replaced by every --daily run that reaches yesterday
//   data/retention_devices.json  cohort week × platform × device type × weeks later (Firebase,
//                        last eight weekly cohorts, replaced by every --daily run)
//   data/reviews.json    every store review seen (accumulated daily; Play's API
//                        only serves the last 7 days)
//   weeks/<week>/feedback.json  that week's reviews + in-app feedback, for the report
//   weeks/<week>/status.json    per-source ok / error / notes
//   latest.json          {week, generatedAt}
//
// No npm dependencies: JWTs are signed with node:crypto, gzip via node:zlib.

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import zlib from 'node:zlib';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

// ---- Config -------------------------------------------------------------------
const env = process.env;
const CFG = {
  ascKeyId: env.ASC_KEY_ID,
  ascIssuer: env.ASC_ISSUER_ID,
  ascKeyP8: env.ASC_KEY_P8_BASE64 ? Buffer.from(env.ASC_KEY_P8_BASE64, 'base64').toString('utf8') : env.ASC_KEY_P8,
  ascAppId: env.ASC_APP_ID || '6761980826',
  ascVendor: env.ASC_VENDOR_NUMBER || '',
  ratingStorefronts: (env.ASC_RATING_STOREFRONTS || 'us,gb,ca,au,de,at,ch,fr,it,tw,hk,cn,jp').split(',').map((s) => s.trim()).filter(Boolean),
  playKey: env.PLAY_SERVICE_ACCOUNT_JSON ? JSON.parse(env.PLAY_SERVICE_ACCOUNT_JSON) : null,
  playPackage: env.PLAY_PACKAGE || 'com.career010.harpie',
  playBucket: (env.PLAY_REPORTS_BUCKET || '').replace(/^gs:\/\//, '').replace(/\/.*$/, ''),
  fbKey: env.FIREBASE_SERVICE_ACCOUNT_JSON ? JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON) : null,
  fbProject: env.FIREBASE_PROJECT || 'harpie-app',
  // Firebase app IDs (Crashlytics reports are per app).
  crashlyticsApps: {
    ios: env.FIREBASE_IOS_APP_ID || '1:125023640622:ios:cbf16ef5e60895fa8613bf',
    android: env.FIREBASE_ANDROID_APP_ID || '1:125023640622:android:4771572fe6ca74e28613bf',
  },
  ga4Property: env.GA4_PROPERTY_ID || '',
};

const args = process.argv.slice(2);
const argVal = (k) => { const i = args.indexOf(k); return i >= 0 ? args[i + 1] : null; };
const OUT = argVal('--out');
if (!OUT) { console.error('usage: fetch.mjs --out <metrics repo checkout> [--week YYYY-MM-DD] [--reviews-only]'); process.exit(2); }
const REVIEWS_ONLY = args.includes('--reviews-only');
const ASC_SNAPSHOT = args.includes('--asc-snapshot');
const DAILY = args.includes('--daily');

// ---- Dates (weeks run Monday–Sunday) -------------------------------------------
const DAY = 864e5;
const iso = (d) => d.toISOString().slice(0, 10);
const parseDay = (s) => new Date(`${s}T00:00:00Z`);
const addDays = (s, n) => iso(new Date(parseDay(s).getTime() + n * DAY));
function lastCompleteWeek(now = new Date()) {
  const today = parseDay(iso(now));
  const dow = (today.getUTCDay() + 6) % 7; // Monday = 0
  return addDays(iso(today), -dow - 7);
}
const WEEK = argVal('--week') || lastCompleteWeek();
if (!/^\d{4}-\d{2}-\d{2}$/.test(WEEK) || parseDay(WEEK).getUTCDay() !== 1) {
  console.error(`--week must be a Monday (YYYY-MM-DD), got ${WEEK}`); process.exit(2);
}
const WEEK_END = addDays(WEEK, 6);
// A backfill (--week for an older week) mustn't move latest.json back or
// stamp today's App Store rating on an old week.
const IS_LATEST_WEEK = WEEK >= lastCompleteWeek();
const inWeek = (day) => day >= WEEK && day <= WEEK_END;

// ---- Small helpers ---------------------------------------------------------------
const b64url = (o) => Buffer.from(typeof o === 'string' ? o : JSON.stringify(o)).toString('base64url');
const readJson = (p, dflt) => { try { return JSON.parse(fs.readFileSync(p, 'utf8')); } catch { return dflt; } };
const writeJson = (p, v) => { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, JSON.stringify(v, null, 1) + '\n'); };
const num = (v) => { if (v == null || v === '') return null; const n = Number(String(v).replace(/[,%]/g, '')); return Number.isFinite(n) ? n : null; };
const sum = (rows, f) => rows.reduce((a, r) => a + (num(f(r)) || 0), 0);
// App versions: 1.10.0 after 1.9.2. Anything but digits and dots is not a store version.
const isStoreVersion = (v) => /^\d+(\.\d+)*$/.test(String(v ?? ''));
const versionCmp = (a, b) => {
  const pa = a.split('.').map(Number), pb = b.split('.').map(Number);
  for (let i = 0; i < Math.max(pa.length, pb.length); i++) if ((pa[i] ?? 0) !== (pb[i] ?? 0)) return (pa[i] ?? 0) - (pb[i] ?? 0);
  return 0;
};
// The newest released version: the highest v<version> tag of this repo (the Release workflow
// tags a version once the stores took it). Null when git can't tell; rows then get no `testing`.
const NEWEST_RELEASE = (() => {
  try {
    const out = execFileSync('git', ['ls-remote', '--tags', '--refs', 'origin', 'v*'],
      { cwd: path.dirname(fileURLToPath(import.meta.url)), encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'], timeout: 30000 });
    return out.split('\n').map((l) => l.split('refs/tags/v')[1]?.trim()).filter(isStoreVersion).sort(versionCmp).at(-1) ?? null;
  } catch { return null; }
})();
// Marks app versions that aren't in the stores yet, so the dashboard doesn't read their users as customers.
const markTesting = (rows) => (NEWEST_RELEASE ? rows.map((r) => ({ ...r,
  testing: isStoreVersion(r.version) && versionCmp(String(r.version), NEWEST_RELEASE) > 0 })) : rows);
// Went to TestFlight and Play's internal testing, then shipped as 2.0.0. A tag can't tell.
const TESTING_ONLY = ['1.6.0'];
const round = (v, d = 4) => (v == null ? null : Math.round(v * 10 ** d) / 10 ** d);
// Device type from a store's or Firebase's device name: App Store "iPhone" / "iPad" / "Desktop"
// (Mac), Firebase deviceCategory "mobile" / "tablet" / "desktop", Crashlytics form factor.
function deviceType(v) {
  const s = String(v ?? '').toLowerCase();
  if (!s || s === '(not set)') return null;
  if (/ipad|tablet/.test(s)) return 'tablet';
  if (/iphone|ipod|mobile|phone/.test(s)) return 'phone';
  if (/desktop|mac/.test(s)) return 'desktop';
  return 'other';
}

class HttpError extends Error {}
async function http(url, opts = {}, kind = 'json') {
  const res = await fetch(url, opts);
  if (!res.ok) {
    const text = await res.text().catch(() => '');
    // API error bodies describe the request, not the data; keep them short.
    throw new HttpError(`${res.status} ${url.split('?')[0]}: ${text.slice(0, 800)}`);
  }
  if (kind === 'json') return res.json();
  return Buffer.from(await res.arrayBuffer());
}

function decodeText(buf) {
  if (buf[0] === 0x1f && buf[1] === 0x8b) buf = zlib.gunzipSync(buf);
  if (buf[0] === 0xff && buf[1] === 0xfe) return buf.subarray(2).toString('utf16le');
  if (buf[0] === 0xef && buf[1] === 0xbb && buf[2] === 0xbf) return buf.subarray(3).toString('utf8');
  return buf.toString('utf8');
}

// CSV/TSV with quoted fields → array of objects keyed by header.
function parseDelimited(text, delim) {
  const rows = [];
  let row = [], field = '', q = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (q) {
      if (c === '"') { if (text[i + 1] === '"') { field += '"'; i++; } else q = false; } else field += c;
    } else if (c === '"') q = true;
    else if (c === delim) { row.push(field); field = ''; }
    else if (c === '\n' || c === '\r') {
      if (c === '\r' && text[i + 1] === '\n') i++;
      row.push(field); field = '';
      if (row.length > 1 || row[0] !== '') rows.push(row);
      row = [];
    } else field += c;
  }
  if (field !== '' || row.length) { row.push(field); rows.push(row); }
  if (!rows.length) return [];
  const head = rows[0].map((h) => h.trim());
  return rows.slice(1).map((r) => Object.fromEntries(head.map((h, i) => [h, (r[i] ?? '').trim()])));
}

// Column lookup that survives renamed headers: exact names first, then a
// case-insensitive substring match.
function col(row, ...names) {
  for (const n of names) if (n in row) return row[n];
  const keys = Object.keys(row);
  for (const n of names) {
    const k = keys.find((k) => k.toLowerCase().includes(n.toLowerCase()));
    if (k) return row[k];
  }
  return undefined;
}

// Country as an ISO 3166 alpha-2 code. Play and the sales report give codes;
// Apple's analytics reports may give names. Unknown values pass through.
const REGION_CODES = (() => {
  const names = new Intl.DisplayNames(['en'], { type: 'region' });
  const map = new Map();
  for (let a = 65; a <= 90; a++) for (let b = 65; b <= 90; b++) {
    const code = String.fromCharCode(a, b);
    try { const n = names.of(code); if (n && n !== code) map.set(n.toLowerCase(), code); } catch { /* not a region */ }
  }
  return map;
})();
function countryCode(v) {
  const t = String(v ?? '').trim();
  if (!t) return t;
  if (/^[A-Za-z]{2}$/.test(t)) return t.toUpperCase();
  return REGION_CODES.get(t.toLowerCase()) || t;
}

// ---- Money -----------------------------------------------------------------------------------
// Amounts are kept in USD for totals. Rates are for the week's last day (cached); if no source
// has a rate the USD figure is left null, never guessed.
const fxCache = new Map();
// The ECB's set (Frankfurter) has no rate for currencies like TWD or AED, so a daily open
// dataset with all of them is tried next (jsDelivr, then its Pages mirror). Both give units of
// currency per 1 USD for the day, or the last day before it on weekends.
async function usdRate(day, c) {
  try {
    const j = await http(`https://api.frankfurter.dev/v1/${day}?base=USD&symbols=${c}`);
    if (j.rates?.[c]) return j.rates[c];
  } catch { /* currency not in the ECB set, or the service is down */ }
  for (const base of [`https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@${day}/v1/currencies/usd.json`,
    `https://${day}.currency-api.pages.dev/v1/currencies/usd.json`]) {
    try {
      const j = await http(base);
      const r = j.usd?.[c.toLowerCase()];
      if (r) return r;
    } catch { /* try the next source */ }
  }
  return null;
}
async function fxToUsd(amount, currency, day = WEEK_END) {
  if (amount == null) return null;
  const c = String(currency || '').toUpperCase();
  if (!c || c === 'USD') return amount;
  const key = `${day}|${c}`;
  if (!fxCache.has(key)) fxCache.set(key, await usdRate(day, c));
  const rate = fxCache.get(key);
  return rate ? amount / rate : null;
}
// Sums amounts per currency, then converts each currency's total to USD.
async function totalUsd(byCurrency, notes, label, day = WEEK_END) {
  let usd = 0;
  for (const [c, amount] of byCurrency) {
    const v = await fxToUsd(amount, c, day);
    if (v == null) { notes.push(`${label}: no USD rate for ${c}; revenue in USD left empty for this ${day === WEEK_END ? 'week' : 'day'}.`); return null; }
    usd += v;
  }
  return round(usd, 2);
}
const currencyList = (m) => [...m].filter(([, v]) => v).map(([c, v]) => `${c} ${round(v, 2)}`).join('; ') || null;

// Minimal zip reader (stored or deflated entries) for Play's .zip report exports.
function unzipAll(buf) {
  const out = [];
  let end = buf.length - 22;
  while (end >= 0 && buf.readUInt32LE(end) !== 0x06054b50) end--;
  if (end < 0) throw new Error('not a zip file');
  let p = buf.readUInt32LE(end + 16);
  const n = buf.readUInt16LE(end + 10);
  for (let i = 0; i < n; i++) {
    if (buf.readUInt32LE(p) !== 0x02014b50) break;
    const method = buf.readUInt16LE(p + 10), csize = buf.readUInt32LE(p + 20);
    const nlen = buf.readUInt16LE(p + 28), xlen = buf.readUInt16LE(p + 30), clen = buf.readUInt16LE(p + 32);
    const local = buf.readUInt32LE(p + 42);
    const name = buf.toString('utf8', p + 46, p + 46 + nlen);
    const dataAt = local + 30 + buf.readUInt16LE(local + 26) + buf.readUInt16LE(local + 28);
    const raw = buf.subarray(dataAt, dataAt + csize);
    out.push({ name, data: method === 0 ? raw : zlib.inflateRawSync(raw) });
    p += 46 + nlen + xlen + clen;
  }
  return out;
}

// ---- Auth --------------------------------------------------------------------------
function ascToken() {
  if (!CFG.ascKeyId || !CFG.ascIssuer || !CFG.ascKeyP8) throw new Error('App Store Connect key not configured (ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8_BASE64)');
  const t = Math.floor(Date.now() / 1000);
  const unsigned = `${b64url({ alg: 'ES256', kid: CFG.ascKeyId, typ: 'JWT' })}.${b64url({ iss: CFG.ascIssuer, iat: t, exp: t + 1100, aud: 'appstoreconnect-v1' })}`;
  const sig = crypto.sign('sha256', Buffer.from(unsigned), { key: CFG.ascKeyP8, dsaEncoding: 'ieee-p1363' }).toString('base64url');
  return `${unsigned}.${sig}`;
}
const asc = (pathOrUrl, opts = {}, kind = 'json') => http(
  pathOrUrl.startsWith('http') ? pathOrUrl : `https://api.appstoreconnect.apple.com${pathOrUrl}`,
  { ...opts, headers: { authorization: `Bearer ${ascToken()}`, ...(opts.headers || {}) } }, kind);

const googleTokens = new Map();
async function googleToken(key, scope) {
  if (!key) throw new Error('service account not configured');
  const cacheKey = `${key.client_email} ${scope}`;
  if (googleTokens.has(cacheKey)) return googleTokens.get(cacheKey);
  const t = Math.floor(Date.now() / 1000);
  const unsigned = `${b64url({ alg: 'RS256', typ: 'JWT' })}.${b64url({ iss: key.client_email, scope, aud: 'https://oauth2.googleapis.com/token', iat: t, exp: t + 3600 })}`;
  const sig = crypto.sign('RSA-SHA256', Buffer.from(unsigned), key.private_key).toString('base64url');
  const tok = await http('https://oauth2.googleapis.com/token', {
    method: 'POST', headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${unsigned}.${sig}`,
  });
  googleTokens.set(cacheKey, tok.access_token);
  return tok.access_token;
}
async function google(key, scope, url, body) {
  const token = await googleToken(key, scope);
  return http(url, body === undefined
    ? { headers: { authorization: `Bearer ${token}` } }
    : { method: 'POST', headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' }, body: JSON.stringify(body) });
}

// ---- App Store: Analytics Reports API ---------------------------------------------------
// Needs a one-time ONGOING report request (created here if missing, which needs
// an Admin key); Apple starts delivering daily reports one to two days later.
// accessType ONGOING: daily reports from the request onward. ONE_TIME_SNAPSHOT:
// one delivery of past data, used once to backfill (--asc-snapshot).
async function ascAnalyticsRequest(notes, accessType = 'ONGOING') {
  const list = await asc(`/v1/apps/${CFG.ascAppId}/analyticsReportRequests?filter[accessType]=${accessType}&limit=10`);
  const live = list.data.find((r) => !r.attributes?.stoppedDueToInactivity);
  if (live) return { id: live.id, created: false };
  const made = await asc('/v1/analyticsReportRequests', {
    method: 'POST', headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ data: { type: 'analyticsReportRequests', attributes: { accessType },
      relationships: { app: { data: { type: 'apps', id: CFG.ascAppId } } } } }),
  });
  notes.push(accessType === 'ONGOING'
    ? 'Created the App Store analytics report request; Apple delivers the first reports in 1–2 days.'
    : 'Created the App Store history snapshot request; Apple prepares it within a day or two. Run the snapshot again then.');
  return { id: made.data.id, created: true };
}

async function ascReport(requestId, category, namePattern, notes, span = { from: WEEK, to: WEEK_END }) {
  const inSpan = (d) => d >= span.from && d <= span.to;
  let url = `/v1/analyticsReportRequests/${requestId}/reports?filter[category]=${category}&limit=200`;
  let report;
  const names = [];
  while (url && !report) {
    const page = await asc(url);
    for (const r of page.data) { names.push(r.attributes.name); if (namePattern.test(r.attributes.name)) { report = r; break; } }
    url = page.links?.next;
  }
  if (!report) { notes.push(`App Store report ${namePattern} not found in ${category} (have: ${names.join('; ')})`); return []; }

  // Daily instances processed during or shortly after the week.
  const instances = [];
  url = `/v1/analyticsReports/${report.id}/instances?filter[granularity]=DAILY&limit=200`;
  while (url) {
    const page = await asc(url);
    for (const i of page.data) {
      instances.push(i);
    }
    url = page.links?.next;
  }
  // Instances processed during or shortly after the span. A snapshot may date
  // all its instances on the day it was made; then every one is read.
  const near = instances.filter((i) => { const pd = i.attributes.processingDate; return pd >= span.from && pd <= addDays(span.to, 7); });
  instances.splice(0, instances.length, ...(near.length || !span.snapshot ? near : instances));
  // Per data date keep the rows of the latest-processed instance (no double counting).
  const byDate = new Map();
  for (const inst of instances.sort((a, b) => a.attributes.processingDate.localeCompare(b.attributes.processingDate))) {
    const segs = await asc(`/v1/analyticsReportInstances/${inst.id}/segments?limit=200`);
    const rows = [];
    for (const s of segs.data) {
      const buf = await http(s.attributes.url, {}, 'buf'); // pre-signed; no auth header
      rows.push(...parseDelimited(decodeText(buf), '\t'));
    }
    const dates = new Map();
    for (const r of rows) {
      const d = (col(r, 'Date') || '').slice(0, 10);
      if (!inSpan(d)) continue;
      if (!dates.has(d)) dates.set(d, []);
      dates.get(d).push(r);
    }
    for (const [d, rs] of dates) byDate.set(d, rs);
  }
  if (!instances.length) notes.push(`App Store "${report.attributes.name}": no daily reports for ${span.snapshot ? 'the snapshot' : 'this week'} yet.`);
  return [...byDate.values()].flat();
}

// App Store analytics rows → kpi fields, countries and sources. `days` is the
// number of days the rows cover (for the daily average of active devices).
function ascAggregate({ eng = [], dl = [], inst = [], ses = [], cr = [] }, days = 7) {
  const out = { kpi: {}, countries: new Map(), sources: new Map() };
  const add = (map, key, field, v) => {
    if (!key) return;
    const o = map.get(key) || { page_views: 0, downloads: 0 };
    o[field] += num(v) || 0; map.set(key, o);
  };
  if (eng.length) {
    const ev = (r) => (col(r, 'Event') || '').toLowerCase();
    out.kpi.impressions = sum(eng.filter((r) => ev(r).startsWith('impression')), (r) => col(r, 'Counts', 'Count'));
    const views = eng.filter((r) => ev(r).startsWith('page view'));
    out.kpi.page_views = sum(views, (r) => col(r, 'Counts', 'Count'));
    for (const r of views) {
      add(out.countries, countryCode(col(r, 'Territory')), 'page_views', col(r, 'Counts', 'Count'));
      add(out.sources, col(r, 'Source Type'), 'page_views', col(r, 'Counts', 'Count'));
    }
  }
  if (dl.length) {
    const type = (r) => (col(r, 'Download Type') || '').toLowerCase();
    const first = dl.filter((r) => type(r).startsWith('first'));
    out.kpi.store_downloads = sum(first, (r) => col(r, 'Counts', 'Count'));
    out.kpi.redownloads = sum(dl.filter((r) => type(r).startsWith('redownload')), (r) => col(r, 'Counts', 'Count'));
    for (const r of first) {
      add(out.countries, countryCode(col(r, 'Territory')), 'downloads', col(r, 'Counts', 'Count'));
      add(out.sources, col(r, 'Source Type'), 'downloads', col(r, 'Counts', 'Count'));
    }
  }
  if (inst.length) out.kpi.deletions = sum(inst.filter((r) => /delet/i.test(col(r, 'Event') || '')), (r) => col(r, 'Counts', 'Count'));
  if (ses.length) {
    out.kpi.store_sessions = sum(ses, (r) => col(r, 'Sessions'));
    out.kpi.active_devices_avg = round(sum(ses, (r) => col(r, 'Unique Devices')) / days, 1);
  }
  if (cr.length) out.kpi.crashes = sum(cr, (r) => col(r, 'Crashes', 'Count'));
  return out;
}
const ASC_REPORTS = [
  ['eng', 'APP_STORE_ENGAGEMENT', /discovery and engagement standard/i],
  ['dl', 'COMMERCE', /^app downloads standard/i],
  ['inst', 'APP_USAGE', /installation and deletion standard/i],
  ['ses', 'APP_USAGE', /^app sessions standard/i],
  ['cr', 'APP_USAGE', /^app crashes/i],
];

async function appStoreMetrics(status) {
  const notes = status.notes;
  const out = { kpi: {}, countries: new Map(), sources: new Map(), versions: [] };
  const rid = (await ascAnalyticsRequest(notes)).id;
  // Categories: APP_STORE_ENGAGEMENT, COMMERCE, APP_USAGE, FRAMEWORKS_USAGE,
  // PERFORMANCE. A report that fails is noted and skipped, so the others and
  // the sales report still run.
  const report = async (category, pattern) => {
    try { return await ascReport(rid, category, pattern, notes); } catch (e) {
      notes.push(`App Store ${category} report ${pattern}: ${e.message}`);
      return [];
    }
  };
  const rows = {};
  for (const [key, category, pattern] of ASC_REPORTS) rows[key] = await report(category, pattern);
  const agg = ascAggregate(rows);
  Object.assign(out.kpi, agg.kpi);
  out.countries = agg.countries;
  out.sources = agg.sources;
  const add = (map, key, field, v) => {
    if (!key) return;
    const o = map.get(key) || { page_views: 0, downloads: 0 };
    o[field] += num(v) || 0; map.set(key, o);
  };

  // Sales report: complete download counts (analytics only covers users who
  // share analytics with developers). Weekly reports end on Sunday.
  if (CFG.ascVendor) {
    try {
      const buf = await asc(`/v1/salesReports?filter[frequency]=WEEKLY&filter[reportDate]=${WEEK_END}` +
        `&filter[reportSubType]=SUMMARY&filter[reportType]=SALES&filter[vendorNumber]=${CFG.ascVendor}&filter[version]=1_1`,
      { headers: { accept: 'application/a-gzip' } }, 'buf');
      const rows = parseDelimited(decodeText(buf), '\t')
        .filter((r) => String(col(r, 'Apple Identifier')) === CFG.ascAppId);
      const pt = (r) => String(col(r, 'Product Type Identifier') || '');
      // First-time downloads are counted gross: a refund (negative units) is tracked in
      // refund_units, it doesn't un-count the download.
      const firstRows = rows.filter((r) => /^1/.test(pt(r)) && (num(col(r, 'Units')) || 0) > 0);
      out.kpi.store_downloads = sum(firstRows, (r) => col(r, 'Units'));
      out.kpi.redownloads = sum(rows.filter((r) => /^3/.test(pt(r)) && (num(col(r, 'Units')) || 0) > 0), (r) => col(r, 'Units'));
      out.kpi.downloads_source = 'sales';
      // Revenue (paid upfront or in-app): Developer Proceeds and Customer Price are per unit,
      // negative units are refunds. Every figure is zero for a free app.
      const units = (r) => num(col(r, 'Units')) || 0;
      const proceeds = (r) => num(col(r, 'Developer Proceeds')) || 0;
      const paidRows = rows.filter((r) => proceeds(r) > 0 || (proceeds(r) === 0 && num(col(r, 'Customer Price')) > 0 && units(r) < 0));
      const net = new Map();
      for (const r of paidRows) {
        const c = String(col(r, 'Currency of Proceeds') || 'USD');
        net.set(c, (net.get(c) || 0) + units(r) * proceeds(r));
      }
      out.kpi.revenue_net_usd = paidRows.length ? await totalUsd(net, notes, 'App Store proceeds') : 0;
      out.kpi.revenue_currencies = currencyList(net);
      out.kpi.paid_units = sum(paidRows.filter((r) => units(r) > 0), units);
      out.kpi.refund_units = -sum(paidRows.filter((r) => units(r) < 0), units);
      const bought = paidRows.filter((r) => units(r) > 0 && num(col(r, 'Customer Price')) > 0);
      if (bought.length) {
        let paid = 0, n = 0;
        for (const r of bought) {
          const v = await fxToUsd(num(col(r, 'Customer Price')), col(r, 'Customer Currency'));
          if (v != null) { paid += v * units(r); n += units(r); }
        }
        out.kpi.avg_customer_price_usd = n ? round(paid / n, 2) : null;
      }
      // Countries: replace analytics-sampled downloads with complete ones.
      for (const v of out.countries.values()) v.downloads = 0;
      for (const r of firstRows) add(out.countries, countryCode(col(r, 'Country Code')), 'downloads', col(r, 'Units'));
    } catch (e) {
      notes.push(`App Store sales report: ${e.message}`);
    }
  }
  if (out.kpi.store_downloads != null && !out.kpi.downloads_source) out.kpi.downloads_source = 'analytics';
  out.kpi.listing_conversions = out.kpi.store_downloads ?? null;

  // Ratings (all versions) from the public lookup API, summed over storefronts.
  // The API only knows today's rating, so a backfilled week gets none.
  let count = 0, weighted = 0;
  for (const c of (IS_LATEST_WEEK ? CFG.ratingStorefronts : [])) {
    try {
      const j = await http(`https://itunes.apple.com/lookup?id=${CFG.ascAppId}&country=${c}`);
      const r = j.results?.[0];
      if (r?.userRatingCount) { count += r.userRatingCount; weighted += r.userRatingCount * r.averageUserRating; }
    } catch { /* storefront without the app */ }
  }
  if (count) { out.kpi.rating_avg = round(weighted / count, 2); out.kpi.rating_count = count; }
  return out;
}

// ---- Google Play: Cloud Storage report exports + Play Developer Reporting API -------------
// Every YYYYMM from `from` to `to` (Play's exports are one file per month).
function monthsBetween(from, to) {
  const out = [];
  for (let m = from.slice(0, 7); m <= to.slice(0, 7);) {
    out.push(m.replace('-', ''));
    const [y, mo] = m.split('-').map(Number);
    m = mo === 12 ? `${y + 1}-01` : `${y}-${String(mo + 1).padStart(2, '0')}`;
  }
  return out;
}
async function playCsv(prefix, suffix, span = { from: WEEK, to: WEEK_END }) {
  const months = monthsBetween(span.from, span.to);
  const rows = [];
  for (const m of months) {
    const name = `stats/${prefix}/${prefix}_${CFG.playPackage}_${m}_${suffix}.csv`;
    try {
      const buf = await (async () => {
        const token = await googleToken(CFG.playKey, 'https://www.googleapis.com/auth/devstorage.read_only');
        return http(`https://storage.googleapis.com/storage/v1/b/${CFG.playBucket}/o/${encodeURIComponent(name)}?alt=media`,
          { headers: { authorization: `Bearer ${token}` } }, 'buf');
      })();
      rows.push(...parseDelimited(decodeText(buf), ','));
    } catch (e) {
      if (!(e instanceof HttpError && /^404/.test(e.message))) throw e;
    }
  }
  return rows.filter((r) => { const d = (col(r, 'Date') || '').slice(0, 10); return d >= span.from && d <= span.to; });
}

// Play's money reports (View financial data permission): monthly zips in the same bucket.
// sales/salesreport_YYYYMM.zip lists orders; earnings/earnings_YYYYMM_*.zip lists what Google
// pays out (charges, taxes, fees, refunds), in the merchant currency.
async function playMoneyFiles(prefix, span = { from: WEEK, to: WEEK_END }) {
  const token = await googleToken(CFG.playKey, 'https://www.googleapis.com/auth/devstorage.read_only');
  const months = monthsBetween(span.from, span.to);
  const rows = [];
  for (const m of months) {
    const list = await http(`https://storage.googleapis.com/storage/v1/b/${CFG.playBucket}/o?prefix=${encodeURIComponent(`${prefix}/${prefix}${prefix === 'sales' ? 'report' : ''}_${m}`)}`,
      { headers: { authorization: `Bearer ${token}` } });
    for (const o of list.items || []) {
      const buf = await http(`https://storage.googleapis.com/storage/v1/b/${CFG.playBucket}/o/${encodeURIComponent(o.name)}?alt=media`,
        { headers: { authorization: `Bearer ${token}` } }, 'buf');
      for (const f of unzipAll(buf)) if (/\.csv$/i.test(f.name)) rows.push(...parseDelimited(decodeText(f.data), ','));
    }
  }
  return rows;
}
const playDay = (s) => {
  const t = String(s || '').trim();
  if (/^\d{4}-\d{2}-\d{2}/.test(t)) return t.slice(0, 10);
  const d = new Date(`${t} UTC`);                 // earnings: "Nov 23, 2026"
  return Number.isNaN(d.getTime()) ? '' : iso(d);
};
async function playRevenue(out, notes) {
  let sales, earnings;
  try { sales = await playMoneyFiles('sales'); earnings = await playMoneyFiles('earnings'); } catch (e) {
    notes.push(`Play sales and earnings need the "View financial data" permission for the service account (${String(e.message).slice(0, 120)}). Android revenue left empty.`);
    return;
  }
  const weekSales = sales.filter((r) => inWeek(playDay(col(r, 'Order Charged Date'))));
  const status = (r) => String(col(r, 'Financial Status') || '').toLowerCase();
  const charged = weekSales.filter((r) => status(r) === 'charged');
  const refunds = weekSales.filter((r) => status(r) === 'refund');
  out.kpi.paid_units = charged.filter((r) => (num(col(r, 'Item Price')) || 0) > 0).length;
  out.kpi.refund_units = refunds.length;
  const price = new Map();
  for (const r of charged) { const c = col(r, 'Currency of Sale', 'Sale Currency') || 'USD'; price.set(c, (price.get(c) || 0) + (num(col(r, 'Item Price')) || 0)); }
  if (charged.length && !charged.some((r) => col(r, 'Currency of Sale', 'Sale Currency') !== undefined)) notes.push('Play sales report has no currency column; prices are read as US dollars, so the average price may be off.');
  const avg = out.kpi.paid_units ? (await totalUsd(price, notes, 'Play prices')) / out.kpi.paid_units : null;
  out.kpi.avg_customer_price_usd = avg == null ? null : round(avg, 2);
  const weekEarn = earnings.filter((r) => inWeek(playDay(col(r, 'Transaction Date'))));
  if (weekEarn.length) {
    const net = new Map();
    for (const r of weekEarn) {
      const c = col(r, 'Merchant Currency') || 'USD';
      net.set(c, (net.get(c) || 0) + (num(col(r, 'Amount (Merchant Currency)')) || 0));
    }
    out.kpi.revenue_net_usd = await totalUsd(net, notes, 'Play earnings');
    out.kpi.revenue_currencies = currencyList(net);
  } else if (!charged.length) {
    out.kpi.revenue_net_usd = 0;      // reports are there, nothing was sold
  } else {
    // Orders but no payout lines yet: estimate with Google's 15% service fee.
    out.kpi.revenue_net_usd = round((await totalUsd(price, notes, 'Play prices')) * 0.85, 2);
    notes.push('Play earnings report has no lines for this week yet; net revenue is estimated at 85% of item prices.');
  }
}

async function vitalsRate(metricSet, metric) {
  const d = (s) => { const [y, m, dd] = s.split('-').map(Number); return { year: y, month: m, day: dd, timeZone: { id: 'America/Los_Angeles' } }; };
  const res = await google(CFG.playKey, 'https://www.googleapis.com/auth/playdeveloperreporting',
    `https://playdeveloperreporting.googleapis.com/v1beta1/apps/${CFG.playPackage}/${metricSet}:query`,
    { timelineSpec: { aggregationPeriod: 'DAILY', startTime: d(WEEK), endTime: d(addDays(WEEK_END, 1)) }, metrics: [metric, 'distinctUsers'] });
  let users = 0, weighted = 0;
  for (const row of res.rows || []) {
    const get = (name) => num(row.metrics?.find((x) => x.metric === name)?.decimalValue?.value);
    const u = get('distinctUsers') || 0, r = get(metric);
    if (r != null) { users += u; weighted += u * r; }
  }
  return users ? round(weighted / users, 5) : null;
}

async function playMetrics(status) {
  if (!CFG.playBucket) throw new Error('PLAY_REPORTS_BUCKET not set');
  const out = { kpi: { impressions: null }, countries: new Map(), sources: new Map() };
  const inst = await playCsv('installs', 'overview');
  if (inst.length) {
    out.kpi.store_downloads = sum(inst, (r) => col(r, 'Daily User Installs'));
    out.kpi.deletions = sum(inst, (r) => col(r, 'Daily User Uninstalls'));
    out.kpi.active_devices_avg = round(sum(inst, (r) => col(r, 'Active Device Installs')) / inst.length, 1);
    out.kpi.downloads_source = 'play';
  } else status.notes.push('Play installs report has no rows for this week yet.');

  const add = (map, key, r) => {
    if (!key) return;
    const o = map.get(key) || { page_views: 0, downloads: 0 };
    o.page_views += num(col(r, 'Store listing visitors')) || 0;
    o.downloads += num(col(r, 'Store listing acquisitions')) || 0;
    map.set(key, o);
  };
  const byCountry = await playCsv('store_performance', 'country');
  for (const r of byCountry) add(out.countries, countryCode(col(r, 'Country/region', 'Country')), r);
  if (byCountry.length) {
    out.kpi.page_views = sum(byCountry, (r) => col(r, 'Store listing visitors'));
    out.kpi.listing_conversions = sum(byCountry, (r) => col(r, 'Store listing acquisitions'));
  }
  for (const r of await playCsv('store_performance', 'traffic_source')) add(out.sources, col(r, 'Traffic source'), r);

  const ratings = await playCsv('ratings', 'overview');
  if (ratings.length) {
    const lastDay = ratings.sort((a, b) => col(a, 'Date').localeCompare(col(b, 'Date'))).at(-1);
    out.kpi.rating_avg = num(col(lastDay, 'Total Average Rating'));
  }
  const crashes = await playCsv('crashes', 'overview');
  if (crashes.length) {
    out.kpi.crashes = sum(crashes, (r) => col(r, 'Daily Crashes'));
    out.kpi.anrs = sum(crashes, (r) => col(r, "Daily ANRs"));
  }
  await playRevenue(out, status.notes);
  try {
    out.kpi.crash_rate = await vitalsRate('crashRateMetricSet', 'userPerceivedCrashRate');
    out.kpi.anr_rate = await vitalsRate('anrRateMetricSet', 'userPerceivedAnrRate');
  } catch (e) {
    status.notes.push(`Play vitals: ${e.message}`);
  }
  return out;
}

// ---- Firebase Crashlytics (Crashlytics API v1alpha, the one the Firebase CLI and MCP use) ------
// Needs the role "Firebase Crashlytics Viewer" on the Firebase service account. Reports cover at
// most the last 90 days.
const CRASH_DIMENSION_KEYS = ['version', 'issue', 'operatingSystem', 'device'];
async function crashReport(appId, report, { from, to, errorTypes = [], formFactors = [], granularity, pageSize = 25 }) {
  const project = appId.split(':')[1];
  const q = new URLSearchParams();
  q.set('filter.interval.start_time', `${from}T00:00:00Z`);
  q.set('filter.interval.end_time', `${addDays(to, 1)}T00:00:00Z`);
  for (const t of errorTypes) q.append('filter.issue.error_types', t);
  for (const f of formFactors) q.append('filter.device.form_factors', f);
  if (granularity) q.set('granularity', granularity);
  q.set('page_size', String(pageSize));
  return google(CFG.fbKey, 'https://www.googleapis.com/auth/cloud-platform',
    `https://firebasecrashlytics.googleapis.com/v1alpha/projects/${project}/apps/${appId}/reports/${report}?${q}`);
}
// One interval's metrics as plain numbers.
function crashMetrics(m = {}) {
  const pct = (v) => (v == null ? null : round(Number(v), 3));
  return {
    events: num(m.eventsCount) ?? 0,
    impacted_users: num(m.impactedUsersCount) ?? 0,
    impacted_sessions: num(m.impactedSessionsCount ?? m.sessionsCount) ?? 0,
    users: num(m.totalUsersCount),
    sessions: num(m.totalSessionsCount),
    crash_free_users_pct: pct(m.crashFreeUsersPercentage),
    crash_free_sessions_pct: pct(m.crashFreeSessionsPercentage),
  };
}
const intervalDay = (m) => String(m.startTime || '').slice(0, 10);

// ---- Reviews (both stores), accumulated across runs ----------------------------------------
async function appStoreReviews() {
  const items = [];
  const stop = addDays(iso(new Date()), -45);
  let url = `/v1/apps/${CFG.ascAppId}/customerReviews?sort=-createdDate&limit=200&include=response`;
  while (url) {
    const page = await asc(url);
    let older = false;
    for (const r of page.data) {
      const a = r.attributes;
      const date = new Date(a.createdDate).toISOString();
      if (date.slice(0, 10) < stop) { older = true; break; }
      items.push({ store: 'ios', id: r.id, date, rating: a.rating, title: a.title, text: a.body, territory: a.territory,
        replied: Boolean(r.relationships?.response?.data) });
    }
    url = older ? null : page.links?.next;
  }
  return items;
}

async function playReviews() {
  const items = [];
  let token = '';
  do {
    const page = await google(CFG.playKey, 'https://www.googleapis.com/auth/androidpublisher',
      `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${CFG.playPackage}/reviews?maxResults=100${token ? `&token=${encodeURIComponent(token)}` : ''}`);
    for (const r of page.reviews || []) {
      const uc = r.comments?.find((c) => c.userComment)?.userComment;
      if (!uc) continue;
      items.push({ store: 'android', id: r.reviewId, date: new Date(Number(uc.lastModified.seconds) * 1000).toISOString(),
        rating: uc.starRating, text: (uc.text || '').trim(), language: uc.reviewerLanguage, appVersion: uc.appVersionName,
        replied: Boolean(r.comments?.some((c) => c.developerComment)) });
    }
    token = page.tokenPagination?.nextPageToken || '';
  } while (token);
  return items;
}

// ---- Firestore in-app feedback ---------------------------------------------------------------
async function inAppFeedback() {
  const rows = await google(CFG.fbKey, 'https://www.googleapis.com/auth/datastore',
    `https://firestore.googleapis.com/v1/projects/${CFG.fbProject}/databases/(default)/documents:runQuery`,
    { structuredQuery: {
      from: [{ collectionId: 'feedback' }],
      where: { compositeFilter: { op: 'AND', filters: [
        { fieldFilter: { field: { fieldPath: 'createdAt' }, op: 'GREATER_THAN_OR_EQUAL', value: { timestampValue: `${WEEK}T00:00:00Z` } } },
        { fieldFilter: { field: { fieldPath: 'createdAt' }, op: 'LESS_THAN', value: { timestampValue: `${addDays(WEEK_END, 1)}T00:00:00Z` } } },
      ] } },
      orderBy: [{ field: { fieldPath: 'createdAt' }, direction: 'ASCENDING' }],
    } });
  const val = (f) => f && (f.stringValue ?? f.integerValue ?? f.doubleValue ?? f.timestampValue ?? f.booleanValue);
  return rows.filter((r) => r.document).map(({ document: d }) => {
    const f = d.fields;
    return { id: d.name.split('/').pop(), date: new Date(val(f.createdAt)).toISOString(), text: val(f.message),
      trigger: val(f.trigger), rating: f.rating ? Number(val(f.rating)) : null, locale: val(f.locale),
      platform: val(f.platform), appVersion: val(f.appVersion) };
  });
}

// ---- Firestore usage-stats opt-outs ----------------------------------------------------------
// One document per time someone turned "Share usage stats" off (the app writes it because the
// analytics SDK may drop its own last event once collection stops). Fields: source, platform.
async function statsOptOuts() {
  const rows = await google(CFG.fbKey, 'https://www.googleapis.com/auth/datastore',
    `https://firestore.googleapis.com/v1/projects/${CFG.fbProject}/databases/(default)/documents:runQuery`,
    { structuredQuery: {
      from: [{ collectionId: 'usage_stats_off' }],
      where: { compositeFilter: { op: 'AND', filters: [
        { fieldFilter: { field: { fieldPath: 'createdAt' }, op: 'GREATER_THAN_OR_EQUAL', value: { timestampValue: `${WEEK}T00:00:00Z` } } },
        { fieldFilter: { field: { fieldPath: 'createdAt' }, op: 'LESS_THAN', value: { timestampValue: `${addDays(WEEK_END, 1)}T00:00:00Z` } } },
      ] } },
    } });
  return rows.filter((r) => r.document).map(({ document: d }) => ({
    platform: d.fields.platform?.stringValue, source: d.fields.source?.stringValue }));
}

// ---- Firebase Analytics (GA4 Data API) -------------------------------------------------------
const PLATFORM = { iOS: 'ios', Android: 'android' };
async function ga4(body) {
  if (!CFG.ga4Property) throw new Error('GA4_PROPERTY_ID not set');
  const res = await google(CFG.fbKey, 'https://www.googleapis.com/auth/analytics.readonly',
    `https://analyticsdata.googleapis.com/v1beta/properties/${CFG.ga4Property}:runReport`, body);
  const dims = (res.dimensionHeaders || []).map((h) => h.name);
  const mets = (res.metricHeaders || []).map((h) => h.name);
  return (res.rows || []).map((r) => Object.fromEntries([
    ...dims.map((d, i) => [d, r.dimensionValues[i].value]),
    ...mets.map((m, i) => [m, num(r.metricValues[i].value)]),
  ]));
}
const range = [{ startDate: WEEK, endDate: WEEK_END }];
const eventFilter = (names) => ({ filter: { fieldName: 'eventName', inListFilter: { values: names } } });

async function analyticsMetrics(status) {
  const out = { kpi: { ios: {}, android: {} }, funnel: [], tuning: [], tuningModes: [], layouts: [], retention: [], versions: [], languages: [] };
  const P = (p) => PLATFORM[p];

  for (const r of await ga4({ dateRanges: range, dimensions: [{ name: 'platform' }],
    metrics: [{ name: 'activeUsers' }, { name: 'newUsers' }, { name: 'sessions' }, { name: 'userEngagementDuration' }] })) {
    const k = out.kpi[P(r.platform)]; if (!k) continue;
    Object.assign(k, { active_users: r.activeUsers, new_users: r.newUsers, app_sessions: r.sessions,
      engagement_min_per_user: r.activeUsers ? round(r.userEngagementDuration / 60 / r.activeUsers, 2) : null });
  }

  const ev = await ga4({ dateRanges: range, dimensions: [{ name: 'platform' }, { name: 'eventName' }],
    metrics: [{ name: 'eventCount' }, { name: 'totalUsers' }],
    dimensionFilter: eventFilter(['tuning_start', 'tuning_end', 'reference_tone', 'mic_denied', 'feedback_prompt_shown', 'feedback_sent', 'mode_switch']) });
  for (const r of ev) {
    const k = out.kpi[P(r.platform)]; if (!k) continue;
    if (r.eventName === 'tuning_end') k.tuning_sessions = r.eventCount;
    if (r.eventName === 'tuning_start') k.tuning_users = r.totalUsers;
    if (r.eventName === 'reference_tone') k.reference_tones = r.eventCount;
    if (r.eventName === 'mic_denied') k.mic_denied_users = r.totalUsers;
    if (r.eventName === 'feedback_prompt_shown') k.feedback_prompts = r.eventCount;
    if (r.eventName === 'mode_switch') k.mode_switches = r.eventCount;
  }

  // Funnel of this week's new users: installed → tuned → heard a note → in tune.
  const steps = ['first_open', 'tuning_start', 'first_pitch', 'first_in_tune'];
  const fun = await ga4({ dateRanges: range, dimensions: [{ name: 'platform' }, { name: 'eventName' }, { name: 'newVsReturning' }],
    metrics: [{ name: 'totalUsers' }], dimensionFilter: eventFilter(steps) });
  for (const p of ['ios', 'android']) {
    steps.forEach((s, i) => {
      const users = sum(fun.filter((r) => P(r.platform) === p && r.eventName === s && r.newVsReturning === 'new'), (r) => r.totalUsers);
      out.funnel.push({ week: WEEK, platform: p, step: s, step_order: i + 1, users });
    });
    const k = out.kpi[p];
    k.activated_users = out.funnel.find((f) => f.platform === p && f.step === 'first_in_tune').users;
  }

  try {
    const tun = await ga4({ dateRanges: range,
      dimensions: [{ name: 'platform' }, { name: 'customEvent:harp' }, { name: 'customEvent:mode' }, { name: 'customEvent:outcome' }],
      metrics: [{ name: 'eventCount' }], dimensionFilter: { filter: { fieldName: 'eventName', stringFilter: { value: 'tuning_end' } } } });
    for (const r of tun) {
      if (!P(r.platform)) continue;
      out.tuning.push({ week: WEEK, platform: P(r.platform), harp: r['customEvent:harp'], mode: r['customEvent:mode'],
        outcome: r['customEvent:outcome'], sessions: r.eventCount });
    }
    for (const p of ['ios', 'android']) {
      out.kpi[p].tuning_in_tune = sum(out.tuning.filter((t) => t.platform === p && t.outcome === 'in_tune'), (t) => t.sessions);
    }
    // One tuning_mode event per mode a session used (app 1.6.0+).
    const modes = await ga4({ dateRanges: range,
      dimensions: [{ name: 'platform' }, { name: 'customEvent:harp' }, { name: 'customEvent:mode' }, { name: 'customEvent:outcome' }],
      metrics: [{ name: 'eventCount' }], dimensionFilter: { filter: { fieldName: 'eventName', stringFilter: { value: 'tuning_mode' } } } });
    for (const r of modes) {
      if (!P(r.platform)) continue;
      out.tuningModes.push({ week: WEEK, platform: P(r.platform), harp: r['customEvent:harp'], mode: r['customEvent:mode'],
        outcome: r['customEvent:outcome'], sessions: r.eventCount });
    }
  } catch (e) {
    status.notes.push(`Tuning breakdown needs the custom dimensions harp, mode, outcome registered in GA4: ${e.message}`);
  }

  // Tuner layout (classic / device): where users end up and how they got
  // there. Each query on its own, so one unregistered dimension doesn't
  // hide the others.
  const layoutQueries = [
    ['tuning_users', 'tuning_start', [{ name: 'customUser:layout' }], (r) => ({ layout: r['customUser:layout'] })],
    // 2.0.0+: new installs (Tuner only) vs installs updated from 1.x.
    ['tuning_users_cohort', 'tuning_start', [{ name: 'customUser:layout' }, { name: 'customUser:install_cohort' }],
      (r) => ({ layout: r['customUser:layout'], cohort: r['customUser:install_cohort'] })],
    ['switch', 'layout_changed', [{ name: 'customEvent:layout' }, { name: 'customEvent:source' }],
      (r) => ({ layout: r['customEvent:layout'], source: r['customEvent:source'] })],
    ['offer', 'layout_offer_answered', [{ name: 'customEvent:choice' }], (r) => ({ choice: r['customEvent:choice'] })],
  ];
  for (const [kind, event, dims, fields] of layoutQueries) {
    try {
      const rows = await ga4({ dateRanges: range, dimensions: [{ name: 'platform' }, ...dims],
        metrics: [{ name: 'eventCount' }, { name: 'totalUsers' }],
        dimensionFilter: { filter: { fieldName: 'eventName', stringFilter: { value: event } } } });
      for (const r of rows) {
        if (!P(r.platform)) continue;
        out.layouts.push({ week: WEEK, platform: P(r.platform), kind, ...fields(r), events: r.eventCount, users: r.totalUsers });
      }
    } catch (e) {
      status.notes.push(`Layout ${kind} needs ${dims.map((d) => d.name).join(', ')} registered in GA4: ${e.message}`);
    }
  }

  // Weekly retention for the last five weekly cohorts of new users.
  for (const [ga, p] of Object.entries(PLATFORM)) {
    const cohorts = [0, 1, 2, 3, 4].map((n) => addDays(WEEK, -7 * n)).map((w) => ({
      name: w, dimension: 'firstSessionDate', dateRange: { startDate: w, endDate: addDays(w, 6) } }));
    const rows = await ga4({
      dimensions: [{ name: 'cohort' }, { name: 'cohortNthWeek' }],
      metrics: [{ name: 'cohortActiveUsers' }, { name: 'cohortTotalUsers' }],
      dimensionFilter: { filter: { fieldName: 'platform', stringFilter: { value: ga } } },
      cohortSpec: { cohorts, cohortsRange: { granularity: 'WEEKLY', startOffset: 0, endOffset: 4 } },
    });
    for (const r of rows) {
      const n = Number(r.cohortNthWeek);
      if (addDays(r.cohort, 7 * n + 6) > WEEK_END) continue; // week not over yet
      out.retention.push({ cohort_week: r.cohort, platform: p, week_n: n, users: r.cohortActiveUsers,
        cohort_users: r.cohortTotalUsers, retained: r.cohortTotalUsers ? round(r.cohortActiveUsers / r.cohortTotalUsers) : null });
    }
  }

  // Device language by country: who uses Harpie in a language it doesn't speak.
  for (const r of await ga4({ dateRanges: range,
    dimensions: [{ name: 'platform' }, { name: 'countryId' }, { name: 'languageCode' }],
    metrics: [{ name: 'activeUsers' }, { name: 'newUsers' }], limit: 5000 })) {
    if (!P(r.platform)) continue;
    out.languages.push({ week: WEEK, platform: P(r.platform), country: countryCode(r.countryId),
      language: String(r.languageCode || '').toLowerCase(), active_users: r.activeUsers, new_users: r.newUsers });
  }

  for (const r of await ga4({ dateRanges: range, dimensions: [{ name: 'platform' }, { name: 'appVersion' }], metrics: [{ name: 'activeUsers' }] })) {
    if (P(r.platform)) out.versions.push({ week: WEEK, platform: P(r.platform), version: r.appVersion, active_users: r.activeUsers });
  }
  return out;
}

// ---- Merge into history ----------------------------------------------------------------------
const DATA = path.join(OUT, 'data');
function merge(file, rows, isStale, keep = (r) => true) {
  const p = path.join(DATA, file);
  const old = readJson(p, []);
  const next = [...old.filter((r) => !isStale(r) && keep(r)), ...rows];
  writeJson(p, next);
}
const thisWeek = (r) => r.week === WEEK;
const recentWeeks = (n) => (r) => (r.week || r.cohort_week) >= addDays(WEEK, -7 * n);

// ---- Run -------------------------------------------------------------------------------------
const status = { week: WEEK, weekEnd: WEEK_END, generatedAt: new Date().toISOString(), sources: {} };
async function run(name, fn) {
  const s = { ok: false, notes: [] };
  status.sources[name] = s;
  try {
    const r = await fn(s);
    s.ok = true;
    console.log(`${name}: ok${s.notes.length ? ` (${s.notes.length} note${s.notes.length > 1 ? 's' : ''})` : ''}`);
    return r;
  } catch (e) {
    s.error = String(e.message || e);
    console.log(`${name}: failed (details in status.json)`);
    return null;
  }
}

// ---- --asc-snapshot: fill past iOS weeks from Apple's one-time snapshot ----------------------
// Fills only what the weekly runs couldn't get for those weeks (page views,
// impressions, sources, deletions, sessions, crashes); downloads stay from the
// sales report. Prints status lines only.
if (ASC_SNAPSHOT) {
  const notes = [];
  const s = { generatedAt: new Date().toISOString(), ok: false, notes, weeksFilled: [] };
  try {
    const kpis = readJson(path.join(DATA, 'kpis.json'), []);
    const weeks = [...new Set(kpis.filter((r) => r.platform === 'ios' && !r.is_sample).map((r) => r.week))].sort();
    if (!weeks.length) throw new Error('no iOS weeks in data/kpis.json to fill; run the Metrics workflow first');
    const span = { from: weeks[0], to: addDays(weeks.at(-1), 6), snapshot: true };
    const { id, created } = await ascAnalyticsRequest(notes, 'ONE_TIME_SNAPSHOT');
    if (!created) {
      const rows = {};
      for (const [key, category, pattern] of ASC_REPORTS) {
        try { rows[key] = await ascReport(id, category, pattern, notes, span); } catch (e) {
          notes.push(`App Store ${category} report ${pattern}: ${e.message}`); rows[key] = [];
        }
      }
      const weekOfDay = (d) => { const t = parseDay(d); return addDays(d, -((t.getUTCDay() + 6) % 7)); };
      const countries = readJson(path.join(DATA, 'countries.json'), []);
      let sources = readJson(path.join(DATA, 'sources.json'), []);
      for (const w of weeks) {
        const pick = (list) => list.filter((r) => weekOfDay((col(r, 'Date') || '').slice(0, 10)) === w);
        const weekRows = Object.fromEntries(Object.entries(rows).map(([k, v]) => [k, pick(v)]));
        if (!Object.values(weekRows).some((v) => v.length)) continue;
        const agg = ascAggregate(weekRows);
        const row = kpis.find((r) => r.week === w && r.platform === 'ios');
        for (const f of ['impressions', 'page_views', 'deletions', 'store_sessions', 'active_devices_avg', 'crashes']) {
          if (row[f] == null && agg.kpi[f] != null) row[f] = agg.kpi[f];
        }
        if (row.store_downloads == null && agg.kpi.store_downloads != null) {
          Object.assign(row, { store_downloads: agg.kpi.store_downloads, redownloads: agg.kpi.redownloads, downloads_source: 'analytics' });
        }
        if (row.listing_conversions == null) row.listing_conversions = row.store_downloads ?? null;
        for (const [c, v] of agg.countries) {
          const r = countries.find((x) => x.week === w && x.platform === 'ios' && x.country === c);
          if (r) r.page_views = r.page_views || v.page_views;
          else countries.push({ week: w, platform: 'ios', country: c, page_views: v.page_views, downloads: 0 });
        }
        if (agg.sources.size) {
          sources = sources.filter((x) => !(x.week === w && x.platform === 'ios'));
          for (const [src, v] of agg.sources) sources.push({ week: w, platform: 'ios', source: src, ...v });
        }
        s.weeksFilled.push(w);
      }
      writeJson(path.join(DATA, 'kpis.json'), kpis);
      writeJson(path.join(DATA, 'countries.json'), countries);
      writeJson(path.join(DATA, 'sources.json'), sources);
    }
    s.ok = true;
    console.log(`ascSnapshot: ${created ? 'requested (run again in a day or two)' : `ok, ${s.weeksFilled.length} weeks filled`}`);
  } catch (e) {
    s.error = String(e.message || e);
    console.log('ascSnapshot: failed (details in snapshot-status.json)');
  }
  writeJson(path.join(OUT, 'snapshot-status.json'), s);
  process.exit(0);
}

// ---- --daily: one row per day × store ----------------------------------------------------------
// The dashboard's Day, Week and Month views read data/daily.json. Same sources as the weekly run, one
// date at a time: App Store sales + analytics, Play exports, Firebase Analytics. A day a source hasn't
// published yet stays empty (null), never zero. Prints status lines only.
if (DAILY) {
  const DAY_RE = /^\d{4}-\d{2}-\d{2}$/;
  const TO = argVal('--daily-to') || addDays(iso(new Date()), -1);
  const FROM = argVal('--daily-from') || addDays(TO, -13);
  if (!DAY_RE.test(FROM) || !DAY_RE.test(TO) || FROM > TO) { console.error(`--daily-from/--daily-to must be days, from <= to (got ${FROM}, ${TO})`); process.exit(2); }
  const span = { from: FROM, to: TO };
  const days = []; for (let d = FROM; d <= TO; d = addDays(d, 1)) days.push(d);
  const DAILY_FIELDS = ['store_downloads', 'redownloads', 'downloads_source', 'page_views', 'impressions', 'listing_conversions', 'deletions',
    'store_sessions', 'crashes', 'anrs', 'revenue_net_usd', 'paid_units', 'refund_units', 'avg_customer_price_usd',
    'new_users', 'active_users', 'app_sessions', 'tuning_sessions', 'tuning_users', 'reference_tones', 'activated_users'];
  const old = readJson(path.join(DATA, 'daily.json'), []);
  // Active users per app version and day (Firebase Analytics); replaced for the days this run covers.
  let versionRows = null;
  const rows = new Map();
  const rowOf = (day, p) => {
    const key = `${day}|${p}`;
    if (!rows.has(key)) {
      const base = { day, platform: p };
      for (const f of DAILY_FIELDS) base[f] = null;
      // What an earlier run got for this day stays unless this run has a newer figure.
      rows.set(key, Object.assign(base, old.find((r) => r.day === day && r.platform === p) || {}));
    }
    return rows.get(key);
  };
  const put = (day, p, fields) => { const r = rowOf(day, p); for (const [k, v] of Object.entries(fields)) if (v !== undefined) r[k] = v; };
  // The same per day, split by device type (phone / tablet / desktop / other): data/devices_daily.json.
  const DEVICE_FIELDS = ['store_downloads', 'downloads_source', 'page_views', 'impressions', 'deletions', 'store_sessions', 'store_crashes',
    'active_users', 'new_users', 'app_sessions', 'engagement_min', 'tuning_users', 'tuning_sessions', 'in_tune_sessions', 'activated_users',
    'crashlytics_crashes', 'crashed_users'];
  const oldDevices = readJson(path.join(DATA, 'devices_daily.json'), []);
  const deviceRows = new Map();
  const putDevice = (day, p, device, fields) => {
    if (!device) return;
    const key = `${day}|${p}|${device}`;
    if (!deviceRows.has(key)) {
      const base = { day, platform: p, device };
      for (const f of DEVICE_FIELDS) base[f] = null;
      const was = oldDevices.find((r) => r.day === day && r.platform === p && r.device === device) || {};
      for (const f of DEVICE_FIELDS) if (was[f] !== undefined) base[f] = was[f];
      deviceRows.set(key, base);
    }
    const r = deviceRows.get(key);
    for (const [k, v] of Object.entries(fields)) if (v !== undefined) r[k] = v;
  };
  // Rows grouped by the device type of one column.
  const byDevice = (list, ...names) => {
    const m = new Map();
    for (const r of list) { const t = deviceType(col(r, ...names)) || 'other'; if (!m.has(t)) m.set(t, []); m.get(t).push(r); }
    return m;
  };
  const dstatus = { generatedAt: new Date().toISOString(), from: FROM, to: TO, sources: {} };
  async function step(name, fn) {
    const st = { ok: false, notes: [] };
    dstatus.sources[name] = st;
    try { await fn(st.notes); st.ok = true; console.log(`daily ${name}: ok${st.notes.length ? ` (${st.notes.length} note${st.notes.length > 1 ? 's' : ''})` : ''}`); }
    catch (e) { st.error = String(e.message || e); console.log(`daily ${name}: failed (details in daily-status.json)`); }
  }
  const byDay = (list, dayOf) => { const m = new Map(); for (const r of list) { const d = dayOf(r); if (d >= FROM && d <= TO) { if (!m.has(d)) m.set(d, []); m.get(d).push(r); } } return m; };
  const today = iso(new Date());

  // App Store sales report, one DAILY report per date (complete download counts and revenue).
  await step('iosSales', async (notes) => {
    if (!CFG.ascVendor) { notes.push('ASC_VENDOR_NUMBER is not set: iOS downloads come from analytics only.'); return; }
    for (const d of days) {
      let list = null;
      try {
        const buf = await asc(`/v1/salesReports?filter[frequency]=DAILY&filter[reportDate]=${d}` +
          `&filter[reportSubType]=SUMMARY&filter[reportType]=SALES&filter[vendorNumber]=${CFG.ascVendor}&filter[version]=1_1`,
        { headers: { accept: 'application/a-gzip' } }, 'buf');
        list = parseDelimited(decodeText(buf), '\t').filter((r) => String(col(r, 'Apple Identifier')) === CFG.ascAppId);
      } catch (e) {
        // Apple answers 404 both for "no sales that day" and "report not out yet": a day older than
        // two days is a day with no sales, a newer one stays empty.
        if (e instanceof HttpError && /^404/.test(e.message)) list = d <= addDays(today, -2) ? [] : null;
        else { notes.push(`${d}: ${String(e.message).slice(0, 120)}`); continue; }
      }
      if (!list) continue;
      const pt = (r) => String(col(r, 'Product Type Identifier') || '');
      const units = (r) => num(col(r, 'Units')) || 0;
      const proceeds = (r) => num(col(r, 'Developer Proceeds')) || 0;
      const first = list.filter((r) => /^1/.test(pt(r)) && units(r) > 0);
      const paidRows = list.filter((r) => proceeds(r) > 0 || (proceeds(r) === 0 && num(col(r, 'Customer Price')) > 0 && units(r) < 0));
      const net = new Map();
      for (const r of paidRows) { const c = String(col(r, 'Currency of Proceeds') || 'USD'); net.set(c, (net.get(c) || 0) + units(r) * proceeds(r)); }
      const f = {
        store_downloads: sum(first, units), downloads_source: 'sales',
        redownloads: sum(list.filter((r) => /^3/.test(pt(r)) && units(r) > 0), units),
        revenue_net_usd: paidRows.length ? await totalUsd(net, notes, 'App Store proceeds', d) : 0,
        paid_units: sum(paidRows.filter((r) => units(r) > 0), units),
        refund_units: -sum(paidRows.filter((r) => units(r) < 0), units),
      };
      f.listing_conversions = f.store_downloads;
      const bought = paidRows.filter((r) => units(r) > 0 && num(col(r, 'Customer Price')) > 0);
      let paid = 0, n = 0;
      for (const r of bought) { const v = await fxToUsd(num(col(r, 'Customer Price')), col(r, 'Customer Currency'), d); if (v != null) { paid += v * units(r); n += units(r); } }
      f.avg_customer_price_usd = n ? round(paid / n, 2) : null;
      put(d, 'ios', f);
      // First downloads by device (the sales report's Device: iPhone, iPad, Desktop = Mac, …).
      for (const t of ['phone', 'tablet']) putDevice(d, 'ios', t, { store_downloads: 0, downloads_source: 'sales' });
      for (const [t, list2] of byDevice(first, 'Device')) putDevice(d, 'ios', t, { store_downloads: sum(list2, units), downloads_source: 'sales' });
    }
  });

  // App Store analytics (page views, impressions, deletions, sessions, crashes), per date.
  await step('iosAnalytics', async (notes) => {
    const read = async (id, sp) => {
      const rowsBy = {};
      for (const [key, category, pattern] of ASC_REPORTS) {
        try { rowsBy[key] = await ascReport(id, category, pattern, notes, sp); } catch (e) { notes.push(`App Store ${category} ${pattern}: ${String(e.message).slice(0, 120)}`); rowsBy[key] = []; }
      }
      return rowsBy;
    };
    const dayOfRow = (r) => (col(r, 'Date') || '').slice(0, 10);
    const regroup = (rowsBy) => {
      const m = new Map();
      for (const [key, list] of Object.entries(rowsBy)) for (const r of list) {
        const d = dayOfRow(r); if (d < FROM || d > TO) continue;
        if (!m.has(d)) m.set(d, {});
        (m.get(d)[key] ||= []).push(r);
      }
      return m;
    };
    const ongoing = regroup(await read((await ascAnalyticsRequest(notes)).id, span));
    let snap = new Map();
    if (days.some((d) => !ongoing.has(d))) {
      // History from before the ongoing request: the one-time snapshot, if it was requested.
      const l = await asc(`/v1/apps/${CFG.ascAppId}/analyticsReportRequests?filter[accessType]=ONE_TIME_SNAPSHOT&limit=10`);
      const live = l.data.find((r) => !r.attributes?.stoppedDueToInactivity);
      if (live) snap = regroup(await read(live.id, { ...span, snapshot: true }));
      else notes.push('No App Store history snapshot to read; days before the ongoing report keep only sales numbers.');
    }
    for (const d of days) {
      const grp = ongoing.get(d) || snap.get(d);
      if (!grp) continue;
      const agg = ascAggregate(grp, 1).kpi;
      const f = { impressions: agg.impressions, page_views: agg.page_views, deletions: agg.deletions, store_sessions: agg.store_sessions, crashes: agg.crashes };
      const cur = rowOf(d, 'ios');
      if (cur.store_downloads == null && agg.store_downloads != null) Object.assign(f, { store_downloads: agg.store_downloads, redownloads: agg.redownloads, downloads_source: 'analytics', listing_conversions: agg.store_downloads });
      put(d, 'ios', f);
      // The same by device (every App Store analytics report has a Device column).
      const split = new Map();
      for (const [key, list] of Object.entries(grp)) for (const [t, l] of byDevice(list, 'Device')) {
        if (!split.has(t)) split.set(t, {});
        split.get(t)[key] = l;
      }
      for (const [t, g] of split) {
        const a = ascAggregate(g, 1).kpi;
        const fd = { impressions: a.impressions, page_views: a.page_views, deletions: a.deletions, store_sessions: a.store_sessions, store_crashes: a.crashes };
        // Downloads from analytics (sampled) only for a day without the sales report.
        if (cur.downloads_source !== 'sales' && a.store_downloads != null) Object.assign(fd, { store_downloads: a.store_downloads, downloads_source: 'analytics' });
        putDevice(d, 'ios', t, fd);
      }
    }
  });

  // Google Play export CSVs (installs, uninstalls, store visitors, acquisitions, crashes).
  await step('playStats', async (notes) => {
    if (!CFG.playBucket) throw new Error('PLAY_REPORTS_BUCKET not set');
    const dayOf = (r) => (col(r, 'Date') || '').slice(0, 10);
    for (const [d, list] of byDay(await playCsv('installs', 'overview', span), dayOf)) {
      put(d, 'android', { store_downloads: sum(list, (r) => col(r, 'Daily User Installs')), deletions: sum(list, (r) => col(r, 'Daily User Uninstalls')), downloads_source: 'play' });
    }
    for (const [d, list] of byDay(await playCsv('store_performance', 'country', span), dayOf)) {
      put(d, 'android', { page_views: sum(list, (r) => col(r, 'Store listing visitors')), listing_conversions: sum(list, (r) => col(r, 'Store listing acquisitions')) });
    }
    for (const [d, list] of byDay(await playCsv('crashes', 'overview', span), dayOf)) {
      put(d, 'android', { crashes: sum(list, (r) => col(r, 'Daily Crashes')), anrs: sum(list, (r) => col(r, 'Daily ANRs')) });
    }
  });

  // Google Play money: the sales export (orders) and the earnings export (payout lines), per date.
  await step('playRevenue', async (notes) => {
    let sales, earnings;
    try { sales = await playMoneyFiles('sales', span); earnings = await playMoneyFiles('earnings', span); } catch (e) {
      notes.push(`Play sales and earnings need the "View financial data" permission (${String(e.message).slice(0, 100)}). Android revenue left as it was.`);
      return;
    }
    const fin = (r) => String(col(r, 'Financial Status') || '').toLowerCase();
    const salesBy = byDay(sales, (r) => playDay(col(r, 'Order Charged Date')));
    const earnBy = byDay(earnings, (r) => playDay(col(r, 'Transaction Date')));
    // Google publishes a month's payout lines after the month ends; until then net is 85% of prices.
    const monthsWithPayouts = new Set(earnings.map((r) => playDay(col(r, 'Transaction Date')).slice(0, 7)).filter(Boolean));
    for (const d of days) {
      const sr = salesBy.get(d) || [];
      const charged = sr.filter((r) => fin(r) === 'charged');
      const price = new Map();
      for (const r of charged) { const c = col(r, 'Currency of Sale', 'Sale Currency') || 'USD'; price.set(c, (price.get(c) || 0) + (num(col(r, 'Item Price')) || 0)); }
      const paidUnits = charged.filter((r) => (num(col(r, 'Item Price')) || 0) > 0).length;
      const priceUsd = charged.length ? await totalUsd(price, notes, 'Play prices', d) : 0;
      const f = { paid_units: paidUnits, refund_units: sr.filter((r) => fin(r) === 'refund').length,
        avg_customer_price_usd: paidUnits && priceUsd != null ? round(priceUsd / paidUnits, 2) : null };
      if (monthsWithPayouts.has(d.slice(0, 7))) {
        const net = new Map();
        for (const r of earnBy.get(d) || []) { const c = col(r, 'Merchant Currency') || 'USD'; net.set(c, (net.get(c) || 0) + (num(col(r, 'Amount (Merchant Currency)')) || 0)); }
        f.revenue_net_usd = net.size ? await totalUsd(net, notes, 'Play earnings', d) : 0;
      } else {
        f.revenue_net_usd = priceUsd == null ? null : round(priceUsd * 0.85, 2);
      }
      put(d, 'android', f);
    }
  });

  // Firebase Analytics: users and sessions per date. A day before the first one with any data
  // (the build that sends events wasn't out yet) stays empty.
  await step('firebaseAnalytics', async (notes) => {
    const dr = [{ startDate: FROM, endDate: TO }];
    const gaDay = (v) => `${v.slice(0, 4)}-${v.slice(4, 6)}-${v.slice(6, 8)}`;
    const users = await ga4({ dateRanges: dr, dimensions: [{ name: 'date' }, { name: 'platform' }], metrics: [{ name: 'activeUsers' }, { name: 'newUsers' }, { name: 'sessions' }] });
    const events = await ga4({ dateRanges: dr, dimensions: [{ name: 'date' }, { name: 'platform' }, { name: 'eventName' }], metrics: [{ name: 'eventCount' }, { name: 'totalUsers' }],
      dimensionFilter: eventFilter(['tuning_start', 'tuning_end', 'reference_tone', 'first_in_tune']) });
    const first = users.map((r) => gaDay(r.date)).sort()[0];
    if (!first) { notes.push('Firebase Analytics has no users in this range.'); return; }
    for (const d of days) if (d >= first) for (const p of ['ios', 'android']) {
      const f = { active_users: 0, new_users: 0, app_sessions: 0, tuning_sessions: 0, tuning_users: 0, reference_tones: 0, activated_users: 0 };
      for (const r of users) if (gaDay(r.date) === d && PLATFORM[r.platform] === p) Object.assign(f, { active_users: r.activeUsers, new_users: r.newUsers, app_sessions: r.sessions });
      for (const r of events) {
        if (gaDay(r.date) !== d || PLATFORM[r.platform] !== p) continue;
        if (r.eventName === 'tuning_end') f.tuning_sessions = r.eventCount;
        if (r.eventName === 'tuning_start') f.tuning_users = r.totalUsers;
        if (r.eventName === 'reference_tone') f.reference_tones = r.eventCount;
        if (r.eventName === 'first_in_tune') f.activated_users = r.totalUsers;
      }
      put(d, p, f);
    }
    // Which app versions people used, per day and store.
    const byVersion = await ga4({ dateRanges: dr, dimensions: [{ name: 'date' }, { name: 'platform' }, { name: 'appVersion' }], metrics: [{ name: 'activeUsers' }], limit: 10000 });
    versionRows = byVersion.filter((r) => PLATFORM[r.platform] && gaDay(r.date) >= FROM && gaDay(r.date) <= TO)
      .map((r) => ({ day: gaDay(r.date), platform: PLATFORM[r.platform], version: r.appVersion, active_users: r.activeUsers }));
  });

  // Firebase Crashlytics: crash-free users and sessions, crashes, non-fatal errors and ANRs per day,
  // crashes per app version and day, and the top issues. Crashlytics serves the last 90 days only.
  let crashRows = null, crashVersionRows = null, crashIssueRows = null;
  const crashIssuesOk = new Set();
  await step('crashlytics', async (notes) => {
    const from = FROM < addDays(today, -89) ? addDays(today, -89) : FROM;
    if (from > TO) { notes.push('Crashlytics keeps 90 days: nothing in this range.'); return; }
    if (from !== FROM) notes.push(`Crashlytics keeps 90 days: crash numbers start ${from}.`);
    const DAYG = 'TIME_GRANULARITY_DAY';
    const cRows = [], cVersions = [], cIssues = [];
    let versionsFailed = false;
    for (const [p, appId] of Object.entries(CFG.crashlyticsApps)) {
      const perDay = new Map();
      const rowFor = (d) => {
        if (!perDay.has(d)) perDay.set(d, { day: d, platform: p, users: null, sessions: null, crash_free_users_pct: null, crash_free_sessions_pct: null,
          crashes: 0, crashed_users: 0, nonfatals: 0, nonfatal_users: 0, anrs: p === 'android' ? 0 : null, anr_users: p === 'android' ? 0 : null });
        return perDay.get(d);
      };
      const summary = async (errorTypes) => {
        const res = await crashReport(appId, 'appSummary', { from, to: TO, errorTypes, granularity: DAYG });
        return (res.groups || []).flatMap((g) => g.metrics || []);
      };
      const fatal = await summary(['FATAL']);
      if (!fatal.length) notes.push(`${p} appSummary: no daily intervals in the answer.`);
      for (const m of fatal) {
        const d = intervalDay(m); if (d < from || d > TO) continue;
        const c = crashMetrics(m);
        Object.assign(rowFor(d), { users: c.users, sessions: c.sessions, crashes: c.events, crashed_users: c.impacted_users,
          crash_free_users_pct: c.crash_free_users_pct ?? (c.users ? round((1 - c.impacted_users / c.users) * 100, 3) : null),
          crash_free_sessions_pct: c.crash_free_sessions_pct ?? (c.sessions ? round((1 - c.impacted_sessions / c.sessions) * 100, 3) : null) });
      }
      for (const m of await summary(['NON_FATAL'])) {
        const d = intervalDay(m); if (d < from || d > TO) continue;
        const c = crashMetrics(m); Object.assign(rowFor(d), { nonfatals: c.events, nonfatal_users: c.impacted_users });
      }
      if (p === 'android') for (const m of await summary(['ANR'])) {
        const d = intervalDay(m); if (d < from || d > TO) continue;
        const c = crashMetrics(m); Object.assign(rowFor(d), { anrs: c.events, anr_users: c.impacted_users });
      }
      cRows.push(...perDay.values());

      // Crashes per app version and day.
      try {
        const res = await crashReport(appId, 'topVersions', { from, to: TO, errorTypes: ['FATAL'], granularity: DAYG, pageSize: 50 });
        for (const g of res.groups || []) {
          const v = g.version?.displayVersion || g.version?.displayName || '(unknown)';
          for (const m of g.metrics || []) {
            const d = intervalDay(m); if (d < from || d > TO) continue;
            const c = crashMetrics(m);
            if (!c.events && !c.users) continue;
            cVersions.push({ day: d, platform: p, version: v, crashes: c.events, crashed_users: c.impacted_users, users: c.users });
          }
        }
      } catch (e) { versionsFailed = true; notes.push(`${p} topVersions: ${String(e.message).slice(0, 300)}`); }

      // Top issues (crashes, non-fatal errors, ANRs) of the last 7 and 28 days up to TO.
      try {
        const byId = new Map();
        for (const [days, key] of [[28, '28d'], [7, '7d']]) {
          const res = await crashReport(appId, 'topIssues', { from: addDays(TO, -(days - 1)), to: TO, pageSize: 25 });
          for (const g of res.groups || []) {
            const is = g.issue || {};
            const id = is.id || String(is.name || '').split('/').pop();
            if (!id) continue;
            const m = crashMetrics((g.metrics || [])[0]);
            const row = byId.get(id) || { platform: p, issue_id: id, error_type: is.errorType || null, title: is.title || '', subtitle: is.subtitle || '',
              state: is.state || null, first_seen_version: is.firstSeenVersion || null, last_seen_version: is.lastSeenVersion || null,
              first_seen: (is.firstSeenTime || '').slice(0, 10) || null, last_seen: (is.lastSeenTime || '').slice(0, 10) || null,
              signals: (is.signals || []).map((s) => s.signal || s).filter((s) => typeof s === 'string').join(' ') || null,
              events_28d: 0, users_28d: 0, events_7d: 0, users_7d: 0, uri: /^https:\/\//.test(is.uri || '') ? is.uri : null };
            row[`events_${key}`] = m.events; row[`users_${key}`] = m.impacted_users;
            byId.set(id, row);
          }
        }
        cIssues.push(...[...byId.values()].map((r) => ({ to: TO, ...r })));
        crashIssuesOk.add(p);
      } catch (e) { notes.push(`${p} topIssues: ${String(e.message).slice(0, 300)}`); }
    }
    // Only a run where every platform answered replaces earlier rows.
    [crashRows, crashVersionRows, crashIssueRows] = [cRows, versionsFailed ? null : cVersions, cIssues];
  });

  // Phones vs tablets (and Macs): Firebase Analytics users, tuning sessions and in-tune results per
  // device type and day; Crashlytics crash-free users per form factor and day; the device models of
  // the last 28 days (data/device_models.json); weekly retention per device type
  // (data/retention_devices.json). Versions not in the stores yet (testers, Play's pre-launch test
  // devices, which include tablets) are left out.
  let modelRows = null, retentionDeviceRows = null;
  const MODEL_FROM = addDays(TO, -27);
  const all = (...exprs) => { const l = exprs.filter(Boolean); return l.length > 1 ? { andGroup: { expressions: l } } : l[0]; };
  const onlyEvents = (names) => ({ filter: { fieldName: 'eventName', inListFilter: { values: names } } });
  // A GA4 filter that leaves out versions not in the stores yet; null when there are none.
  async function releasedOnly(from, notes) {
    const testingVersions = NEWEST_RELEASE ? [...new Set((await ga4({ dateRanges: [{ startDate: from, endDate: TO }],
      dimensions: [{ name: 'appVersion' }], metrics: [{ name: 'activeUsers' }], limit: 1000 }))
      .map((r) => r.appVersion).filter((v) => isStoreVersion(v) && versionCmp(v, NEWEST_RELEASE) > 0))] : [];
    if (!NEWEST_RELEASE) notes.push('No v<version> tag found: versions in testing are counted too.');
    return testingVersions.length
      ? { notExpression: { filter: { fieldName: 'appVersion', inListFilter: { values: testingVersions } } } } : null;
  }
  await step('devices', async (notes) => {
    const gaDay = (v) => `${v.slice(0, 4)}-${v.slice(4, 6)}-${v.slice(6, 8)}`;
    const released = await releasedOnly(FROM < MODEL_FROM ? FROM : MODEL_FROM, notes);
    const dr = [{ startDate: FROM, endDate: TO }];
    const cat = (r) => deviceType(r.deviceCategory);

    const users = await ga4({ dateRanges: dr, dimensions: [{ name: 'date' }, { name: 'platform' }, { name: 'deviceCategory' }],
      metrics: [{ name: 'activeUsers' }, { name: 'newUsers' }, { name: 'sessions' }, { name: 'userEngagementDuration' }],
      dimensionFilter: released || undefined, limit: 10000 });
    const events = await ga4({ dateRanges: dr, dimensions: [{ name: 'date' }, { name: 'platform' }, { name: 'deviceCategory' }, { name: 'eventName' }],
      metrics: [{ name: 'eventCount' }, { name: 'totalUsers' }],
      dimensionFilter: all(onlyEvents(['tuning_start', 'tuning_end', 'first_in_tune']), released), limit: 10000 });
    let outcomes = null;
    try {
      outcomes = await ga4({ dateRanges: dr, dimensions: [{ name: 'date' }, { name: 'platform' }, { name: 'deviceCategory' }, { name: 'customEvent:outcome' }],
        metrics: [{ name: 'eventCount' }], dimensionFilter: all(onlyEvents(['tuning_end']), released), limit: 10000 });
    } catch (e) { notes.push(`In-tune sessions need the custom dimension outcome: ${String(e.message).slice(0, 120)}`); }
    const first = users.map((r) => gaDay(r.date)).sort()[0];
    if (first) {
      const types = (p) => new Set(['phone', 'tablet', ...users.filter((r) => PLATFORM[r.platform] === p).map(cat).filter(Boolean)]);
      for (const d of days) if (d >= first) for (const p of ['ios', 'android']) for (const t of types(p)) {
        const at = (r) => gaDay(r.date) === d && PLATFORM[r.platform] === p && cat(r) === t;
        const u = users.filter(at), ev = (name) => events.filter((r) => at(r) && r.eventName === name);
        const engagement = sum(u, (r) => r.userEngagementDuration);
        const active = sum(u, (r) => r.activeUsers);
        putDevice(d, p, t, {
          active_users: active, new_users: sum(u, (r) => r.newUsers), app_sessions: sum(u, (r) => r.sessions),
          engagement_min: active ? round(engagement / 60 / active, 2) : null,
          tuning_users: sum(ev('tuning_start'), (r) => r.totalUsers), tuning_sessions: sum(ev('tuning_end'), (r) => r.eventCount),
          activated_users: sum(ev('first_in_tune'), (r) => r.totalUsers),
          in_tune_sessions: outcomes ? sum(outcomes.filter((r) => at(r) && r['customEvent:outcome'] === 'in_tune'), (r) => r.eventCount) : null,
        });
      }
    } else notes.push('Firebase Analytics has no users in this range.');

    // Device models of the last 28 days, only from a run that reaches yesterday.
    if (TO === addDays(today, -1)) {
      const mdr = [{ startDate: MODEL_FROM, endDate: TO }];
      // iOS leaves the marketing name unset: then the model (e.g. "iPad Air (5th generation)") is used.
      const mdims = [{ name: 'platform' }, { name: 'deviceCategory' }, { name: 'mobileDeviceBranding' }, { name: 'mobileDeviceMarketingName' }, { name: 'mobileDeviceModel' }];
      const modelOf = (r) => [r.mobileDeviceMarketingName, r.mobileDeviceModel].find((v) => v && v !== '(not set)') || '(not set)';
      const key = (r) => `${PLATFORM[r.platform]}|${cat(r)}|${r.mobileDeviceBranding}|${modelOf(r)}`;
      const byModel = new Map();
      for (const r of await ga4({ dateRanges: mdr, dimensions: mdims, metrics: [{ name: 'activeUsers' }, { name: 'newUsers' }],
        dimensionFilter: released || undefined, limit: 1000 })) {
        if (!PLATFORM[r.platform]) continue;
        const m = byModel.get(key(r)) || { from: MODEL_FROM, to: TO, source: 'firebase', platform: PLATFORM[r.platform], device: cat(r) || 'other',
          brand: r.mobileDeviceBranding, model: modelOf(r), active_users: 0, new_users: 0, tuning_sessions: 0, in_tune_sessions: 0 };
        m.active_users += r.activeUsers; m.new_users += r.newUsers;
        byModel.set(key(r), m);
      }
      try {
        for (const r of await ga4({ dateRanges: mdr, dimensions: [...mdims, { name: 'customEvent:outcome' }], metrics: [{ name: 'eventCount' }],
          dimensionFilter: all(onlyEvents(['tuning_end']), released), limit: 1000 })) {
          const m = byModel.get(key(r)); if (!m) continue;
          m.tuning_sessions += r.eventCount;
          if (r['customEvent:outcome'] === 'in_tune') m.in_tune_sessions += r.eventCount;
        }
      } catch (e) { notes.push(`Model tuning sessions: ${String(e.message).slice(0, 120)}`); }
      modelRows = [...byModel.values()];
      // Crashes per device model (Crashlytics), same 28 days.
      for (const [p, appId] of Object.entries(CFG.crashlyticsApps)) {
        try {
          const res = await crashReport(appId, p === 'ios' ? 'topAppleDevices' : 'topAndroidDevices', { from: MODEL_FROM, to: TO, errorTypes: ['FATAL'], pageSize: 50 });
          for (const g of res.groups || []) {
            const dv = g.device || {};
            const m = crashMetrics((g.metrics || [])[0]);
            if (!m.events) continue;
            const name = dv.marketingName || dv.displayName || dv.model || '(unknown)';
            modelRows.push({ from: MODEL_FROM, to: TO, source: 'crashlytics', platform: p,
              device: deviceType(dv.formFactor) || deviceType(name) || 'other', brand: dv.manufacturer || null, model: name,
              crashes: m.events, crashed_users: m.impacted_users });
          }
        } catch (e) { notes.push(`${p} crashes by device model: ${String(e.message).slice(0, 200)}`); }
      }
    }

    // Weekly retention per device type: the last eight weekly cohorts of new users. No version
    // filter here: GA4 applies it to every week's row, so the cohort's size would change by week.
    try {
      const lastMonday = addDays(TO, -((parseDay(TO).getUTCDay() + 6) % 7) - 7);
      const ret = [];
      for (const [ga, p] of Object.entries(PLATFORM)) {
        const cohorts = [0, 1, 2, 3, 4, 5, 6, 7].map((n) => addDays(lastMonday, -7 * n)).map((w) => ({
          name: w, dimension: 'firstSessionDate', dateRange: { startDate: w, endDate: addDays(w, 6) } }));
        const rows = await ga4({
          dimensions: [{ name: 'cohort' }, { name: 'cohortNthWeek' }, { name: 'deviceCategory' }],
          metrics: [{ name: 'cohortActiveUsers' }, { name: 'cohortTotalUsers' }],
          dimensionFilter: { filter: { fieldName: 'platform', stringFilter: { value: ga } } },
          cohortSpec: { cohorts, cohortsRange: { granularity: 'WEEKLY', startOffset: 0, endOffset: 4 } },
        });
        // The cohort's size is its week-0 users, the same for every week after.
        const size = new Map(rows.filter((r) => Number(r.cohortNthWeek) === 0).map((r) => [`${r.cohort}|${cat(r)}`, r.cohortActiveUsers]));
        for (const r of rows) {
          const n = Number(r.cohortNthWeek);
          if (addDays(r.cohort, 7 * n + 6) > TO) continue; // week not over yet
          const cohortUsers = size.get(`${r.cohort}|${cat(r)}`) ?? r.cohortTotalUsers;
          ret.push({ cohort_week: r.cohort, platform: p, device: cat(r) || 'other', week_n: n, users: r.cohortActiveUsers,
            cohort_users: cohortUsers, retained: cohortUsers ? round(Math.min(1, r.cohortActiveUsers / cohortUsers)) : null });
        }
      }
      retentionDeviceRows = ret;
    } catch (e) { notes.push(`Retention by device: ${String(e.message).slice(0, 200)}`); }

    // Crashes and users who crashed per form factor and day (Crashlytics keeps 90 days).
    const cFrom = FROM < addDays(today, -89) ? addDays(today, -89) : FROM;
    if (cFrom <= TO) for (const [p, appId] of Object.entries(CFG.crashlyticsApps)) for (const [ff, t] of [['PHONE', 'phone'], ['TABLET', 'tablet']]) {
      try {
        const res = await crashReport(appId, 'appSummary', { from: cFrom, to: TO, errorTypes: ['FATAL'], formFactors: [ff], granularity: 'TIME_GRANULARITY_DAY' });
        for (const m of (res.groups || []).flatMap((g) => g.metrics || [])) {
          const d = intervalDay(m); if (d < cFrom || d > TO) continue;
          // With a device filter Crashlytics counts only the users who crashed, so there is no
          // crash-free share here: compare crashed users with the day's Firebase active users.
          const c = crashMetrics(m);
          putDevice(d, p, t, { crashlytics_crashes: c.events, crashed_users: c.impacted_users });
        }
      } catch (e) { notes.push(`${p} ${ff} crash-free users: ${String(e.message).slice(0, 200)}`); }
    }
  });

  // How tuning sessions ended per app version, to see whether a release made tuning harder:
  // per day, over the last 90 days, and per phone (see the file list at the top).
  let tuningDayRows = null, tuningVersionRows = null, tuningPhoneRows = null;
  const tuningVersionsOk = new Set(); // the `by` values whose queries worked
  const TUNING_FROM = addDays(TO, -89);
  await step('tuningVersions', async (notes) => {
    const OUTCOMES = ['in_tune', 'heard', 'silent', 'short'];
    const ended = onlyEvents(['tuning_end']);
    const outcomeDim = { name: 'customEvent:outcome' };
    // Adds one GA4 row (one outcome) to the row with this id.
    const tally = (map, id, r, extra = {}) => {
      const key = JSON.stringify(id);
      if (!map.has(key)) map.set(key, { ...id, ...extra, sessions: 0, in_tune: 0, heard: 0, silent: 0, short: 0, unknown: 0 });
      const row = map.get(key), o = r['customEvent:outcome'];
      row.sessions += r.eventCount;
      row[OUTCOMES.includes(o) ? o : 'unknown'] += r.eventCount;
      return row;
    };

    const gaDay = (v) => `${v.slice(0, 4)}-${v.slice(4, 6)}-${v.slice(6, 8)}`;
    const dayDims = [{ name: 'date' }, { name: 'platform' }, { name: 'appVersion' }];
    const dr = [{ startDate: FROM, endDate: TO }];
    const perDay = new Map();
    const dayId = (r) => ({ day: gaDay(r.date), platform: PLATFORM[r.platform], version: r.appVersion });
    for (const r of await ga4({ dateRanges: dr, dimensions: [...dayDims, outcomeDim], metrics: [{ name: 'eventCount' }], dimensionFilter: ended, limit: 100000 })) {
      if (PLATFORM[r.platform]) tally(perDay, dayId(r), r, { users: 0 });
    }
    for (const r of await ga4({ dateRanges: dr, dimensions: dayDims, metrics: [{ name: 'totalUsers' }], dimensionFilter: ended, limit: 100000 })) {
      const row = perDay.get(JSON.stringify(dayId(r)));
      if (row) row.users = r.totalUsers;
    }
    tuningDayRows = [...perDay.values()];

    if (TO !== addDays(today, -1)) return;
    const wide = [{ startDate: TUNING_FROM, endDate: TO }];
    const breakdowns = { all: null, harp: 'customEvent:harp', mode: 'customEvent:mode', layout: 'customUser:layout', install_cohort: 'customUser:install_cohort' };
    tuningVersionRows = [];
    // Each breakdown on its own, so an unregistered dimension doesn't hide the others.
    for (const [by, dim] of Object.entries(breakdowns)) {
      try {
        const dims = [{ name: 'platform' }, { name: 'appVersion' }, ...(dim ? [{ name: dim }] : [])];
        const id = (r) => ({ from: TUNING_FROM, to: TO, platform: PLATFORM[r.platform], version: r.appVersion, by, value: dim ? r[dim] || '(not set)' : 'all' });
        const found = new Map();
        for (const r of await ga4({ dateRanges: wide, dimensions: [...dims, outcomeDim], metrics: [{ name: 'eventCount' }, { name: 'totalUsers' }], dimensionFilter: ended, limit: 100000 })) {
          if (!PLATFORM[r.platform]) continue;
          const row = tally(found, id(r), r, { users: 0, users_in_tune: 0 });
          if (r['customEvent:outcome'] === 'in_tune') row.users_in_tune = r.totalUsers;
        }
        // Asked separately: someone with two outcomes is still one user.
        for (const r of await ga4({ dateRanges: wide, dimensions: dims, metrics: [{ name: 'totalUsers' }], dimensionFilter: ended, limit: 100000 })) {
          const row = found.get(JSON.stringify(id(r)));
          if (row) row.users = r.totalUsers;
        }
        tuningVersionRows.push(...found.values());
        tuningVersionsOk.add(by);
      } catch (e) { notes.push(`Tuning by version and ${by}: ${String(e.message).slice(0, 200)}`); }
    }

    try {
      const phones = new Map(), found = new Map();
      for (const r of await ga4({ dateRanges: wide,
        dimensions: [{ name: 'platform' }, { name: 'mobileDeviceMarketingName' }, { name: 'mobileDeviceModel' }, { name: 'countryId' }, { name: 'firstSessionDate' },
          { name: 'appVersion' }, { name: 'customEvent:harp' }, outcomeDim],
        metrics: [{ name: 'eventCount' }], dimensionFilter: ended, orderBys: [{ dimension: { dimensionName: 'firstSessionDate' } }], limit: 100000 })) {
        if (!PLATFORM[r.platform]) continue;
        const who = [r.platform, r.mobileDeviceMarketingName, r.mobileDeviceModel, r.countryId, r.firstSessionDate].join('|');
        if (!phones.has(who)) phones.set(who, phones.size + 1);
        tally(found, { from: TUNING_FROM, to: TO, platform: PLATFORM[r.platform], phone: phones.get(who), version: r.appVersion, harp: r['customEvent:harp'] || '(not set)' }, r);
      }
      const rows = markTesting([...found.values()]);
      const testers = new Set(rows.filter((r) => r.testing || TESTING_ONLY.includes(r.version)).map((r) => r.phone));
      tuningPhoneRows = rows.map((r) => ({ ...r, tester: testers.has(r.phone) }));
    } catch (e) { notes.push(`Tuning by phone: ${String(e.message).slice(0, 200)}`); }
  });

  // Android devices that open the app but never tune, in far larger numbers than Play sells copies:
  // a "8 Pro" (OnePlus) and devices that report no model. Probably Google's automated checks of each
  // Play upload (not proven, and a few people may be among the ones without a model).
  const isAutomatedModel = (r) => PLATFORM[r.platform] === 'android' && ['8 Pro', '(not set)'].includes(
    [r.mobileDeviceMarketingName, r.mobileDeviceModel].find((v) => v && v !== '(not set)') || '(not set)');

  // Which themes people use, over the last 28 days (data/app_themes.json). Each query on its own, so
  // one that fails doesn't hide the others; what failed keeps its old rows. Users can't be added up
  // across themes or groups, so every breakdown is asked from GA4 separately.
  let themeRows = null;
  const themeQueriesOk = new Set(); // `${kind}|${by}`
  if (TO === addDays(today, -1)) await step('themes', async (notes) => {
    const released = await releasedOnly(MODEL_FROM, notes);
    const changedBy = (source) => all(onlyEvents(['theme_changed']), { filter: { fieldName: 'customEvent:source', stringFilter: { value: source } } });
    // The theme is a user property set on every app open (2.0.2+) and tuning start (1.5.3+), so any
    // event shows it. `picked` and `left` are the two ends of a change made in the theme picker.
    const kinds = {
      use: { theme: 'customUser:theme', filter: null },
      tuned: { theme: 'customUser:theme', filter: onlyEvents(['tuning_start']) },
      picked: { theme: 'customEvent:theme', filter: changedBy('picker') },
      left: { theme: 'customEvent:from', filter: changedBy('picker') },
      dark_switch: { theme: 'customEvent:theme', filter: changedBy('dark_mode') },
    };
    const breakdowns = {
      all: null,
      version: { name: 'appVersion', value: (r) => r.appVersion },
      language: { name: 'languageCode', value: (r) => String(r.languageCode || '').toLowerCase() },
      country: { name: 'countryId', value: (r) => countryCode(r.countryId) },
      layout: { name: 'customUser:layout', value: (r) => r['customUser:layout'] },
    };
    const wanted = Object.keys(kinds).flatMap((kind) =>
      (kind === 'use' || kind === 'picked' ? Object.keys(breakdowns) : ['all']).map((by) => [kind, by]));
    themeRows = [];
    for (const [kind, by] of wanted) {
      const { theme, filter } = kinds[kind];
      const group = breakdowns[by];
      // Everyone who sent the event, not only those GA4 calls active at that moment.
      const metric = filter ? 'totalUsers' : 'activeUsers';
      try {
        const res = await ga4({ dateRanges: [{ startDate: MODEL_FROM, endDate: TO }],
          dimensions: [{ name: 'platform' }, { name: theme }, { name: 'mobileDeviceMarketingName' }, { name: 'mobileDeviceModel' },
            ...(group ? [{ name: group.name }] : [])],
          metrics: [{ name: metric }], dimensionFilter: all(filter, released), limit: 100000 });
        // One row per theme and group; a user has one device, so users add up across models.
        const rows = new Map();
        for (const r of res) {
          // "(not set)": events from before the theme was known, or before GA4 kept it (Dec 22, 2026).
          if (!PLATFORM[r.platform] || !r[theme] || r[theme] === '(not set)') continue;
          const id = { from: MODEL_FROM, to: TO, platform: PLATFORM[r.platform], kind, by, value: group ? group.value(r) || '(not set)' : 'all',
            theme: r[theme], automated: isAutomatedModel(r) };
          const key = JSON.stringify(id);
          rows.set(key, { ...id, users: (rows.get(key)?.users || 0) + r[metric] });
        }
        themeRows.push(...[...rows.values()].filter((r) => r.users));
        themeQueriesOk.add(`${kind}|${by}`);
      } catch (e) { notes.push(`Themes ${kind} by ${by}: ${String(e.message).slice(0, 300)}`); }
    }
  });

  // How listening began, who turned "Listen on open" off, and how many strings people tune, over the
  // last 28 days (data/tuning_details.json). Each query on its own, so a dimension that isn't
  // registered in GA4 doesn't hide the others; what failed keeps its old rows.
  let detailRows = null;
  const detailsOk = new Set(); // the kinds whose query worked
  if (TO === addDays(today, -1)) await step('tuningDetails', async (notes) => {
    const released = await releasedOnly(MODEL_FROM, notes);
    const inTune = { filter: { fieldName: 'customEvent:outcome', stringFilter: { value: 'in_tune' } } };
    const kinds = {
      start: { dim: 'customEvent:start', filter: onlyEvents(['tuning_start']) },
      listen_switch: { dim: 'customEvent:to', filter: onlyEvents(['listen_on_open_changed']) },
      strings: { dim: 'customEvent:strings_in_tune', filter: all(onlyEvents(['tuning_end']), inTune), byHarp: true },
    };
    detailRows = [];
    for (const [kind, { dim, filter, byHarp }] of Object.entries(kinds)) {
      try {
        for (const r of await ga4({ dateRanges: [{ startDate: MODEL_FROM, endDate: TO }],
          dimensions: [{ name: 'platform' }, { name: 'appVersion' }, { name: dim }, ...(byHarp ? [{ name: 'customEvent:harp' }] : [])],
          metrics: [{ name: 'eventCount' }, { name: 'totalUsers' }], dimensionFilter: all(filter, released), limit: 100000 })) {
          if (!PLATFORM[r.platform] || !r[dim] || r[dim] === '(not set)') continue;
          detailRows.push({ from: MODEL_FROM, to: TO, platform: PLATFORM[r.platform], version: r.appVersion, kind,
            harp: byHarp ? r['customEvent:harp'] || '(not set)' : null, value: r[dim],
            events: r.eventCount, users: r.totalUsers });
        }
        detailsOk.add(kind);
      } catch (e) { notes.push(`Tuning details ${kind}: ${String(e.message).slice(0, 300)}`); }
    }
  });

  if (crashRows) {
    const keep = (list) => list.filter((r) => r.day < FROM || r.day > TO);
    // A day before the first build with Crashlytics comes back with no users and no events: not a day of data.
    const hasData = (r) => r.users != null || r.crashes || r.nonfatals || r.anrs;
    writeJson(path.join(DATA, 'crashes_daily.json'), [...keep(readJson(path.join(DATA, 'crashes_daily.json'), [])), ...crashRows]
      .filter(hasData).sort((a, b) => a.day.localeCompare(b.day) || a.platform.localeCompare(b.platform)));
    if (crashVersionRows) writeJson(path.join(DATA, 'crash_versions_daily.json'), [...keep(readJson(path.join(DATA, 'crash_versions_daily.json'), [])), ...crashVersionRows]
      .sort((a, b) => a.day.localeCompare(b.day) || a.platform.localeCompare(b.platform) || b.crashes - a.crashes));
    // Top issues are a snapshot of the latest window, kept only by a run that reaches yesterday; a
    // platform whose call failed keeps its earlier rows.
    if (TO === addDays(today, -1) && crashIssuesOk.size) {
      const oldIssues = readJson(path.join(DATA, 'crash_issues.json'), []).filter((r) => !crashIssuesOk.has(r.platform));
      writeJson(path.join(DATA, 'crash_issues.json'), [...oldIssues, ...crashIssueRows]
        .sort((a, b) => a.platform.localeCompare(b.platform) || b.users_7d - a.users_7d || b.users_28d - a.users_28d));
    }
  }

  if (versionRows) {
    const oldVersions = readJson(path.join(DATA, 'versions_daily.json'), []);
    // Every row is marked again, so a version released since then stops reading as testing.
    writeJson(path.join(DATA, 'versions_daily.json'), markTesting([...oldVersions.filter((r) => r.day < FROM || r.day > TO), ...versionRows])
      .sort((a, b) => a.day.localeCompare(b.day) || a.platform.localeCompare(b.platform) || b.active_users - a.active_users));
  }

  if (tuningDayRows) {
    const oldTuning = readJson(path.join(DATA, 'tuning_versions_daily.json'), []);
    writeJson(path.join(DATA, 'tuning_versions_daily.json'), markTesting([...oldTuning.filter((r) => r.day < FROM || r.day > TO), ...tuningDayRows])
      .sort((a, b) => a.day.localeCompare(b.day) || a.platform.localeCompare(b.platform) || b.sessions - a.sessions || a.version.localeCompare(b.version)));
  }
  // A breakdown whose query failed keeps its earlier rows.
  if (tuningVersionsOk.size) writeJson(path.join(DATA, 'tuning_versions.json'),
    markTesting([...readJson(path.join(DATA, 'tuning_versions.json'), []).filter((r) => !tuningVersionsOk.has(r.by)), ...tuningVersionRows])
      .sort((a, b) => a.by.localeCompare(b.by) || a.platform.localeCompare(b.platform) || a.version.localeCompare(b.version, 'en', { numeric: true })
        || String(a.value).localeCompare(String(b.value))));
  if (tuningPhoneRows) writeJson(path.join(DATA, 'tuning_phones.json'), tuningPhoneRows
    .sort((a, b) => a.phone - b.phone || a.version.localeCompare(b.version, 'en', { numeric: true }) || a.harp.localeCompare(b.harp)));

  if (detailsOk.size) writeJson(path.join(DATA, 'tuning_details.json'),
    [...readJson(path.join(DATA, 'tuning_details.json'), []).filter((r) => !detailsOk.has(r.kind)), ...detailRows.filter((r) => detailsOk.has(r.kind))]
      .sort((a, b) => a.kind.localeCompare(b.kind) || a.platform.localeCompare(b.platform) || a.version.localeCompare(b.version, 'en', { numeric: true })
        || String(a.harp).localeCompare(String(b.harp)) || a.value.localeCompare(b.value, 'en', { numeric: true })));

  if (themeRows && themeQueriesOk.size) writeJson(path.join(DATA, 'app_themes.json'),
    [...readJson(path.join(DATA, 'app_themes.json'), []).filter((r) => r.by && !themeQueriesOk.has(`${r.kind}|${r.by}`)), ...themeRows]
      .sort((a, b) => a.kind.localeCompare(b.kind) || a.by.localeCompare(b.by) || a.platform.localeCompare(b.platform)
        || String(a.value).localeCompare(String(b.value)) || b.users - a.users || a.theme.localeCompare(b.theme)));

  const onlyDeviceFields = (r) => Object.fromEntries(Object.entries(r).filter(([k]) => ['day', 'platform', 'device', ...DEVICE_FIELDS].includes(k)));
  writeJson(path.join(DATA, 'devices_daily.json'), [...oldDevices.filter((r) => !deviceRows.has(`${r.day}|${r.platform}|${r.device}`)).map(onlyDeviceFields), ...deviceRows.values()]
    .sort((a, b) => a.day.localeCompare(b.day) || a.platform.localeCompare(b.platform) || a.device.localeCompare(b.device)));
  if (modelRows) writeJson(path.join(DATA, 'device_models.json'), modelRows
    .sort((a, b) => a.source.localeCompare(b.source) || a.platform.localeCompare(b.platform) || (b.active_users ?? b.crashed_users) - (a.active_users ?? a.crashed_users)));
  if (retentionDeviceRows) writeJson(path.join(DATA, 'retention_devices.json'), retentionDeviceRows
    .sort((a, b) => a.cohort_week.localeCompare(b.cohort_week) || a.platform.localeCompare(b.platform) || a.device.localeCompare(b.device) || a.week_n - b.week_n));

  const fresh = [...rows.values()];
  const next = [...old.filter((r) => r.day < FROM || r.day > TO), ...fresh].sort((a, b) => a.day.localeCompare(b.day) || a.platform.localeCompare(b.platform));
  writeJson(path.join(DATA, 'daily.json'), next);
  writeJson(path.join(OUT, 'daily-status.json'), dstatus);
  const failed = Object.entries(dstatus.sources).filter(([, v]) => !v.ok).map(([k]) => k);
  console.log(failed.length ? `daily done with failures: ${failed.join(', ')}` : 'daily done');
  process.exit(0);
}

// Reviews: every run (daily), so Play's 7-day window never loses any.
const reviewsPath = path.join(DATA, 'reviews.json');
const reviews = new Map(readJson(reviewsPath, []).map((r) => [`${r.store}:${r.id}`, r]));
for (const [name, fn] of [['appStoreReviews', appStoreReviews], ['playReviews', playReviews]]) {
  const items = await run(name, fn);
  for (const it of items || []) reviews.set(`${it.store}:${it.id}`, it);
}
const keepFrom = addDays(iso(new Date()), -400);
writeJson(reviewsPath, [...reviews.values()].filter((r) => r.date.slice(0, 10) >= keepFrom).sort((a, b) => a.date.localeCompare(b.date)));

if (REVIEWS_ONLY) {
  writeJson(path.join(OUT, 'reviews-status.json'), status);
  process.exit(0);
}

const [ios, android, ga, feedback, optOuts] = [
  await run('appStore', appStoreMetrics),
  await run('play', playMetrics),
  await run('firebaseAnalytics', analyticsMetrics),
  await run('inAppFeedback', inAppFeedback),
  await run('statsOptOuts', statsOptOuts),
];

const weekReviews = [...reviews.values()].filter((r) => inWeek(r.date.slice(0, 10)));
const KPI_FIELDS = ['impressions', 'page_views', 'listing_conversions', 'store_downloads', 'redownloads', 'downloads_source',
  'deletions', 'active_devices_avg', 'store_sessions', 'crashes', 'anrs', 'crash_rate', 'anr_rate', 'rating_avg', 'rating_count',
  'reviews', 'reviews_low', 'feedback', 'new_users', 'active_users', 'app_sessions', 'engagement_min_per_user', 'tuning_users',
  'tuning_sessions', 'tuning_in_tune', 'activated_users', 'reference_tones', 'mic_denied_users', 'feedback_prompts', 'mode_switches',
  'stats_opt_outs', 'stats_opt_outs_notice',
  'revenue_net_usd', 'paid_units', 'refund_units', 'avg_customer_price_usd', 'revenue_currencies'];
// A source that failed on this run keeps the values an earlier run of the same
// week got, so a rerun can't blank out good numbers.
const oldKpis = readJson(path.join(DATA, 'kpis.json'), []);
const kpis = ['ios', 'android'].map((p) => {
  const store = (p === 'ios' ? ios : android)?.kpi || {};
  const row = { week: WEEK, platform: p, is_sample: false };
  for (const f of KPI_FIELDS) row[f] = null;
  Object.assign(row, oldKpis.find((r) => r.week === WEEK && r.platform === p && !r.is_sample) || {});
  Object.assign(row, store, ga?.kpi?.[p] || {});
  const rv = weekReviews.filter((r) => r.store === p);
  row.reviews = rv.length;
  row.reviews_low = rv.filter((r) => r.rating <= 2).length;
  if (feedback) row.feedback = feedback.filter((f) => (f.platform || '').toLowerCase().startsWith(p === 'ios' ? 'ios' : 'android')).length;
  if (optOuts) {
    const mine = optOuts.filter((o) => o.platform === p);
    row.stats_opt_outs = mine.length;
    row.stats_opt_outs_notice = mine.filter((o) => o.source === 'notice').length;
  }
  return row;
});

merge('kpis.json', kpis, (r) => thisWeek(r) || r.is_sample);
const storeOk = { ios: Boolean(ios), android: Boolean(android) };
const replacedStore = (r) => r.is_sample || (thisWeek(r) && storeOk[r.platform]);
const rowsOf = (src, p) => [...(src?.[p] || new Map())].map(([key, v]) => ({ key, ...v }));
// A weekly run's sales numbers must not wipe page views an earlier source filled in for the same
// week (Apple's history snapshot, a fuller report): per store and week, if the rows already on
// disk have more page views than this run's, their page views (and, for sources, their rows) stay.
function keepRicherViews(file, rows, keyOf, { mergeRows }) {
  const old = readJson(path.join(DATA, file), []).filter((r) => r.week === WEEK && !r.is_sample);
  const total = (list) => d3sum(list, (r) => r.page_views || 0);
  const out = [];
  for (const p of ['ios', 'android']) {
    const mine = rows.filter((r) => r.platform === p), was = old.filter((r) => r.platform === p);
    if (!was.length || total(was) <= total(mine)) { out.push(...mine); continue; }
    if (!mergeRows) { out.push(...was); continue; }
    const byKey = new Map(was.map((r) => [keyOf(r), r]));
    for (const r of mine) { const o = byKey.get(keyOf(r)); byKey.set(keyOf(r), { ...(o || {}), ...r, page_views: Math.max(r.page_views || 0, o?.page_views || 0) }); }
    out.push(...byKey.values());
  }
  return out;
}
const d3sum = (list, f) => list.reduce((a, x) => a + f(x), 0);
const toRows = (key) => ['ios', 'android'].flatMap((p) => rowsOf(p === 'ios' ? ios : android, key === 'country' ? 'countries' : 'sources')
  .map(({ key: k, ...v }) => ({ week: WEEK, platform: p, [key]: k, ...v })));
merge('countries.json', keepRicherViews('countries.json', toRows('country'), (r) => r.country, { mergeRows: true }), replacedStore, recentWeeks(12));
merge('sources.json', keepRicherViews('sources.json', toRows('source'), (r) => r.source, { mergeRows: false }), replacedStore, recentWeeks(12));
if (ga) {
  merge('funnel.json', ga.funnel, (r) => thisWeek(r) || r.is_sample, recentWeeks(26));
  merge('tuning.json', ga.tuning, (r) => thisWeek(r) || r.is_sample, recentWeeks(26));
  merge('tuning_modes.json', ga.tuningModes, (r) => thisWeek(r) || r.is_sample, recentWeeks(26));
  merge('layouts.json', ga.layouts, (r) => thisWeek(r) || r.is_sample, recentWeeks(26));
  const cohorts = new Set(ga.retention.map((r) => r.cohort_week));
  merge('retention.json', ga.retention, (r) => cohorts.has(r.cohort_week) || r.is_sample, recentWeeks(26));
  merge('versions.json', markTesting(ga.versions), (r) => thisWeek(r) || r.is_sample, recentWeeks(12));
  merge('languages.json', ga.languages, (r) => thisWeek(r) || r.is_sample, recentWeeks(12));
}

writeJson(path.join(OUT, 'weeks', WEEK, 'feedback.json'), {
  week: WEEK, weekEnd: WEEK_END,
  reviews: weekReviews,
  unrepliedLowReviews: [...reviews.values()].filter((r) => !r.replied && r.rating <= 3 && r.date.slice(0, 10) >= addDays(WEEK, -21)),
  inAppFeedback: feedback || [],
});
writeJson(path.join(OUT, 'weeks', WEEK, 'status.json'), status);
const prevLatest = readJson(path.join(OUT, 'latest.json'), null);
if (!prevLatest || WEEK >= prevLatest.week) {
  writeJson(path.join(OUT, 'latest.json'), { week: WEEK, weekEnd: WEEK_END, generatedAt: status.generatedAt });
}
const failed = Object.entries(status.sources).filter(([, s]) => !s.ok).map(([k]) => k);
console.log(failed.length ? `done with failures: ${failed.join(', ')}` : 'done');
