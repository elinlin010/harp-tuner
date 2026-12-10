# Releasing Harpie

Releases go out from GitHub Actions (`.github/workflows/release.yml`):

| Store | What happens |
|---|---|
| Google Play | The signed AAB goes to the **production** track for **all users**. Google reviews it first. |
| App Store | The version's build that is already in **TestFlight** (uploaded by Xcode Cloud) is **submitted for review** and **released automatically** when Apple approves it. Input `ios_build` picks a build; empty means the newest. |

So you can test on TestFlight first and ship exactly that build. Only if the
version has no build in App Store Connect at all does the workflow build and
upload its own IPA.

When both stores accept the build, the workflow tags `v<version>` and creates
a GitHub Release with the AAB and APK (and the IPA, when it built one).

## How to release

Usually in two steps:

1. **Test:** bump `VERSION` and `pubspec.yaml` (`1.5.1+35`) in a small PR and
   merge it. Xcode Cloud uploads the new version to TestFlight. Test it there.
2. **Release:** in Claude Code (cloud or local), run **`/release`**. It sees
   that the version is already bumped and keeps it (it bumps only when the
   version in `pubspec.yaml` was already released), writes the store "What's
   New" in all 12 languages, runs the checks and opens a release PR. After you
   merge the PR it asks which TestFlight build you tested, asks once more,
   then starts the workflow.

By hand:

1. Bump `VERSION` and `pubspec.yaml` (`1.5.1+35`) unless that version isn't
   released yet, and add a `CHANGELOG.md` entry.
2. Write `store/release_notes/<build>/{en,de,fr,it,es,nl,pl,sr,ja,ko,zh,zh_TW}.txt`. Each one is
   at most 500 characters, with no ♭ ♮ ♯ (write `Ab1`) and no emoji. Check
   them with:
   ```bash
   dart tool/release/check_release_notes.dart
   ```
3. Merge to `main`, then either click **Actions → Release → Run workflow** on
   `main` (set `ios_build` to the TestFlight build you tested, or leave it
   empty for the newest), or push the tag:
   ```bash
   git tag v1.5.1 && git push origin v1.5.1
   ```

**Store listing text** (title, short description, description) lives in
`store/listing/<locale>/` for all ten app locales, and every release sends
the same text to both stores: `title.txt` is the Play title and the App Store
name, `description.txt` the description on both, `short_description.txt` is
Play's short description. Play gets a listing in every app language (missing
ones are created); the App Store gets the languages its listing has. The App
Store's subtitle, keywords and promotional text are still edited in App Store
Connect. Edit the files in a PR and check them with:

```bash
dart tool/release/check_store_listing.dart
```

The App Store only takes a new name or description with a new version, so
listing changes go live with the next release on both stores.

**Screenshots** go up automatically when `store/screenshots/` changed since
the last `v*` tag: Google Play's phone screenshots and every App Store size are
replaced, for listing languages that already exist and have a full set in the
repo (today en and zh_TW; other languages keep what the store has). To refresh
them, re-render and keep only real changes:

```bash
tool/store_screenshots/generate.sh en fr zh_TW
```
```bash
python3 tool/store_screenshots/compare.py
```

`compare.py` restores files that only differ by rendering noise and writes
before | after images to `build/store_screenshots/compare/`. The Release
workflow's `screenshots` input forces an upload (`always`) or skips it
(`never`). An upload replaces the whole set for that language, including
screenshots added by hand in the store consoles.

If one store fails, fix the cause and run the workflow again with
`platforms` set to only that store.

To ship an older version that `main` has moved past, run the workflow on a
`release/<version>` branch cut from that commit, with the release tooling and
notes added. `/release` knows how.

Release notes go to every store listing language that matches a note
(`en` → en-US, en-GB; `zh_TW` → zh-TW, zh-Hant; `zh` → zh-CN, zh-Hans). A
note never adds a new language to a listing.

## One-time setup

Add these in GitHub under **Settings → Secrets and variables → Actions**. You
can also set each one from your own computer with
`gh secret set NAME < file`.

### Google Play

The Android signing secrets already exist (`ANDROID_KEYSTORE_BASE64`,
`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`).
Add one more:

| Secret | Value |
|---|---|
| `PLAY_SERVICE_ACCOUNT_JSON` | The service account's JSON key, the whole file. |

To create it:

1. In Google Cloud Console, pick or create a project and enable the
   **Google Play Android Developer API**.
2. Create a service account in that project and add a **JSON key**. The JSON
   file downloads.
3. In Play Console → **Users and permissions**, invite the service account's
   email. For Harpie, give it **View app information** and **Release to
   production, exclude devices, and use Play App Signing**.
4. Set the secret from the downloaded file:
   ```bash
   gh secret set PLAY_SERVICE_ACCOUNT_JSON < play-service-account.json
   ```

### Google Play internal testing (test builds from `main`)

Every push to `main` also uploads a test build to Play's **internal testing**
track (`android.yml`, job "Google Play (internal testing)", fastlane lane
`android internal`). Testers get each one from the Play Store within minutes,
with automatic updates. Internal testers install the paid app free; open and
closed testers would have to buy it. Its version code is the pubspec build ×
10000 + the workflow's run number (1.6.0+37 on run 112 → 370112), so it never
clashes with the production release, which uses the pubspec build.

One-time setup:

1. **Service account permission:** Play Console → **Users and permissions** →
   the service account → app permissions for Harpie → also tick **Release
   apps to testing tracks**.
2. **Testers:** Play Console → Harpie → **Test and release → Testing →
   Internal testing → Testers** → create an email list with the Google
   account(s) used in the Play Store on the test phone(s) (up to 100), tick
   it, and save.
3. **Opt in once:** on the same tab, **Copy link**, open it on the phone while
   signed in to that Google account, and accept. Then install Harpie from the
   Play Store link it shows. Later builds arrive as normal Play Store updates.

Without `PLAY_SERVICE_ACCOUNT_JSON` or the signing secrets the job only warns
and skips. A tester who leaves the program keeps the higher test version code,
so the Play Store can't move them back to production: uninstall and reinstall.

### App Store

| Secret | Value |
|---|---|
| `APP_STORE_CONNECT_KEY_ID` | The API key's Key ID |
| `APP_STORE_CONNECT_ISSUER_ID` | The Issuer ID shown above the keys list |
| `APP_STORE_CONNECT_KEY_P8_BASE64` | `base64 -i AuthKey_XXXX.p8` |
| `IOS_DIST_CERT_P12_BASE64` | `base64 -i distribution.p12` |
| `IOS_DIST_CERT_PASSWORD` | The password you gave the .p12 when exporting it |
| `IOS_PROVISIONING_PROFILE_BASE64` | `base64 -i Harpie_App_Store.mobileprovision` |

1. **API key:** App Store Connect → **Users and Access → Integrations → App
   Store Connect API → Team Keys**. Generate a key with the **App Manager**
   role and download the `.p8`. You can only download it once.
2. **Distribution certificate:** on a Mac that has the **Apple Distribution**
   certificate *with its private key*, open Keychain Access → My Certificates,
   right-click it → Export → `.p12`, and set a password. If no Mac has the
   private key (for example, only Xcode Cloud ever signed), create a new one
   in Xcode → Settings → Accounts → Manage Certificates → + → Apple
   Distribution, then regenerate the profile below so it includes it.
3. **Provisioning profile:** developer.apple.com → Certificates, IDs &
   Profiles → Profiles → **Harpie App Store** (App Store, `com.career010.harpie`)
   → Download. The name must stay `Harpie App Store`, which
   `ios/ExportOptions.plist` and the Xcode project use.

The certificate and the profile expire after a year. When the iOS job fails
on signing, renew them and update the two secrets.

**Xcode Cloud:** keep its workflow uploading `main` builds to App Store
Connect (TestFlight). The release workflow submits those builds rather than
uploading its own, so the two don't clash. The iOS signing secrets above are
needed only for the fallback, when a version has no build in App Store Connect.

### Optional

- **Staged rollout on Play:** add an Actions **variable** (not a secret)
  `PLAY_ROLLOUT`, e.g. `0.2` for 20%. Unset or `1` means everyone. Raise the
  percentage later in Play Console → Production → Manage rollout.
- **Approval before upload:** both store jobs run in the GitHub environment
  `production`. Under Settings → Environments → production → Required
  reviewers, add yourself to get a button to approve before anything is
  uploaded. On a private repository this needs a paid GitHub plan.
