---
name: release
description: Release Harpie to Google Play and the App Store. Bumps the version only when it hasn't been bumped since the last release, writes the store "What's New" in all 12 languages, re-renders the store screenshots and keeps the ones that changed, runs the checks, opens the release PR, then starts the Release workflow, which publishes to Google Play and submits the tested TestFlight build to the App Store. Use when the user asks to release, publish, ship to the stores, push a version to production, or retry a failed store upload.
---

# Release Harpie to the stores

The stores are updated by `.github/workflows/release.yml`, not from this
machine. This skill prepares the release and starts that workflow. The same
steps work in a cloud session and in local Claude Code.

How a version gets to users:

1. The version in `pubspec.yaml` is bumped and merged to `main`. On every
   push to `main`, **Xcode Cloud** builds iOS and uploads the build to
   **TestFlight** with its own build number, e.g. `1.5.1 (67)`. The user can
   test it there; nobody else gets it.
2. The release PR adds the CHANGELOG entry and the store "What's New".
3. The Release workflow publishes that version:
   - **Google Play:** builds the AAB and uploads it to the **production**
     track for **all users** (`release_status: completed`). Google still
     reviews the update before users get it. If the repo variable
     `PLAY_ROLLOUT` is set (e.g. `0.2`), it becomes a staged rollout instead.
   - **App Store:** **submits the TestFlight build of that version** (the
     newest, or the one given in input `ios_build`) **for review** and sets it
     to **release automatically** once Apple approves it. There is no phased
     release. The build the user tested is the build that ships. Only when
     the version has no build in App Store Connect at all does the workflow
     build, upload and submit its own IPA (build number from `pubspec.yaml`).
   - **Screenshots:** if `store/screenshots/` changed since the last `v*`
     tag, both stores' screenshots are replaced with the repo's, only for
     listing languages that already exist and have a full set (today: en,
     zh_TW). Input `screenshots` overrides this (`always` / `never`).
   - When every selected store has accepted the build, it tags `v<version>`
     and creates a GitHub Release.

Credentials live in GitHub secrets (see `RELEASING.md`). Never ask the user to
paste keys, certificates or passwords into the chat.

## Phase 1: prepare the release PR

1. **Sync.** `git fetch origin main --tags`. Base the release on `origin/main`.
   Stop if the working tree has uncommitted changes you didn't make.

2. **Find the live version.**
   - Last release: the newest `v*` tag (`git tag -l 'v*' --sort=-v:refname | head -1`).
   - **If there are no `v*` tags yet**, ask the user which version is live on
     each store. Versions used to be bumped in feature PRs; `git log
     --oneline -- VERSION` lists them, and `CHANGELOG.md` has an entry per
     release.

3. **Is the version already bumped?** Decide this before anything else.
   Compare the version in `pubspec.yaml` on `origin/main` with the live one:
   - **Higher than live** (bumped already, for example to test on
     TestFlight): release it **as it is**. Tell the user "`1.5.1+35` is set
     and not released yet, so I'll release that", and skip step 5. Don't bump
     again: that version may already be in TestFlight, and a new version
     would ship a build nobody tested. If commits since the bump call for a
     bigger step (a `feat` after a patch bump), mention it once and let the
     user choose; never re-bump on your own.
   - **Same as live** (already released): bump it in step 5.
   - **Lower than live**, or the two stores have different live versions:
     stop and ask the user.

4. **Find what's unreleased.** Read every commit since the live version
   (`git log <last>..origin/main`, or since the commit that set the live
   version in `VERSION`), the PR descriptions, and any `CHANGELOG.md` entries
   newer than the live version. The notes cover all of it.

5. **Bump, only when step 3 says so.** Propose `MAJOR.MINOR.PATCH+BUILD`: any
   `feat` → minor, otherwise patch, build number +1. Confirm with
   AskUserQuestion, listing the changes the release includes. Set the same
   string in `VERSION` and in `pubspec.yaml`'s `version:` line (Flutter format
   `1.5.1+35`, never four parts).

   A new version reaches TestFlight only once it is merged to `main`. If the
   user wants to test before releasing (the usual case), offer a **bump-only
   PR** first (`chore: bump version to <version> for TestFlight`, just
   `VERSION` and `pubspec.yaml`), and continue with step 6 after they have
   tested. The next `/release` then finds the version already bumped.

6. **CHANGELOG.** Add `## [x.y.z+b] - YYYY-MM-DD` at the top of
   `CHANGELOG.md` if it isn't there yet, in the existing style: Added /
   Changed / Fixed, plain user-facing sentences, iOS- or Android-only changes
   labelled as such.

7. **Store "What's New".** Write `store/release_notes/<build>/<locale>.txt`
   for **all twelve** locales: `en`, `de`, `fr`, `it`, `es`, `nl`, `pl`, `sr`, `ja`, `ko`, `zh`, `zh_TW`. `<build>`
   is always the build number in `pubspec.yaml`, even though the App Store
   build has Xcode Cloud's number. The workflow sends each note to every
   store listing in that language (en → en-US/en-GB, zh_TW → zh-TW/zh-Hant,
   zh → zh-CN/zh-Hans) and never adds a language to a listing. Rules (the
   checker enforces 1–3):
   1. **At most 500 characters** (Google Play's limit). Aim for 2–4 short sentences.
   2. **No ♭ ♮ ♯.** App Store Connect won't save them. Write `Ab1`, `Eb7`,
      `4G–1Ab`. When the text is about the symbols themselves, use words:
      "flat and sharp signs" / "Be- und Kreuzvorzeichen" / "les bémols et les
      dièses" / "i simboli di bemolle e diesis" / 「降記號與升記號」 (zh: 「降号与升号」).
   3. **No emoji** or pictographic symbols (✓ ★ ♪ …).
   4. Write for someone updating **from the version live in the store**, not
      from the last build: cover everything since then and leave out
      behind-the-scenes work unless it's all there is.
   5. One text goes to both stores. If a change only affects one platform,
      say so ("On iPhone, …").
   6. Name settings and screens exactly as the app does in that language;
      copy the labels from `lib/l10n/app_<locale>.arb`.
   7. Same content in every language; translate, don't rewrite.

8. **Screenshots.** Re-render them and keep only real changes:
   ```bash
   tool/store_screenshots/generate.sh en fr zh_TW
   ```
   ```bash
   python3 tool/store_screenshots/compare.py
   ```
   - Render with the Flutter version in `ios/ci_scripts/ci_post_clone.sh`
     (`FLUTTER=/path/to/flutter/bin/flutter`). Needs Pillow
     (`pip install pillow`); fonts download on the first run.
   - `compare.py` restores every screenshot that only differs by rendering
     noise, so `git status store/screenshots` lists real changes only, and
     writes before | after images to `build/store_screenshots/compare/`.
   - **None changed:** go on to step 9.
   - **Some changed:** open each before | after image yourself. Check every
     scene still shows what `store/screenshots/README.md` says (nothing cut
     off, no overflow, the right theme). If a scene looks wrong, stop and fix
     the scene in `tool/store_screenshots/store_screenshots_test.dart` in its
     own PR before releasing; never ship a broken screenshot. Otherwise show
     the user the before | after images (send the files) in step 10.

9. **Check.** Run, and fix anything that fails:
   ```bash
   dart tool/release/check_release_notes.dart
   ```
   ```bash
   dart tool/release/check_store_listing.dart
   ```
   ```bash
   flutter analyze
   ```
   ```bash
   flutter test
   ```
   Flutter may be at `../flutter/bin/flutter` if it isn't on PATH.

10. **Show the user** the English note, the CHANGELOG entry and any changed
   screenshots, and ask for approval before committing. Offer to show the
   other languages.

11. **Commit and open a PR.** One commit, `chore(release): v<version>`,
    holding `CHANGELOG.md`, `store/release_notes/<build>/` and any changed
    `store/screenshots/` files, plus `VERSION` and `pubspec.yaml` if step 5
    bumped them. Say in the PR description which screenshots change: the
    workflow will upload them. Push to the branch
    your session must use (a cloud session names it in its instructions).
    Otherwise use `release/v<version>`. Open the PR against `main`. The
    Android workflow runs analyze and tests on it.

## Phase 2: publish (after the release PR is merged to main)

12. **Which iOS build?** The workflow submits the **newest** TestFlight build
    of the version unless input `ios_build` names one. Xcode Cloud uploads a
    build on every push to `main` (merging the release PR adds one too, with
    only notes changed), so ask the user which build they tested; TestFlight
    shows it as "1.5.1 (67)". Pass that number as `ios_build`, or leave it
    empty for the newest. If they haven't tested on TestFlight, say so in
    the confirmation below.

13. **Confirm first, every time.** This step is public and can't be undone.
    Ask with AskUserQuestion: "Publish v<version> to all Google Play users,
    and submit TestFlight build <version> (<n>, or the newest) for App Store
    review, released automatically on approval?" If screenshots changed, add
    "and replace the store screenshots for <languages>". Options: both stores /
    Android only / iOS only / not now. Earlier approval in the conversation
    does not count.

14. **Start the workflow** on `main` (or the `release/*` branch) with input `platforms` = `both`,
    `android` or `ios`, and `ios_build` when step 12 picked a build. Use
    whichever you have:
    - GitHub MCP tool `actions_run_trigger` (method `run_workflow`, workflow
      `release.yml`, ref `main`, inputs `{"platforms": "both", "ios_build": "67"}`;
      leave out `ios_build` for the newest);
    - or the GitHub CLI where it's allowed:
      ```bash
      gh workflow run release.yml --ref main -f platforms=both -f ios_build=67
      ```
    - or ask the user to click Actions → Release → Run workflow.

    Pushing a `v<version>` tag on main starts the same workflow, for both
    stores, with the newest TestFlight build.

15. **Follow the run** until it finishes (`actions_list` / `actions_get`, or
    `gh run watch`).
    - The **prepare** job refuses if `VERSION` ≠ `pubspec.yaml`, the run isn't
      on `main`, `v<version>` is already tagged, a note breaks the rules, or a
      test fails.
    - **iOS: "is PROCESSING, not ready to submit":** the build Xcode Cloud
      uploaded last is still being processed. Wait a few minutes and re-run
      iOS only, or pin a processed build with `ios_build`.
    - **A job "was not acquired by Runner" / cancelled with no steps:** GitHub
      had no runner free. Nothing reached the store. Re-run just that job in
      the same run ("Re-run failed jobs", or
      `gh api -X POST repos/<owner>/<repo>/actions/runs/<id>/rerun-failed-jobs`);
      the store that already succeeded is not run again. The App Store job
      runs on Linux when TestFlight has the build (job "App Store (find
      TestFlight build)" decides); only building an IPA needs a macOS runner.
    - **One store failed:** read the failed job's log (`get_job_logs`, or
      `gh run view --log-failed`), fix the cause, then re-run **only that
      store** (`platforms=android` or `ios`). Re-running a store that already
      accepted the build fails: Play rejects a build number it already has,
      and App Store Connect already has that version in review.
    - Missing secrets or expired credentials: tell the user which secret, and
      point to `RELEASING.md`. Don't work around it.

16. **Report:** the run link; Play: "rolling out to 100% after Google's
    review" (or the staged %); App Store: "build <version> (<n>) is Waiting
    for Review, goes live automatically when approved"; and the tag and
    GitHub Release; and whether screenshots were replaced (the prepare job's
    "Decide whether to upload screenshots" step says).

## Don'ts

- Don't bump a version that hasn't been released yet; release it as it is.
- Don't upload from this machine, and don't add store credentials to the repo.
- Don't change `PLAY_ROLLOUT`, phased release or the track unless the user asks.
- Don't skip or disable tests or the notes check to get a release through.
- Don't commit screenshots you haven't looked at, or ones `compare.py` restored.
- Don't reuse a build number, and don't release from a branch other than `main`
  unless the user asks to ship an older commit (see below).

## Shipping an older commit (main has moved on)

To ship a version main has already passed (e.g. what's live on one store
to the other), cut `release/<version>` from the commit that has that app
code, copy in the release tooling from main (`.github/workflows/release.yml`,
`fastlane/`, `Gemfile`, `Gemfile.lock`, `tool/release/`), add
`store/release_notes/<build>/`, push the branch (with the user's OK), and run
the workflow with that branch as the ref. The workflow accepts `main` and
`release/*`. The tag and GitHub Release point at the release branch commit.
