#!/usr/bin/env node
// Weekly feedback fetcher for Harpie: App Store reviews, Play Store reviews,
// and in-app feedback (Firestore `feedback`). Prints one JSON document to
// stdout; the scheduled task turns it into the weekly report.
//
// Usage:
//   node tool/feedback_report/fetch.mjs            only items not reported before
//   node tool/feedback_report/fetch.mjs --commit   mark the last fetch as reported
//   node tool/feedback_report/fetch.mjs --days N   look back N days; ignores and
//                                                  never touches the checkpoint
//
// "Only new" works per source with a checkpoint plus remembered reviews:
//   - New items: dated from (its checkpoint - LOOKBACK) to now and never seen
//     before. The lookback catches reviews Apple publishes days after their
//     createdDate.
//   - Edited items: every review we have seen is remembered with a fingerprint
//     of rating + title + text. A changed fingerprint comes back once, flagged
//     `edited: true` with `previous: {rating, title, text}`, whatever its date.
//     App Store is scanned in full each run so edits to old reviews are seen;
//     Play only serves 7 days, but an edit bumps a review back into them.
//     In-app feedback is immutable (Firestore rules forbid updates).
//   - If Apple gives an edited review a new id, the new item is flagged
//     `likelyEditOf` when reviewer + territory match a remembered review.
//   - Unseen reviews older than the window (first run, full App Store scan)
//     are remembered silently, not reported.
//   - A fetch writes `.state.pending.json`; only `--commit` (run after the
//     report is written) promotes it to `.state.json`. A run that dies before
//     reporting repeats its items next time rather than losing them.
//   - A source that errors keeps its old checkpoint, so it catches up later.
//   - First run (no checkpoint): the last 7 days.
//
// No npm deps: JWTs are signed with Node's built-in crypto.
// Credentials (all local to this Mac):
//   App Store: env ASC_KEY_ID + ASC_ISSUER_ID (required), and the API key at
//              ASC_KEY_PATH (default ~/Documents/Security/AuthKey_<ASC_KEY_ID>.p8)
//   Play:      android/fastlane/play-store-key.json (fastlane service account)
//   Firestore: `gcloud auth print-access-token` (your gcloud login)

import fs from 'fs';
import crypto from 'crypto';
import path from 'path';
import { execFileSync } from 'child_process';
import { fileURLToPath } from 'url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(HERE, '../..');
const CFG = {
  ascKeyId: process.env.ASC_KEY_ID,
  ascIssuer: process.env.ASC_ISSUER_ID,
  ascKeyPath: process.env.ASC_KEY_PATH ||
    `${process.env.HOME}/Documents/Security/AuthKey_${process.env.ASC_KEY_ID}.p8`,
  ascAppId: '6761980826',
  playKeyPath: process.env.PLAY_STORE_JSON_KEY || path.join(REPO, 'android/fastlane/play-store-key.json'),
  playPackage: 'com.career010.harpie',
  firebaseProject: 'harpie-app',
};
const STATE_DIR = process.env.FEEDBACK_STATE_DIR || HERE;
const STATE = path.join(STATE_DIR, '.state.json');
const PENDING = path.join(STATE_DIR, '.state.pending.json');

const DAY = 864e5;
const FIRST_RUN_DAYS = 7;
const LOOKBACK_DAYS = 3;     // re-scan this far behind the checkpoint, dedupe by id
const PLAY_API_DAYS = 7;     // Play only serves reviews from the last 7 days

const args = process.argv.slice(2);
const daysIdx = args.indexOf('--days');
const manualDays = daysIdx >= 0 ? Number(args[daysIdx + 1]) : null;

const readJson = (p) => { try { return JSON.parse(fs.readFileSync(p, 'utf8')); } catch { return null; } };

// ---- --commit ---------------------------------------------------------------
if (args.includes('--commit')) {
  const pending = readJson(PENDING);
  if (!pending) { console.error('Nothing to commit (no pending fetch).'); process.exit(1); }
  fs.writeFileSync(STATE, JSON.stringify(pending, null, 2));
  fs.unlinkSync(PENDING);
  console.log(`Committed checkpoint: ${Object.entries(pending.sources)
    .map(([k, v]) => `${k} → ${v.until}`).join(', ')}`);
  process.exit(0);
}

const now = new Date();
const state = manualDays == null ? (readJson(STATE) || { sources: {} }) : { sources: {} };

function windowFor(name) {
  if (manualDays != null) {
    const since = new Date(now - manualDays * DAY);
    return { since, scanFrom: since };
  }
  const cp = state.sources[name]?.until ? new Date(state.sources[name].until) : null;
  if (!cp) { const since = new Date(now - FIRST_RUN_DAYS * DAY); return { since, scanFrom: since }; }
  return { since: cp, scanFrom: new Date(cp - LOOKBACK_DAYS * DAY) };
}

const textOf = (it) => (it.body ?? it.message ?? '').trim();
const fingerprint = (it) => crypto.createHash('sha1')
  .update(JSON.stringify([it.rating ?? null, (it.title ?? '').trim(), textOf(it)])).digest('hex').slice(0, 16);

// Split fetched items into new / edited / already reported, and return the
// updated memory of every review seen so far.
function diff(name, items, scanFrom) {
  if (manualDays != null) return { fresh: items, seen: {} };
  const seen = { ...(state.sources[name]?.seen || {}) };
  const fresh = [];
  for (const it of items) {
    const h = fingerprint(it);
    const prev = seen[it.id];
    if (prev && prev.h === h) continue;
    if (prev) {
      it.edited = true;
      it.previous = { rating: prev.r, title: prev.ti, text: prev.t };
      fresh.push(it);
    } else if (new Date(it.date) >= scanFrom) {
      const twin = it.author && Object.entries(seen).find(([id, s]) =>
        s.a === it.author && (s.terr ?? null) === (it.territory ?? null) && !items.some((x) => x.id === id));
      if (twin) {
        it.likelyEditOf = twin[0];
        it.previous = { rating: twin[1].r, title: twin[1].ti, text: twin[1].t };
      }
      fresh.push(it);
    } // else: older than the window and never seen → remember silently
    seen[it.id] = {
      h, d: it.date, r: it.rating ?? null, ti: it.title, t: textOf(it).slice(0, 500),
      a: it.author, terr: it.territory,
    };
  }
  return { fresh, seen };
}

const b64 = (o) => Buffer.from(typeof o === 'string' ? o : JSON.stringify(o)).toString('base64url');

async function getJson(url, opts) {
  const res = await fetch(url, opts);
  const body = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`${res.status} ${url.split('?')[0]}: ${JSON.stringify(body.errors || body.error || body).slice(0, 300)}`);
  return body;
}

// ---- App Store Connect -----------------------------------------------------
// Scans every review (needed to see edits to old ones) unless --days is given.
async function appStore({ scanFrom }) {
  const stopAt = manualDays != null ? scanFrom : null;
  if (!CFG.ascKeyId || !CFG.ascIssuer) {
    throw new Error('set ASC_KEY_ID and ASC_ISSUER_ID (App Store Connect API key id and issuer id)');
  }
  const t = Math.floor(Date.now() / 1000);
  const unsigned = b64({ alg: 'ES256', kid: CFG.ascKeyId, typ: 'JWT' }) + '.' +
    b64({ iss: CFG.ascIssuer, iat: t, exp: t + 1100, aud: 'appstoreconnect-v1' });
  const sig = crypto.sign('sha256', Buffer.from(unsigned),
    { key: fs.readFileSync(CFG.ascKeyPath), dsaEncoding: 'ieee-p1363' }).toString('base64url');
  const headers = { authorization: `Bearer ${unsigned}.${sig}` };

  const items = [];
  let url = `https://api.appstoreconnect.apple.com/v1/apps/${CFG.ascAppId}/customerReviews` +
    `?sort=-createdDate&limit=200&include=response`;
  while (url) {
    const page = await getJson(url, { headers });
    let older = false;
    for (const r of page.data) {
      const a = r.attributes;
      if (stopAt && new Date(a.createdDate) < stopAt) { older = true; break; }
      items.push({
        id: r.id, date: new Date(a.createdDate).toISOString(), rating: a.rating, title: a.title, body: a.body,
        author: a.reviewerNickname, territory: a.territory,
        developerResponded: Boolean(r.relationships?.response?.data),
      });
    }
    url = older ? null : page.links?.next;
  }
  return { items };
}

// ---- Google Play -----------------------------------------------------------
async function playStore({ scanFrom }) {
  const k = JSON.parse(fs.readFileSync(CFG.playKeyPath, 'utf8'));
  const t = Math.floor(Date.now() / 1000);
  const unsigned = b64({ alg: 'RS256', typ: 'JWT' }) + '.' + b64({
    iss: k.client_email, scope: 'https://www.googleapis.com/auth/androidpublisher',
    aud: 'https://oauth2.googleapis.com/token', iat: t, exp: t + 3600,
  });
  const sig = crypto.sign('RSA-SHA256', Buffer.from(unsigned), k.private_key).toString('base64url');
  const tok = await getJson('https://oauth2.googleapis.com/token', {
    method: 'POST', headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${unsigned}.${sig}`,
  });
  const headers = { authorization: `Bearer ${tok.access_token}` };

  const items = [];
  let token = '';
  do {
    const page = await getJson(`https://androidpublisher.googleapis.com/androidpublisher/v3/applications/` +
      `${CFG.playPackage}/reviews?maxResults=100${token ? `&token=${encodeURIComponent(token)}` : ''}`, { headers });
    for (const r of page.reviews || []) {
      const uc = r.comments?.find((c) => c.userComment)?.userComment;
      if (!uc) continue;
      const date = new Date(Number(uc.lastModified.seconds) * 1000).toISOString();
      if (manualDays != null && new Date(date) < scanFrom) continue;
      items.push({
        id: r.reviewId, date, rating: uc.starRating, body: uc.text?.trim(), author: r.authorName,
        language: uc.reviewerLanguage, appVersion: uc.appVersionName, device: uc.deviceMetadata?.productName || uc.device,
        androidOs: uc.androidOsVersion,
        developerResponded: Boolean(r.comments?.some((c) => c.developerComment)),
      });
    }
    token = page.tokenPagination?.nextPageToken || '';
  } while (token);
  return { items };
}

// ---- Firestore in-app feedback ----------------------------------------------
async function inAppFeedback({ scanFrom }) {
  const token = execFileSync('gcloud', ['auth', 'print-access-token'], { encoding: 'utf8' }).trim();
  const rows = await getJson(
    `https://firestore.googleapis.com/v1/projects/${CFG.firebaseProject}/databases/(default)/documents:runQuery`,
    {
      method: 'POST',
      headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' },
      body: JSON.stringify({ structuredQuery: {
        from: [{ collectionId: 'feedback' }],
        where: { fieldFilter: { field: { fieldPath: 'createdAt' }, op: 'GREATER_THAN_OR_EQUAL',
          value: { timestampValue: scanFrom.toISOString() } } },
        orderBy: [{ field: { fieldPath: 'createdAt' }, direction: 'DESCENDING' }],
      } }),
    });
  const val = (f) => f && (f.stringValue ?? f.integerValue ?? f.doubleValue ?? f.timestampValue ?? f.booleanValue);
  const items = rows.filter((r) => r.document).map(({ document: d }) => {
    const f = d.fields;
    return {
      id: d.name.split('/').pop(), date: new Date(val(f.createdAt)).toISOString(), message: val(f.message),
      trigger: val(f.trigger), rating: f.rating ? Number(val(f.rating)) : null, locale: val(f.locale),
      platform: val(f.platform), appVersion: val(f.appVersion), osVersion: val(f.osVersion), deviceModel: val(f.deviceModel),
    };
  });
  return { items };
}

// ---- Run ---------------------------------------------------------------------
const FETCHERS = { appStore, playStore, inAppFeedback };
const out = { mode: manualDays != null ? `manual --days ${manualDays}` : 'since last report', now: now.toISOString(), sources: {} };
const next = { sources: { ...state.sources } };
const warnings = [];

await Promise.all(Object.entries(FETCHERS).map(async ([name, fn]) => {
  const w = windowFor(name);
  const src = { since: w.since.toISOString(), until: now.toISOString() };
  try {
    const { items } = await fn(w);
    const { fresh, seen } = diff(name, items, w.scanFrom);
    src.items = fresh;
    next.sources[name] = { until: now.toISOString(), seen };
  } catch (e) {
    src.error = String(e.message || e);
    src.items = [];
    warnings.push(`${name}: fetch failed; its checkpoint was not moved, so the next run catches up.`);
  }
  if (name === 'playStore' && now - w.since > PLAY_API_DAYS * DAY) {
    const span = manualDays != null ? `asked for ${manualDays} days` : `${((now - w.since) / DAY).toFixed(1)} days since the last report`;
    warnings.push(`playStore: ${span}, but Google only ` +
      `serves the last ${PLAY_API_DAYS}. Play reviews from ${w.since.toISOString().slice(0, 10)} to ` +
      `${new Date(now - PLAY_API_DAYS * DAY).toISOString().slice(0, 10)} may be missing; check Play Console.`);
  }
  out.sources[name] = src;
}));
out.warnings = warnings;

if (manualDays == null) fs.writeFileSync(PENDING, JSON.stringify(next, null, 2));
console.log(JSON.stringify(out, null, 2));
