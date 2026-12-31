# Weekly growth dashboard — setup

How the numbers get from the stores and Firebase to the dashboard, and the
one-time setup each piece needs.

```
Firebase Analytics (app events)  ─┐
App Store Connect API             ├─► .github/workflows/metrics.yml ─► private repo   ─► scheduled task ─► dashboard
Google Play (bulk reports, API)   │    (tool/metrics/fetch.mjs)        harpie-metrics     (Claude, daily)    (claude.ai)
Firestore in-app feedback        ─┘
```

- **Daily, started by the report:** the workflow saves new store reviews (Google Play's
  API only keeps 7 days of them) and the per-day numbers (`data/daily.json`:
  one row per day and platform: downloads, page views, impressions, revenue,
  Firebase users and tuning sessions; active users per app version go to
  `data/versions_daily.json`; Crashlytics crash-free users, crashes, non-fatal
  errors and ANRs go to `data/crashes_daily.json`, crashes per app version to
  `data/crash_versions_daily.json`, and the top issues of the last 7 and 28
  days to `data/crash_issues.json`; how tuning sessions ended per app version
  goes to `data/tuning_versions_daily.json`, `data/tuning_versions.json` and
  `data/tuning_phones.json`; how listening began, "Listen on open" switched
  on or off, and strings in tune per session go to `data/tuning_details.json`).
  The last 14 days are re-collected each
  run because the stores publish late; `--daily-from YYYY-MM-DD` (workflow
  input `daily_from`) backfills older days, once, from the first data day.
  The dashboard's Day / Week / Month switch reads it. Android revenue by day
  uses the payout lines once the month's earnings report is out, and 85% of
  the sale price before that.
- **Weekly, Wednesday (UTC):** the full report for the previous Monday–Sunday.
  Wednesday leaves time for Apple's and Play's daily reports to arrive.
- **Daily 00:00 Taiwan time (16:00 UTC):** a Claude scheduled task ("Harpie daily growth
  report") first starts this workflow (Actions API `workflow_dispatch`:
  `reviews_only=true` most days; the full report with an explicit `week` on
  its Wednesday-UTC run, i.e. Thursday 00:00 Taiwan time, or on any later run
  if that week's report is still missing), waits for the run to finish (1–3
  minutes), then reads the private repo and uploads `data/daily.json` and
  `data/versions_daily.json` to the dashboard. On the first run after a new
  weekly report lands it also replaces the weekly datasets and writes that
  week's findings and feedback themes, so the weekly charts change once a week.
- **Fallback, daily 05:23 UTC:** the workflow's own schedule (GitHub starts it
  hours late, ~14:30 UTC) collects only reviews and per-day numbers, so
  nothing is lost if the scheduled task misses a day. It never writes the
  weekly report; the next scheduled task run catches up a missed week.

**Why a private repo:** this repo is public, and so are its Actions logs and
artifacts. Download counts and users' feedback must not land here. The
script prints only one status line per source, never a number or a message.

## 1. Private metrics repo

1. Create a **private** repo `elinlin010/harpie-metrics` with a README (an
   empty repo can't be checked out). Another name works if you set the
   Actions variable `METRICS_REPO` to it.
2. Make a deploy key:
   ```bash
   ssh-keygen -t ed25519 -N '' -C harpie-metrics -f harpie-metrics-key
   ```
3. In **harpie-metrics** → Settings → Deploy keys → Add: paste
   `harpie-metrics-key.pub`, tick **Allow write access**.
4. In **harp-tuner** → Settings → Secrets and variables → Actions → New
   secret `METRICS_REPO_DEPLOY_KEY`: paste `harpie-metrics-key` (the private
   half). Then delete both files.

## 2. App Store Connect

Apple's analytics reports need an **Admin** key (only Admin may create the
ongoing report request), and the sales report needs Admin, Finance or Sales.
The release key is App Manager, so the workflow takes a separate key when it
exists and falls back to the release key otherwise (reviews only).

1. App Store Connect → Users and Access → Integrations → App Store Connect
   API → Team Keys → **+**. Name `Harpie metrics`, Access **Admin**.
   Download the `.p8` (only once).
2. harp-tuner → Settings → Secrets and variables → Actions:
   - secret `METRICS_ASC_KEY_ID`: the new key's Key ID
   - secret `METRICS_ASC_KEY_P8_BASE64`: `base64 -i AuthKey_<KEYID>.p8 | pbcopy`
   - secret `METRICS_ASC_ISSUER_ID`: the Issuer ID shown above the Team Keys
     list (the same for every key). The release workflow's copy lives in the
     `production` environment, which the Metrics job can't read.
3. Variable `ASC_VENDOR_NUMBER` (Payments and Financial Reports, top left):
   complete download counts from the sales report. Without it, iOS downloads
   come from analytics, which only counts users who share analytics.

Apple delivers the first daily analytics reports 1–2 days after the first
run creates the report request.

## 3. Google Play

Reuses the `PLAY_SERVICE_ACCOUNT_JSON` secret.

1. Play Console → Users and permissions → the service account → Account
   permissions: tick **View app information and download bulk reports**.
2. Play Console → Download reports → Statistics → **Copy Cloud Storage URI**
   (`gs://pubsite_prod_rev_…`). Set it as the Actions **variable**
   `PLAY_REPORTS_BUCKET`.
3. Enable the **Google Play Developer Reporting API** in the service
   account's Google Cloud project (for crash and ANR rates).

## 4. Firebase (Firestore feedback + Analytics)

1. Firebase console → Project settings → Integrations → **Google
   Analytics**: link it if it isn't. Note the GA4 **property ID** (Analytics →
   Admin → Property details) and set it as the Actions **variable**
   `GA4_PROPERTY_ID`.
2. Google Cloud console (project `harpie-app`) → IAM → Service accounts →
   create `metrics-reader`, role **Cloud Datastore Viewer**. Keys → Add key →
   JSON. Save the whole file as the secret `FIREBASE_SERVICE_ACCOUNT_JSON`.
3. Enable the **Google Analytics Data API** in the same project.
4. Analytics → Admin → Property access management → add the service
   account's email as **Viewer**.
5. Crashlytics: enable the **Firebase Crashlytics API** in the same project
   and give the service account the role **Firebase Crashlytics Viewer**
   (IAM → the account → Add another role). Crashlytics keeps 90 days, so a
   `daily_from` backfill gets crash numbers only for those.
6. Analytics → Admin → Custom definitions → create these **event-scoped
   custom dimensions** (the tuning-outcome chart needs them):
   `harp`, `mode`, `outcome` (event parameter = same name). For the
   layout numbers (`data/layouts.json`): user-scoped `layout` and
   `install_cohort` (2.0.0+: `new` or `upgrade`) and event-scoped
   `layout`, `source`, `choice` (`layout_changed`,
   `layout_offer_answered`, and the new-install questions
   `instrument_question_answered`, `lever_setup_answered`). For the theme
   numbers (`data/app_themes.json`):
   user-scoped `theme` (the theme each user has; set at app open from
   2.0.2, at tuning start from 1.5.3) and event-scoped `theme`, `from`,
   `source` (`theme_changed`: themes picked and left). For listen on open:
   event-scoped `start` (`tuning_start`: tapped or automatic) and `to`
   (`listen_on_open_changed`), and for strings per session event-scoped
   `strings_in_tune` (`tuning_end`); all three feed
   `data/tuning_details.json`. Optional: user-scoped
   `harp`, `lever_strings`. A dimension counts only from the day it is
   registered.

## 5. App store privacy answers (before the release with analytics)

Firebase Analytics ships in the app from this change. Both store forms must
say so before that version is submitted.

- **App Store Connect → App Privacy:** add **Usage Data → Product
  Interaction** and **Identifiers → Device ID**, both *Analytics*, *not
  linked to the user*, *not used for tracking*. Also **Diagnostics → Crash
  Data** for Crashlytics: *App Functionality*, not linked, not used for
  tracking. `ios/Runner/PrivacyInfo.xcprivacy` already declares all three.
- **Google Play → Data safety:** add **App activity → App interactions** and
  **Device or other IDs**, *collected*, *not shared*, purpose *Analytics*,
  optional (users can turn it off). For Crashlytics: **App info and
  performance → Crash logs**, *collected*, *not shared*, purpose *App
  functionality*. Play Console → App content →
  **Advertising ID**: "No" — the app removes the `AD_ID` permission.
- **EU (GDPR / ePrivacy):** analytics is on by default with an opt-out
  switch in settings. Strict readings of EU rules want opt-in consent before
  any analytics storage. If you want that for EU users, add a first-launch
  consent prompt for EEA locales.

## 6. Test it

1. Actions → **Metrics** → Run workflow (leave *week* empty). The log
   shows one `ok` / `failed` line per source; the details are in
   `harpie-metrics/weeks/<week>/status.json`.
2. Firebase Analytics numbers start only once a build with analytics is
   installed by users; until then those sources report zeros.

## Backfill older weeks

Actions → Metrics → Run workflow with **backfill_weeks** (e.g. `12`) also
collects that many weeks before the report week, oldest first. Older weeks
get what the stores keep history for: iOS downloads (sales report), Android
installs, store traffic and ratings (Play exports), and in-app feedback. They
get no App Store analytics (only from the report request onward), no reviews
(Play's API keeps 7 days), no iOS rating (the lookup only knows today's) and
no usage analytics before the release that added it. A backfill never moves
`latest.json` back, so the weekly report is unaffected.

**iOS page views for past weeks:** tick **asc_snapshot** on a manual run. The
first run asks Apple for a one-time history snapshot; Apple prepares it within
a day or two, and running again with the box ticked fills page views,
impressions, traffic sources, deletions, sessions and crashes into the iOS
weeks already collected (it never replaces sales-report downloads). Status:
`snapshot-status.json` in the metrics repo.

## Revenue (paid upfront)

The dashboard's Revenue section reads net revenue, paid downloads, refunds and the average price paid.
Both stores report these in the files the workflow already reads:

- **App Store:** the weekly sales report (`ASC_VENDOR_NUMBER`): Developer Proceeds per unit, Customer Price, refunds as negative units.
- **Google Play:** the monthly `sales/` and `earnings/` zip exports in the reports bucket. These need one more
  permission on the service account: Play Console → Users and permissions → the service account → Account
  permissions → **View financial data, orders, and cancellation survey responses** → Apply. Without it the
  rest of Play still works, Android revenue stays empty and `status.json` says why.

Amounts are converted to US dollars at the week's last day: the ECB's rate (Frankfurter), then, for currencies the ECB
doesn't publish (TWD, AED, ...), a daily open dataset (jsDelivr / currency-api). A week with no rate stays empty, never guessed.
Weeks collected before this was added have no revenue fields; re-run the backfill (`backfill_weeks`) to fill them.

## What the app logs

See `lib/services/tuning_analytics.dart`. Events: `tuning_start` {start: `tap` | `auto`;
`auto` = Harpie started listening by itself on opening, logged only once a pitch is
heard}, `listen_on_open_changed` {to: `on` | `off`},
`tuning_end` {mode, harp, outcome, duration_s, strings_in_tune, mode_switches},
`tuning_mode` {mode, harp, outcome, duration_s} (one per mode a session used:
the per-mode count, never `mixed`), `mode_switch` {to, harp},
`first_pitch` and `first_in_tune` (once per install), `mic_denied`,
`reference_tone`, `feedback_prompt_shown`, `feedback_sent`. Plus Firebase's
own `first_open`, `session_start`, `app_remove` (Android). No advertising ID,
no account, no free text.

Opt-outs are not an Analytics event: once collection stops the SDK may drop
its last event. Turning "Share usage stats" off writes one Firestore document
to `usage_stats_off` {source: `notice` | `settings`, platform, appVersion,
createdAt}, with no user, install or device ID. `fetch.mjs` counts them per
week as `stats_opt_outs` and `stats_opt_outs_notice` (turned off from the
first-launch notice). The collection's create rule is in `firestore.rules`;
deploy it once with `firebase deploy --only firestore:rules`, or writes are
refused.
