---
name: release
description: Release Harpie to Google Play and the App Store. Bumps the version, writes the store "What's New" in all 6 languages, runs the checks, opens the release PR, then starts the Release workflow that uploads to both stores. Use when the user asks to release, publish, ship to the stores, push a version to production, or retry a failed store upload.
---

# Release Harpie to the stores

The stores are updated by `.github/workflows/release.yml`, not from this
machine. This skill prepares the release and starts that workflow. The same
steps work in a cloud session and in local Claude Code.

What the workflow does with the version in `pubspec.yaml`:

- **Google Play:** uploads the AAB to the **production** track for **all
  users** (`release_status: completed`). Google still reviews the update
  before users get it. If the repo variable `PLAY_ROLLOUT` is set (e.g.
  `0.2`), it becomes a staged rollout instead.
- **App Store:** uploads the IPA, waits for processing, **submits it for
  review** and sets it to **release automatically** once Apple approves it.
  There is no phased release.
- When every selected store has accepted the build, it tags `v<version>` and
  creates a GitHub Release.

Credentials live in GitHub secrets (see `RELEASING.md`). Never ask the user to
paste keys, certificates or passwords into the chat.

## Phase 1: prepare the release PR

1. **Sync.** `git fetch origin main --tags`. Base the release on `origin/main`.
   Stop if the working tree has uncommitted changes you didn't make.

2. **Find what's unreleased.**
   - Last release: the newest `v*` tag (`git tag -l 'v*' --sort=-v:refname | head -1`).
   - **If there are no `v*` tags yet** (the first run of this flow), ask the
     user which version is live on each store. Until now, versions were bumped
     inside feature PRs; `git log --oneline -- VERSION` lists them.
   - Read every commit since then (`git log <last>..origin/main`), the PR
     descriptions, and any `CHANGELOG.md` entries newer than the live version.
   - If `pubspec.yaml` already holds a version that was never released (no
     tag, newer than live), release that version as it is: don't bump again.

3. **Pick the version.** Propose `MAJOR.MINOR.PATCH+BUILD`: any `feat` → minor,
   otherwise patch, build number +1. The build number must be higher than
   anything ever uploaded to either store. Confirm with AskUserQuestion,
   listing the changes the release includes.

4. **Bump.** Set the same string in `VERSION` and in `pubspec.yaml`'s
   `version:` line (Flutter format `1.5.1+35`, never four parts).

5. **CHANGELOG.** Add `## [x.y.z+b] - YYYY-MM-DD` at the top of
   `CHANGELOG.md` if it isn't there yet, in the existing style: Added /
   Changed / Fixed, plain user-facing sentences, iOS- or Android-only changes
   labelled as such.

6. **Store "What's New".** Write `store/release_notes/<build>/<locale>.txt`
   for **all six** locales: `en`, `de`, `fr`, `it`, `zh`, `zh_TW`. The workflow
   sends each note to every store listing in that language (en → en-US/en-GB,
   zh_TW → zh-TW/zh-Hant, zh → zh-CN/zh-Hans) and never adds a language to a
   listing. Rules (the checker enforces 1–3):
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

7. **Check.** Run, and fix anything that fails:
   ```bash
   dart tool/release/check_release_notes.dart
   ```
   ```bash
   flutter analyze
   ```
   ```bash
   flutter test
   ```
   Flutter may be at `../flutter/bin/flutter` if it isn't on PATH.

8. **Show the user** the English note and the CHANGELOG entry, and ask for
   approval before committing. Offer to show the other languages.

9. **Commit and open a PR.** One commit, `chore(release): v<version>`, holding
   `VERSION`, `pubspec.yaml`, `CHANGELOG.md` and `store/release_notes/<build>/`.
   Push to the branch your session must use (a cloud session names it in its
   instructions). Otherwise use `release/v<version>`. Open the PR against
   `main`. The Android workflow runs analyze and tests on it.

## Phase 2: publish (after the release PR is merged to main)

10. **Confirm first, every time.** This step is public and can't be undone.
    Ask with AskUserQuestion: "Publish v<version> (build <build>) to all
    Google Play users and submit it for App Store review, released
    automatically on approval?" Options: both stores / Android only / iOS
    only / not now. Earlier approval in the conversation does not count.

11. **Start the workflow** on `main` (or the `release/*` branch) with input `platforms` = `both`,
    `android` or `ios`. Use whichever you have:
    - GitHub MCP tool `actions_run_trigger` (method `run_workflow`, workflow
      `release.yml`, ref `main`, inputs `{"platforms": "both"}`);
    - or the GitHub CLI where it's allowed:
      ```bash
      gh workflow run release.yml --ref main -f platforms=both
      ```
    - or ask the user to click Actions → Release → Run workflow.

    Alternatively, pushing a `v<version>` tag on main starts the same workflow,
    for both stores.

12. **Follow the run** until it finishes (`actions_list` / `actions_get`, or
    `gh run watch`). The iOS job takes the longest: it waits for App Store
    Connect to process the build.
    - The **prepare** job refuses if `VERSION` ≠ `pubspec.yaml`, the run isn't
      on `main`, `v<version>` is already tagged, a note breaks the rules, or a
      test fails.
    - **One store failed:** read the failed job's log (`get_job_logs`, or
      `gh run view --log-failed`), fix the cause, then re-run **only that
      store** (`platforms=android` or `ios`). Re-running a store that already
      accepted the build fails: Play and App Store Connect reject a build
      number they already have.
    - Missing secrets or expired credentials: tell the user which secret, and
      point to `RELEASING.md`. Don't work around it.

13. **Report:** the run link; Play: "rolling out to 100% after Google's
    review" (or the staged %); App Store: "Waiting for Review, goes live
    automatically when approved"; and the tag and GitHub Release.

## Don'ts

- Don't upload from this machine, and don't add store credentials to the repo.
- Don't change `PLAY_ROLLOUT`, phased release or the track unless the user asks.
- Don't skip or disable tests or the notes check to get a release through.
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
