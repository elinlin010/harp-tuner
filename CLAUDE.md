# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Run on a device/simulator
flutter run

# Static analysis
flutter analyze

# Run tests
flutter test

# Run single test file
flutter test test/widget_test.dart
flutter test test/harp_presets_test.dart

# Build release APK / iOS archive
flutter build apk
flutter build ios
```

Flutter is bundled locally at `../flutter/` — use `../flutter/bin/flutter` if not on PATH.

## Architecture

**Tech stack:** Flutter + Riverpod (state) + Google Fonts (typography)

```
lib/
  main.dart                    # App entry, ProviderScope root
  theme/app_theme.dart         # AppColors, AppTextStyles, AppTheme.dark
  theme/device_finish.dart     # DeviceFinish per theme (case, screen, keys, lights) for the device layout
  models/
    harp_type.dart             # HarpType enum (leverHarp, pedalHarp) + HarpTypeExt
    harp_string_model.dart     # HarpStringModel (note, octave → frequency via MIDI math)
  data/harp_presets.dart       # String layouts — leverHarpWithCount(int) + pedalHarp
  providers/
    tuner_provider.dart        # TunerState + TunerNotifier (Riverpod StateNotifier)
    locale_provider.dart       # Locale switching
    layout_provider.dart       # TunerLayout (classic / device), InstallCohort (new on 2.0.0+ / upgrade from 1.x) + one-time device layout offer
  services/
    pitch_detection_service.dart  # Mic input + pitch detection (real implementation)
    tone_player_service.dart      # Reference tone playback (real implementation)
    crash_reporting_service.dart  # Firebase Crashlytics hooks + recordNonFatal
    screen_wake_service.dart      # Holds the screen awake while listening (wakelock_plus)
    audio_output_service.dart     # Media volume check (native channel com.harptuner/audio_output)
    install_history.dart          # Was this install updated from an earlier release? (prefs + platform probe; theme and cohort share it)
    analytics_service.dart        # Firebase Analytics wrapper (no-op without Firebase; opt-out switch)
    tuning_analytics.dart         # TunerState transitions → tuning_start/tuning_end/first_in_tune events
  screens/
    harp_select_screen.dart    # Harp type picker (entry screen)
    tuner_screen.dart          # Main tuner UI + settings bottom sheet
  widgets/
    tuner_gauge.dart           # Animated arc gauge with needle (CustomPainter)
    string_visualizer.dart     # Horizontal string list (tap-to-reference in reference mode)
    mode_toggle.dart           # AUTO / REFERENCE segmented pill
    pitch_light_indicator.dart # ♭ / ✓ / ♯ traffic-light bulbs
    mic_alert.dart             # showMicAlert: the one overlay for mic problems (NoticeDialog: icon, title, fix, button)
    usage_stats_notice.dart    # One-time first-launch "help us make Harpie better" dialog (I agree / Go to Settings)
    notice_dialog.dart         # NoticeDialog: the shared shell of the one-time notices and the mic alert
    instrument_question.dart   # One-time "Select your instrument" question for new installs (NoticeDialog + picture tiles)
    instrument_picture.dart    # InstrumentPicture: a drawn lever harp, pedal harp or violin + flute (any other instrument)
    pick_tile.dart             # PickFrame: the frame of a tile you pick (layout picker, instrument question)
    lever_layout_controls.dart # Lever harp string count + range rows (settings sheet and the instrument question)
    layout_offer.dart          # One-time "Meet the new layout" offer (NoticeDialog + LayoutPreview)
    device_tuner.dart          # DeviceTuner: the device layout (Harpie as a handheld tuner)
  l10n/                        # ARB files + generated app_localizations*.dart (14 locales)
  utils/music_utils.dart       # frequencyToNoteInfo(), cents math
  utils/screen_shape.dart      # isSideways / isShortAndSideways: the one test for landscape layouts
```

## Key Patterns

**State:** All state flows through `TunerState` / `TunerNotifier` in `tuner_provider.dart`. Key fields: `selectedHarp`, `leverStringCount` (19–40, default 34), `leverTopIndex` (lever top string as a `HarpPresets.leverPool` index; `null` = the count's default range), `a4Hz` (430–450, default 440), `preferFlats`, `showScientificOctave`, `tunerMode`, `referenceString`, `cents`, `isStale`. All user-facing settings are persisted via `SharedPreferences`. `selectedHarp` is stored in `tuner_harp_type`; "None" is stored as the string `'none'`, never by removing the key — a missing key means first launch and defaults to the lever harp.

**Note-display switches (one rule):** "Always show flats" (`preferFlats`) only applies with no instrument; "Show scientific octave" (`showScientificOctave`, default `false`, key `tuner_show_scientific_octave`; the 1.5.1 TestFlight key `tuner_chromatic_octave` is ignored) only applies with a harp. A switch that doesn't apply to the current instrument is locked and shows what the app actually does (flats ON with a harp, scientific octave ON with no instrument), and switching instrument never changes a saved choice — `setSelectedHarp` must not write either one. Each is saved only when the user toggles it. With a harp the gauge shows no octave number unless the switch is on (the string rail already names the string, e.g. "3A♭"); with no instrument it always shows the scientific octave. The gauge never shows the harp register (the old `tuner_show_octave` key is ignored).

**Frequency math:** `HarpStringModel.frequency` uses `440 * 2^((midi - 69) / 12)`. MIDI for C4 = 60. Pass `a4Hz` override via `frequencyAt(double a4Hz)`.

**Harp string layouts:**
- Lever harp: 19–40 strings, a window of the 40-string A♭1–E♭7 pool (E♭ major) — `HarpPresets.leverHarp(count, topIndex:)`. Default 34 strings (G2–E♭7). The user can move the lowest and highest string (see "Lever Harp String Layout").
- **Settings show strings in harp notation** (register + note, e.g. "4G", "1A♭"), like the string rail and reference mode — never scientific pitch ("G3"). Use `HarpStringModel.label`.
- Pedal harp: 47 strings, C♭1–G♭7, all pedals flat — `HarpPresets.pedalHarp`.
- Lap harp was removed. `HarpType` has only `leverHarp` and `pedalHarp`.

**Localisation:** 14 locales (en, de, fr, it, es, nl, pl, cs, sv, sr, ja, ko, zh, zh_TW; Serbian is Latin script, picked as `sr_Latn` so Flutter's own strings are Latin too — `app_sr_Latn.arb` only sets the locale and falls back to `app_sr.arb`). ARB template is `app_en.arb`. Regenerate with `flutter gen-l10n` (configured in `l10n.yaml`). Parametric keys use `{placeholder}` syntax with typed placeholders in the `@key` metadata block.

**Settings sheet patterns:**
- Row layout for label + control: use `Expanded` on the label (left-aligned) and wrap controls in a `Row(mainAxisSize: MainAxisSize.min)` (right-aligned).
- Accidentals in note names: use `NoteText` (`lib/widgets/note_text.dart`). It sets ♭/♮/♯ as a web-`<sup>`-style superscript: 58% of the text size (43% for the gauge's big note), drawn in the bundled `NoteAccidentals` font, side bearings trimmed, ink top just above the cap top. Do NOT apply to primary labels where ♭ is an icon (e.g. the "♭  Always show flats" toggle).
- Gauge octave number: `NoteText(subscript:)` stacks it under the last accidental, in the accidental's column (no accidental → that column). It's always the chromatic (scientific) octave: the trailing digits of a no-instrument note name, or, with a harp and `showScientificOctave` on, the string's `octave`. With a harp and the switch off, `TunerGauge.octave` is null and the gauge shows the bare note ("A♭"), while screen readers hear the rail name ("3A♭") so they still know which string it is.
- `NoteText` lays out each word containing an accidental as one non-wrapping piece (a wrap can't strand a ♭), and everything inside its WidgetSpans uses `TextScaler.noScaling` — Flutter already scales a WidgetSpan's child, so scaling again draws flats bigger than naturals at accessibility sizes.
- Touch targets: wrap icons in `GestureDetector(behavior: HitTestBehavior.opaque)` for reliable hit testing on small targets. Add `Semantics(button: true, label: ...)` for accessibility.

**Design system:** See `DESIGN.md` for the full design system. All colors/text styles come from `app_theme.dart` — do not use hard-coded colors. Use `TunerThemeData.sans()` and `TunerThemeData.label()` for all text; never hard-code `TextStyle` outside the theme. Theme is runtime-switchable via `tunerThemeProvider`.

**Themes:** 10 themes, picker order light `[maple, spruce, linen, milk, cobalt]`, dark `[mahogany, walnut, blueprint, void, charcoal]`; the dark-mode switch uses `TunerThemes.darkModePairs` (Cobalt ↔ Charcoal are the hardware-tuner pair: plastic case, amber screen in the device layout, flat palettes in the classic one). The four wood themes carry a `WoodFinish` (`theme.wood`, `theme.isWood`) — every wood-only treatment (grain via `WoodSurface`/`WoodGrainPainter` in `widgets/wood_surface.dart`, gold frame, neck rail + tuning pins, gold-leaf buttons) is gated on it, so the flat themes keep their flat surfaces. All themes follow the design prototype's shared detailing: a framed gauge card (2px outer border, 1px line inset 7px, drop shadow; `TunerThemeData.gaugeBorder`/`gaugeInnerLine`/`gaugeShadow`), bordered settings cards and pills (`cardBorder`, `cardShadow`, `chipBorder`), a harp neck rail with tuning pins (`TunerThemeData.neck` / `HarpNeck`), the note in Outfit Light 112/48, and the active-string glow. Wood themes take these values from `WoodFinish` (gold, grain); flat themes derive them from their palette (`surfaceRim`, silver pins).

**Active string (string visualizer):** the glow is fixed-size and only animates opacity (fast in, slow out). The light woods (Maple/Spruce) light the active string up in `WoodFinish.activeC/F/Natural` (coral / sky blue / white) because their own string colours are dark and dimmed when selected; a white natural string gets a dense orange halo (`activeNaturalGlow`) for contrast. Dark woods and flat themes keep the string colour, like the Walnut/Mahogany look this mirrors. Never animate its size from zero; that reads as a box popping in. In reference mode the row does not recentre on the tapped string, because it is already under the user's finger; it only nudges a partly off-screen string into view. Auto mode centres the detected string.

**First-launch theme (existing users unaffected):** `resolveStartupTheme()` in `theme_provider.dart`, awaited in `main()` and injected via `startupThemeProvider`. A saved `theme_id` always wins. Without one: any pre-wood pref key (`app_locale`, `tuner_*`) or a platform-reported update (`package_info_plus` install vs update time) ⇒ existing install ⇒ Linen; a fresh install ⇒ Maple; unknown ⇒ Linen. The result is written to `theme_id` immediately so it never flips on a later update.

## gstack Skills

Use the `/browse` skill from gstack for all web browsing. Never use `mcp__claude-in-chrome__*` tools.

Available skills:
- `/office-hours` — Brainstorm and reframe a product idea before writing code
- `/plan-ceo-review` — Strategic review of a feature plan
- `/plan-eng-review` — Architecture review of a technical plan
- `/plan-design-review` — Design review of a plan
- `/design-consultation` — Create or audit a design system
- `/review` — Pre-landing code review (bugs, security, structure)
- `/gstack-ship` — Full ship workflow: tests → review → bump version → PR
- `/land-and-deploy` — Land PR and deploy to production (web deploys only; for the app stores use the project skill `/release`)
- `/canary` — Canary deploy workflow
- `/benchmark` — Performance benchmarking
- `/browse` — Headless browser for QA and dogfooding
- `/qa` — Full QA pass on the app
- `/qa-only` — QA without code changes
- `/design-review` — Visual design audit
- `/setup-browser-cookies` — Set up browser session cookies
- `/setup-deploy` — Set up deploy pipeline
- `/retro` — Weekly retrospective and dev stats
- `/investigate` — Debug errors and investigate issues
- `/document-release` — Post-ship documentation updates
- `/codex` — Adversarial second-opinion code review
- `/careful` — Safety mode for production/live systems
- `/freeze` — Scope edits to one module/directory
- `/guard` — Maximum safety mode (destructive warnings + edit restrictions)
- `/unfreeze` — Remove edit restrictions
- `/gstack-upgrade` — Upgrade gstack to latest version

If gstack skills aren't working, run `cd ~/.claude/skills/gstack && ./setup` to rebuild.

## Design System

Always read `DESIGN.md` before making any visual or UI decisions.
All font choices, colors, spacing, and aesthetic direction are defined there.
Do not deviate without explicit user approval.
In QA mode, flag any code that doesn't match `DESIGN.md`.

## Development Principles

**i18n is non-negotiable.** Every user-visible string must live in the ARB files — never hardcode text in widgets. When adding any feature that shows text: write the ARB key first in all 14 locales (en, de, fr, it, es, nl, pl, cs, sv, sr, ja, ko, zh, zh_TW), then use `l10n.yourKey` in the widget. Parametric keys (e.g. `{count} strings`) need typed placeholder metadata in the `@key` block.

**Test across locales before shipping.** German and Italian translations tend to be longer than English. A layout that fits "A4 Reference" may not fit "Riferimento A4". Design settings rows to handle long labels gracefully: `Expanded` on the label with `overflow: TextOverflow.ellipsis, maxLines: 1`, and group controls on the right with `mainAxisSize: MainAxisSize.min`.

**Prefer horizontal layouts in settings rows.** Users scan settings lists vertically. A stacked Column (label above, control below) doubles the visual height of a row and makes the sheet feel taller than it is. Keep label and control on one line whenever possible.

**Icon-only buttons for locale-variable actions.** If a button's label changes length across languages (e.g. "Reset to 440 Hz" vs "Réinitialiser à 440 Hz"), use an icon-only button with `Semantics(label: l10n.theLabel)` for screen readers. It's the only guaranteed overflow-safe solution.

**Visual gaps in CustomPaint come from the SizedBox, not the paint.** A triangle drawn centered in a 48×48 SizedBox has ~17px of dead space on each side. Reduce the SizedBox width (e.g. 36px) to tighten spacing — the touch target height can stay tall independently.

**Before creating a component, look for similar ones and align them.** Search the repo (`lib/widgets/`, private `_Widgets` in `lib/screens/`, and the snackbars/dialogs) for anything that does a similar job — same role, look or interaction. Then either reuse it, extend it, or merge both into one shared component so they look and behave the same, and say which ones you aligned. Two parallel versions of one idea drift apart (e.g. the permission banner and the mic-error banner had different styles, dismissal and wording until they became one mic alert).

**Touch targets: 44pt minimum, always opaque.** Wrap small tap surfaces in `GestureDetector(behavior: HitTestBehavior.opaque)` so taps on transparent areas still register. Add `Semantics(button: true, label: ...)` on icon-only buttons.

**Accidentals (♭ ♮ ♯) — always `NoteText`, superscript top-right.** Every note name the app shows uses it: the gauge's big note, string labels ("3A♭"), and settings subtitles ("5G–1E♭ · E♭ maj", "e.g. B♭ instead of A♯"). Exception: a ♭ used as an icon in a primary label keeps full size.
- Outfit has no ♭/♯. Without a bundled font each platform substitutes a different fallback with different shapes and metrics. `assets/fonts/NoteAccidentals-*.ttf` is a ~2 KB-per-weight Noto Sans TC subset (♭♮♯ only, SIL OFL), declared in `pubspec.yaml`.
- Position by **ink**, not the em box. These glyphs are full-width with the ink in the middle ~45%, and ♯'s ink sits lower in its box than ♭'s. `NoteText` holds the measured ink bounds; if you swap the font, re-measure them (fontTools `BoundsPen`).
- flutter_test doesn't load pubspec fonts; the store-screenshot harness registers `NoteAccidentals` itself.
- **Outfit is bundled, never downloaded.** `assets/google_fonts/Outfit-{Light,Regular,Medium,SemiBold,Bold}.ttf` (the exact files google_fonts would fetch, listed in pubspec `assets:`) and `main()` sets `GoogleFonts.config.allowRuntimeFetching = false` (offline, the download threw an uncaught error that Crashlytics logged as a fatal crash). Using a new weight (e.g. w800) or italic means bundling its file first; `test/bundled_fonts_test.dart` checks every `FontWeight` in `lib/`. Tests preload Outfit in `test/flutter_test_config.dart`; the screenshot harness serves the same bundled files.

## Implemented Features

All core features are shipped:

- **Mic pitch detection**: `mic_stream` + `pitch_detector_dart` in `PitchDetectionService` (stability-gated, octave-corrected, hysteresis)
- **Reference tone playback**: modal plucked-harp synthesis in `TonePlayerService._generateTone` (exactly harmonic partials so the reference is in tune, tested to 0.5 cent; pluck-position spectrum, per-frequency two-stage decay, soundbox/soundboard body, finger noise, a short quiet reverb; every tone peaks at −1 dBFS and fades out at 2 s). While listening the tone is faded out at 1.1 s (iOS) / 1.4 s (Android, mic restart) with `fadeOutAndStop`; with the mic off it rings out; tones are precomputed and cached when entering reference mode (device layout: on the first string tap), for the current lever range and A4. iOS/macOS play each tone from a `.wav` file the service writes to `tmp/harpie_tones/` (`TonePlayerService.playFromFile`): audioplayers turns a `BytesSource` into an extensionless temp file there, which AVPlayer can't open, so every tap was silent. Android plays the bytes. A failed playback goes to Crashlytics as a non-fatal (`reference tone playback failed`)
- **Microphone permission**: `permission_handler` via a custom iOS method channel (`com.harptuner/mic_permission`) and Android manifest
- **Reference mode**: tap a string to hear it and tune to it; gauge shows cents relative to that string
- **Settings**: preferFlats, showScientificOctave (Show scientific octave), A4 calibration (430–450 Hz), lever string count (19–40) and lowest/highest string, theme, language, showTuningReminder
- **Wood themes** (Maple, Spruce, Mahogany, Walnut): Maple is the default for new installs only. See "Themes" above.
- **Store screenshots**: `tool/store_screenshots/generate.sh [locales…]` renders the real `TunerScreen`, as a new install sees it (Tuner layout, `startupCohortProvider` = new), at App Store (6.9", 6.5", iPad 13") and Play (1080×1920) sizes into `store/screenshots/`. Needs `pip install pillow`; fonts are downloaded on first run.
- **App Store header / search results art** (iOS 27 product page): the same harness renders marketing art into `store/creative_assets/` (`header_<theme>_<locale>.png` 3840×1646, `search_results_<theme>_<locale>.png` 3840×2560; Maple and Walnut; one set per language in `store/creative_assets/copy.json`: all 14 app languages (en, de, fr, it, es, nl, pl, cs, sv, sr, ja, ko, zh, zh_TW; sr has no App Store slot); no Russian; CJK fallback font per locale: Noto Sans SC/TC/JP/KR): headline + subline from `copy.json` beside the real Tuner layout (`DeviceTuner`), over full-height harp strings (`_Banner`, `_HarpField`). The text and the tuner's face (screen, lights, string rail: board y 0–532) sit inside Apple's art safe area; its keys hang below it, still inside the art (header 1646×661 at 1097,493; search 2168×1030 at 836,765), asserted by the render; the face's height = the safe area's height. `DEVICES=creative` renders only these. The iOS release attaches the Maple art to the version it submits through the App Store Connect API asset library (`fastlane/store_art.rb`: upload once per content hash, replace each localization's header and search placements; never fails the release; `STORE_ART=never` skips it; dry run: `fastlane ios store_art`), so art changes ship with the next version.
- **Volume-off alert**: tapping a string in reference mode still plays it, and if the device's media volume is 0 a floating snackbar (`volumeOffSnack`, `volume_off` icon, 4 s, tap to dismiss) says to turn it up. `TunerScreen._warnIfVolumeOff` → `TunerNotifier.isOutputMuted` → `AudioOutputService`, a method channel `com.harptuner/audio_output` (`getVolume`, 0…1) registered in `AppDelegate.swift` (`AVAudioSession.outputVolume`) and `MainActivity.kt` (`STREAM_MUSIC`, which `audioplayers` plays on). An unknown volume (error, no handler) counts as audible, so the check never nags. Repeat taps while it is up don't re-show it. It replaces the tuning reminder for its 4 s and then puts it back if still listening with the reminder on; stopping the mic hides only the reminder (`TunerScreen._reminder`), not other snackbars. iOS activates the audio session before reading `outputVolume`, which can be stale while it is inactive. All snackbars on the screen share `_floatingSnackBar` for their colours and shape.
- **Device layout** (`DeviceTuner`, `layoutProvider`): the whole tuner drawn as one handheld case — arched screen with only the note (no detected-Hz readout) and a ±50-cent needle scale (instrument and A4 are never on the screen: drawn there they read as flat print, not buttons); ♭/✓/♯ lights (in tune = ±15 ¢, as the gauge); the string rail in a recess (a grille with no instrument); a full-width labelled Start / Stop key (a breathing in-tune-light halo while idle, none under reduced motion); below it a row of raised keys: instrument and A4, each printing a caption over its current value with the classic cards' words (`instrumentDisplayValue`: "HARP / Lever · 34"; "A4 / 440 Hz", never "A4 440", which looks like a note; tap → settings at that section), then settings; raised keys are shallow (`_keyDepth` 4, short soft shadow: 9 looked too deep); every key ends at board y 668, above where the floating snackbars (the tuning reminder) rise even on a 16:9 phone (tested at 360×640 up to iPad), with the speaker grille below them; brand. No modes: it always tunes to the nearest string, and tapping a string plays its tone (`prepareTapToHear` leaves reference mode whenever the device layout finds itself in it; each tap calls `precomputeReferenceTones` once its tone has started (so the tapped tone never queues behind the others), and the first one warms every string's tone for the current harp, lever range and A4; the rail lights the tapped string until detection resumes (2 s at most), held in `TunerScreen._tappedString` because `isPlayingTone` clears as soon as playback starts, and only nudges it into view, while a detected string is centred (`StringVisualizer.centreActive`); the volume-off alert applies; tappable strings announce `stringTapHint` to screen readers). Entering reference mode always starts with no string pinned. Laid out on a fixed 390×800 board (800×400 held sideways, see below) and scaled as one piece (`FittedBox`, no system text scaling inside). Works with every theme via `theme.device` (`DeviceFinish`; wood themes get a grained case). Switch: the **Layout** picker, the first section of the settings sheet (`_LayoutPickerRow`): two pictures side by side, "Classic" and "Tuner" (`LayoutPreview`, live stills of each screen in the current theme), so the settings key of either layout opens straight onto the way back; saved as `ui_device_layout` only when changed; default classic for installs updated from 1.x, device for new installs (see "Install cohort"). Don't bring back an on/off switch or a name like "Device layout"/"handheld": users who preferred the original couldn't tell how to get it back.
- **Install cohort (2.0.0)**: `resolveInstallCohort()` in `layout_provider.dart`, awaited in `main()` **before** `resolveStartupTheme()` (which writes `theme_id` on every first launch) and injected via `startupCohortProvider`; saved once as `install_cohort` = `new` | `upgrade`. Any pref a 1.x release wrote (`theme_id`, the legacy `tuner_*`/`app_locale` keys) or the platform reporting an update ⇒ `upgrade`; a fresh install ⇒ `new`; unknown ⇒ `upgrade`. **New installs** open on the device (Tuner) layout, never get the offer, and Settings has no Layout section (`LayoutState.canPickLayout`). **Upgrades** keep 1.x behaviour: their saved layout (default classic), the offer, the switch-back note and the picker. Logged as user property `install_cohort` at app open and every tuning start. Without a saved cohort (tests) the notifier behaves as an upgrade.
- **Held sideways (landscape)**: no orientation is locked, so the app turns with the phone, and turning it never interrupts tuning (tested: `test/sideways_test.dart`; the gauge, the rail and the reminder keep their state). Ask `utils/screen_shape.dart`, not `MediaQuery.orientation`: `isSideways` = wider than tall (tablets too), `isShortAndSideways` = also under 600 high (phones). **Tuner layout**: `DeviceTuner(sideways:)` draws the same parts on a second fixed board, `_Board.sideways` (800×400; `_Board.upright` is the 390×800 one; every position lives in `_Board`): screen in the middle with the lights under it, so note, needle, lights and lit string share one line as upright; instrument, A4 and settings on the left; Start / Stop alone on the right; string rail along the bottom, so a floating snackbar covers strings and never a key (tested at 640×360 in every language). It scales up on an iPad; the upright board doesn't. The user chose this from drawn options; don't put the lights or Start / Stop in a top corner (tried first: both looked misplaced). The settings key prints its word there, not the gear alone (the user asked for it). **Classic layout**, phones only (an iPad keeps the upright arrangement): arranged like the Tuner layout, because the user found another arrangement odd: gauge in the middle (`TunerGauge.compact`: note over the needle's lower half, never over the scale), instrument, A4 and Settings as three equal cards on the left (`SettingsDisplay(onSettings:)`, words shrink to fit), on the right the mode toggle (`ModeToggle(fill:)`: as wide as the column, both modes named) over Start / Stop, the strings full width below. The user chose that place for the toggle; under the gauge it looked odd. The feedback button is only on the upright screen; sideways, feedback is in Settings. The side margins are equal even with a notch on one side, so the needle stays above the lit string (`StringVisualizer` centres it again when its width changes). `NoticeDialog` gets tighter margins on a short screen, puts its `preview` beside the text, and the instrument question opens the lever harp's strings beside the tiles. A new notice or snackbar must fit 640×360 too.
- **Device layout offer**: once per install updated from 1.x (`device_layout_offer_seen`, set as soon as it shows): "Meet the new layout" with a live preview and two short promotional lines → **Try it** switches and shows a floating note "Switched to the new layout. You can switch back anytime in Settings." with **Switch back**; **Maybe later** (or back) shows a floating note "Changed your mind? Pick the new layout anytime in Settings." with a **Settings** button that opens the sheet on the layout picker. Both notes: `TunerScreen._showNote`, 8 s. `TunerScreen._showNextNotice` shows one notice at a time: usage stats first, then the offer (after "Go to Settings" the offer waits for the next launch). Both dialogs use `NoticeDialog`. Off under `flutter test` (`test/flutter_test_config.dart` sets `LayoutNotifier.offerEnabled = false`); the offer's tests turn it on.
- **Instrument question (2.0.2)**: a new install is asked once which instrument it tunes ("Select your instrument": Lever Harp / Pedal Harp / Another instrument = None; `widgets/instrument_question.dart`: one dialog with three equal picture tiles in one row (`InstrumentPicture` in `PickFrame`: the two harps, and a violin with a flute for Another instrument, which must not look like a button; on dark themes they are light maple with a dark outline, because dark wood with a pale outline looked like a photo negative), each with a mark that is always in its top-right corner (empty circle, tick once picked); names shrink together until the longest word fits a tile unbroken; and one button, **Save settings**, greyed out until something is picked. Nothing is picked beforehand, or people would save an instrument they never chose. Not a row of plain buttons, and no explaining line under the title: the user found both odd), because without an answer everyone starts on the lever harp. Due flag `instrument_question_due` (`kInstrumentQuestionDueKey`), written by `resolveInstallCohort()` only when it first decides the install is `new`, so upgrades and installs from 2.0.0/2.0.1 are never asked; removed once answered, dismissed (Android back: stays on lever) or the instrument is set in Settings (`TunerState.instrumentQuestionDue`, `closeInstrumentQuestion`). It comes after the usage stats notice (after "Go to Settings": once the sheet closes). Then an 8 s floating note says where to change it (the HARP key or Settings, with a **Settings** button opening at the instrument), while the instrument key's face is outlined and takes over the Start key's halo (`DeviceTuner.highlightInstrument`; theme accent on wood and dark themes, the keys' lettering colour on light flat ones: a green frame around a pale key looked wrong); the note must stay clear of that key at 360×640 in every language (tested), so keep `instrumentChangeSnack` short. **Lever harp**: picking it opens its string count and lowest / highest string under the pictures, with the settings sheet's own controls (`widgets/lever_layout_controls.dart`, `stacked` because the dialog is narrow), starting at the current strings (default 34). Saving stores what is shown; there is no separate "use default" button, which threw away what the user had just set. Nothing is saved before Save settings, so quitting halfway asks again next launch. Events: `instrument_question_shown`, `instrument_question_answered` {choice: lever|pedal|other|dismissed}, `lever_setup_answered` {choice: changed|default}.
- **Look analytics**: `theme_in_use` {theme} (`ThemeNotifier.reportInUse`: app opened or back in the foreground, at most once a day, so every user's theme is known without tuning or switching), `theme_changed` {theme, from, source: picker|dark_mode} (ThemeNotifier.setTheme), `layout_changed` {layout, source: offer|settings|switch_back}, `layout_offer_shown` {theme}, `layout_offer_answered` {choice: try|not_now|dismissed}, `layout_later_shown` (the Maybe later note), `layout_later_settings` (its Settings button); user properties `theme`, `layout` and `install_cohort` (updated on change, at every tuning start and at app open or return to the foreground: `TunerScreen._reportLook`; `layout` and `install_cohort` at app open only after 2.0.3). The daily Metrics run writes the last 28 days' themes to `data/app_themes.json` (users per theme and themes picked, each also by app version, device language, country and layout; users who tuned per theme, themes left; Android devices that are probably automated are marked `automated`), shown in the dashboard's "App themes" section. The weekly Metrics report writes the layout numbers to `data/layouts.json` (tuning users per layout, and per layout × install cohort, switches per layout × source, offer answers); needs the GA4 custom dimensions listed in `plan/METRICS-SETUP.md`.
- **Idle text** (`gaugeTapToBeginMsg`, both layouts) names the Start key by its label (「開始調音」), in every language. Text never describes an icon ("press the mic key"): people may not recognise it.
- **Tuning reminder**: on mic start, a floating snackbar prompts pedal harp users to set pedals to flat and lever harp users to disengage levers. Dismissed via "Got it" or mic stop. Toggle in settings (`showTuningReminder`, persisted via SharedPreferences key `tuner_show_tuning_reminder`).
- **Mic alerts**: one overlay, `showMicAlert` (`lib/widgets/mic_alert.dart`, a `NoticeDialog` with an `icon`), for every mic problem, over the dimmed tuner in both layouts: an icon naming the problem, a title (what happened), a message (how to fix it, naming the button), one main button and **Cancel**; tapping outside doesn't close it. Don't bring back a card inside the page: it shrank the Tuner layout, repeated the Start key and contradicted the idle text. Permission first: permission off (`mic_off`, **Open Settings**), mic busy (`phone_in_talk`, **Try Again**), mic failed (`warning_amber`, **Try Again**, which calls `startListening()`). `TunerScreen._showMicAlert` opens it when the state gets a mic problem and calls `clearMicProblem()` when it closes, so the next failed start shows it again. Mic stream errors are classified by `PitchDetectionService.classifyMicError` into `MicErrorKind.busy` (iOS audio-session start failure `-3 "Error encountered starting audio capture…"`, Android AudioRecord init failure `-1 "PlatformError"` — a call or another app holds the mic) or `.failed`; `TunerState.micError` holds the kind. The raw platform error is never shown: it goes to Crashlytics as a non-fatal (`CrashReportingService.recordNonFatal`).
- **Crash reporting**: Firebase Crashlytics (`firebase_crashlytics`). `CrashReportingService.install()` in `main()` (after Firebase init) routes `FlutterError.onError` and `PlatformDispatcher.onError` to Crashlytics; native crashes are caught by the SDK. Collection is off in debug builds; a no-op without Firebase. iOS: the Runner build phase "Upload Crashlytics dSYMs" uploads the Runner dSYM and every pod framework dSYM on device non-Debug builds (Xcode Cloud archives); a failed upload never fails the build. Android: Crashlytics Gradle plugin in `settings.gradle.kts` / `app/build.gradle.kts` (the SDK needs its build ID at startup, so don't remove the plugin while the package is in `pubspec.yaml`).
- **Usage analytics + weekly growth dashboard**: Firebase Analytics (no advertising ID, no ad storage; native config in `ios/Podfile`, `ios/Runner/Info.plist`, `AndroidManifest.xml`). Events come from `TuningAnalytics.observe` in `TunerScreen`'s `ref.listen`; the app going to the background ends the tuning session (`suspend`, so closing the app mid-tuning still sends `tuning_end` with its mode) and coming back still listening starts a new one (`resume`); each session also sends one `tuning_mode` {mode, harp, outcome, duration_s} per mode it used (auto / reference, never `mixed`; outcome and time within that mode) and a `mode_switch` {to} per mode change, and `tuning_end` carries `mode_switches` — count `tuning_mode` (`data/tuning_modes.json`) for usage per mode; event parameters are enums and small integers only, never free text. Google's test devices (Play pre-launch report, Firebase Test Lab: system setting `firebase.test.lab`) never collect: `MainActivity.kt` turns Analytics off before the first frame and `AnalyticsService.excludeTestDevice` (channel `com.harptuner/test_lab`) keeps it off whatever the setting says; without this every Play internal upload shows up as users of the unreleased version. Settings switch "Share anonymous usage stats" (`shareUsageStats`, key `tuner_share_usage_stats`, default on, saved only when toggled). A one-time dialog (`widgets/usage_stats_notice.dart`) asks every install once to keep stats on (`TunerState.usageStatsNoticeDue`: Analytics attached, stats on, key `tuner_usage_stats_notice_seen` unset; marked seen as soon as it shows); **Go to Settings** opens the sheet at `SettingsSection.usageStats`. Turning stats off calls `AnalyticsService.recordOptOut(source)`, a Firestore write to `usage_stats_off` (not an Analytics event, which the SDK may drop once collection stops); its rule is in `firestore.rules` and must be deployed. `.github/workflows/metrics.yml` + `tool/metrics/fetch.mjs` collect store, Play, Firebase (Analytics and Crashlytics: crash-free users, crashes per version, top issues; Crashlytics API v1alpha, service account needs Firebase Crashlytics Viewer) and feedback numbers into the PRIVATE repo `harpie-metrics` (this repo and its Actions logs are public: the script must never print a number, review or feedback text). The `--daily` run also writes the phone/tablet split (`devices_daily.json`: App Store numbers by Device, Firebase by `deviceCategory` without versions still in testing, Crashlytics per form factor; `device_models.json`; `retention_devices.json`), shown in the dashboard's "Phones and tablets" section. A daily Claude scheduled task (00:00 Taiwan time) starts the Metrics workflow itself, waits for it, and turns the data into the dashboard; the workflow's own cron is only a reviews + per-day fallback and never writes the weekly report. Setup: `plan/METRICS-SETUP.md`. Adding an event parameter the dashboard reads means registering it as a GA4 custom dimension.
- **Listen on open** (`TunerNotifier.listenOnOpen`, from `TunerScreen._listenIfJustOpened`): opening Harpie, or coming back after 10 min away, starts listening without a tap. Only for people who have had a string in tune once (`tuner_has_tuned`; installs from before it: `analytics_once_first_in_tune`), with the mic already allowed (never asks), no other app playing audio (`AudioOutputService.isOtherAudioPlaying`: our iOS audio session would stop it; unknown counts as playing), and no notice, dialog or settings sheet in the way. Switch: Settings › "Listen on open" (`listenOnOpen`, key `tuner_listen_on_open`, default on, saved only when toggled). The first time, once the mic delivers, a floating note says so with a **Settings** button at the switch (`tuner_listen_on_open_note_seen`); the tuning reminder waits until it is gone. A start nobody asked for that fails (`_quietStart`: this one, and taking the mic back after the background) goes to idle without the mic alert; pressing Start shows it. `TunerState.autoStarted` marks such a session: it stops after 2 min without a pitch (`autoStopAfter`), never brings up the trouble nudge, and counts in analytics only from the first pitch (`tuning_start` {start: auto|tap}); `listen_on_open_changed` {to: on|off} logs the switch.
- **Mic only while on screen**: `pauseForBackground` (app `paused`) lets go of the mic and the wakelock but keeps `isListening`; `resumeFromBackground` takes them back, or goes to idle if another app is playing or the mic is taken.
- **Screen stays awake while listening**: `wakelock_plus` via `ScreenWakeService`, acquired in `startListening()` and released in `stopListening()`. Keyed to `isListening` intent, not the mic subscription, so the Android reference-tone path (which pauses the mic) keeps the hold. Platform failures are logged and swallowed. `TunerScreen` re-asserts the hold on `AppLifecycleState.resumed` (`reassertScreenWake`): Android's `FLAG_KEEP_SCREEN_ON` is a window flag that survives backgrounding on its own, but iOS's `isIdleTimerDisabled` is a process-global property the plugin sets once and never re-applies, so an interruption could otherwise leave a live session unpinned. The `ref.onDispose` release is belt-and-braces only — `tunerProvider` is not `autoDispose` and `TunerScreen` is the root route, so in practice it fires at process exit.

## Versioning

VERSION file uses Flutter format `MAJOR.MINOR.PATCH+BUILD` (e.g. `1.0.6+6`), matching `pubspec.yaml`. The release workflow refuses to run if they differ. The gstack `/gstack-ship` skill may write a 4-digit format — always verify and correct after a ship run. Both `VERSION` and `pubspec.yaml` must be kept in sync.

## Lever Harp String Layout

A lever layout is a contiguous window of `HarpPresets.leverPool` (40 strings, A♭1–E♭7), given by a string count (19–40) and a top string (`TunerState.leverTopIndex`, a pool index).

- **Default range** (`leverTopIndex == null`) is treble-anchored at E♭7, so the bass note varies: 40 strings = A♭1, 34 (default) = G2, 19 = A♭4. **Exception: 23 strings default to G3–A♭6 ("4G"–"1A♭")** — `HarpPresets.leverDefaultTopIndex`. Installs from before this setting that saved 23 strings keep their old 4D–1E♭ layout: on the first launch with the range setting, `_loadPrefs` stores E♭7 as their picked top string, then sets `tuner_lever_range_migrated` so the migration runs only once.
- **Custom range:** the settings sheet's one-line "Range" row (◀ lowest ▶ – ◀ highest ▶) calls `setLeverRange(bottom, top)`; the count follows the span and stays within 19–40. The string-count row (label · slider · value on one line) keeps a custom top string and only moves it up when the pool runs out at the bass end. Once the user picks a range its top string is always stored, even when it equals a count's default — normalising it back to `null` would make the slider jump when it passes 23 (the one count whose default top differs).
- Persisted as `tuner_lever_string_count` + `tuner_lever_top_index` (absent until the user picks a range). Every `HarpPresets.stringsFor` call must pass both `leverStringCount` and `leverTopIndex`.

## ARB Placeholder Changes

When adding a new `{placeholder}` to an existing ARB key: update all 14 locale files (app_en.arb, app_de.arb, app_fr.arb, app_it.arb, app_es.arb, app_nl.arb, app_pl.arb, app_cs.arb, app_sv.arb, app_sr.arb, app_ja.arb, app_ko.arb, app_zh.arb, app_zh_TW.arb) before running `flutter gen-l10n`. Missing even one locale causes inconsistent generated Dart method signatures.

## ref.listen Side Effects

When a `ref.listen<TunerState>` callback drives side effects (e.g. showing a snackbar), enumerate all state transitions that should trigger the effect — not just initial activation. Re-enabling a toggle while the relevant feature is already active is a valid state transition that won't fire unless handled explicitly (e.g. a `reminderTurnedOn` case alongside the `listeningStarted` case).

## Platform-Split Pitch Detection (IMPORTANT)

iOS and Android run **separate, independently-tuned pitch correctors**, frozen to their respective store versions. They diverged because Android's slow-device tuning (harmonic correction, hysteresis) degraded iOS detection. Do **not** re-merge them or "fix" one platform's behavior in the other's path.

- The split lives in `TunerNotifier._onPitchResult`, which dispatches on `_detectionAlgo` (`DetectionAlgo.ios` / `.android`) to `_onPitchResultIos` (App Store **v1.1.10**) or `_onPitchResultAndroid` (Play Store **v1.1.11**). Each has its own `_octaveCorrect*` and `_challengeNeeded*`.
  - **iOS corrector:** octave-only correction (`[2.0, 0.5]`), whole-ring stability gate, instant first-acquisition, first-null state reset. A genuine note change (non-octave, >150¢ from the history median, confirmed by TWO consecutive agreeing far frames) flushes the history + challenge counter and re-acquires through the challenge gate, so switching strings does NOT require a silence gap — the previous string may still be ringing. A lone far frame is still dropped (glitch immunity). Octave-off frames are folded back into the held octave unless a run of 5 consecutive agreeing ones arrives; then the history re-anchors on the new octave (G4 → G5 with no silence gap, or a note acquired on its attack overtone). Upward runs are ignored below 130 Hz, where YIN can sit on the 2nd harmonic for a whole note. (Baseline v1.1.10 dropped ALL such frames and deadlocked on the old note until both strings were damped.) Far frames on an overtone of the held note (`_overtoneIos`: ×3–×6, plus ×1.5/×2.5 for a history held on the 2nd harmonic, within 35¢, upward only) never form the two-frame pair; they are dropped unless 5 consecutive agreeing ones arrive, so bass D no longer flips to A (3rd harmonic) or E♭ to G (5th). In reference mode a reading nearer the pinned string than the held note bypasses this and keeps the fast pair path.
  - **Android corrector:** full harmonic correction (octave/twelfth/two-octave + bass inter-harmonic `< 250 Hz`), sliding stability window, null-frame tolerance, challenge-gated acquisition.
- Only the **corrector** is split. The mic/YIN service (`PitchDetectionService`) is shared.
- `_detectionAlgo` defaults from `Platform.isIOS`. Under `flutter test` the host is **neither** iOS nor Android, so it falls back to the Android corrector; tests pin a platform with `setDetectionAlgoForTest(DetectionAlgo.ios|android)`. Always test platform-specific detection behavior with an explicit `setDetectionAlgoForTest`.

## Android Audio Notes

On Android, `AudioRecord` (mic) and `MediaPlayer` (tone) conflict for audio routing: if both are active simultaneously, output is silently routed to the earpiece. The fix in `TunerNotifier.playReferenceString` pauses the mic subscription while the tone plays and restarts it automatically after 2.3 s via `_micRestartTimer`.

## Android Resource Rules

`android:drawable` on `<item>` in a `<layer-list>` does NOT accept raw hex colors — AAPT will reject it at build time. Always use a `@color/` reference. Define the color in `android/app/src/main/res/values/colors.xml` first. The splash screen (`launch_background`) and adaptive icon background (`ic_launcher_background`) are separate color entries even if they share the same value.

## Android Package Rename

Changing `namespace` / `applicationId` in `build.gradle.kts` requires three matching updates: (1) the Kotlin source directory path (`kotlin/com/career010/harpie/`), (2) the `package` declaration in `MainActivity.kt`, and (3) all `PRODUCT_BUNDLE_IDENTIFIER` entries in `ios/Runner.xcodeproj/project.pbxproj`. Missing any one causes a runtime `ClassNotFoundException` or a mismatched iOS bundle ID. Package ID changes also wipe SharedPreferences on existing installs (different sandbox) — always default-initialize critical state so the app is usable on first launch.

## Android Adaptive Icon

The adaptive icon requires per-density foreground PNGs in each `drawable-<density>/` folder (not a single file). `mipmap-anydpi-v26/ic_launcher.xml` references `@drawable/ic_launcher_foreground` (resolves by density) and `@color/ic_launcher_background`. If the foreground PNG already has safe-zone padding baked in, do NOT add an `<inset>` in the XML — double-padding shrinks the icon visually. Use designer-provided pre-sized files rather than programmatic background removal, which produces washed-out results.

## Build Tooling (Android Kotlin, iOS CocoaPods, vendored mic_stream)

- **Android built-in Kotlin stays on.** `android/gradle.properties` sets `android.builtInKotlin=true` (AGP 9 compiles Kotlin itself). `device_info_plus` 13+ and `package_info_plus` 10+ only apply KGP on AGP < 9, so flipping it back to `false` breaks their Kotlin compilation. Do not re-add `kotlin-android` to the app module.
- **Firebase plugins stay on firebase_core 5+ (`firebase_analytics` 13+).** `firebase_analytics` 11.x and 12.x apply the `kotlin-android` plugin, which AGP 9's built-in Kotlin rejects (`A problem occurred evaluating project ':firebase_analytics'`). 13.x dropped it but needs `firebase_core` ^5.1, so `cloud_firestore` (7.x) and `firebase_crashlytics` (6.x) move with it. iOS: Firebase SDK 12.x via CocoaPods, iOS 15 minimum, same as the Podfile floor.
- **iOS stays on CocoaPods.** `pubspec.yaml` sets `flutter: config: enable-swift-package-manager: false`. Under SPM, Firebase ships Firestore/gRPC/abseil/BoringSSL as prebuilt frameworks declaring `MinimumOSVersion 100.0`, which bypasses the Podfile's iOS 15.0 floor that App Store Connect validation relies on (#44, #45). Do not remove the opt-out; migrate to SPM in its own change, validated with a TestFlight upload. The plugins themselves (`mic_stream`, `permission_handler_apple` 9.6.1+) are already SPM-capable.
- **`mic_stream` is vendored** at `third_party/mic_stream` via `dependency_overrides` (pub.dev 0.7.2 is unmaintained). Patches: Android dropped the dead v1-embedding `Registrar` import and the unused Kotlin stub (the registered class is the Java `com.code.aaron.micstream.MicStreamPlugin`), and `build.gradle` targets Gradle 9 / AGP 9 (no `jcenter()`, Java 17, compileSdk 36). iOS (`MicStreamPlugin.swift`, crash fixes marked `Harpie patch`): sample buffers on a serial queue (was the concurrent global queue), samples copied and the event sink called only on the main thread, no force-unwrapped sink/session, session start/stop on a serial session queue, a start-up error's details sent as a string (a raw `Error` can't be encoded by the codec). Each buffer goes through `MicSampleBuffer.swift`, which reads its real format: only the first channel of a multi-channel input is kept (read as mono, notes came out an octave low), and a changed sample rate is reported to Dart (`sampleRateChanged` → `MicStream.sampleRateChanges`) before the first samples that have it; the first rate used to be kept until the app was closed, which shifts every note by 1.5 semitones after a 44.1/48 kHz change (`test/mic_sample_rate_test.dart`). The audio session is `.playAndRecord` (`.measurement`, `.defaultToSpeaker`, `.allowBluetoothA2DP`), not upstream's `.record`, which silences all playback: with it a string tap made no sound on iOS while the tuner was listening; stop restores the previous category, mode and options. Dart (`lib/mic_stream.dart`): the first-buffer probe (`_microphone!.first`) handles its error; without that, every failed mic start also escaped as an uncaught error and Crashlytics counted a fatal crash (`test/mic_start_failure_test.dart`). iOS uses the SPM layout (`ios/mic_stream/Package.swift`, sources in `ios/mic_stream/Sources/mic_stream/`), shared by the podspec; the Swift class is `MicStreamPlugin` and the Objective-C shim is gone. Keep the override even if upstream fixes one of these.

## App Store Connect Text (IMPORTANT)

App Store Connect will not save "What's New", Promotional Text or other listing fields that contain ♭ ♮ ♯ (U+266D–U+266F). This applies only to store text — the app itself keeps using ♭/♯ via `NoteText`.

- Write flats in note names with a plain "b": `Ab1`, `Eb7`, `4G–1Ab`.
- When the text is about the symbols themselves, use words: "flat and sharp signs" / "Be- und Kreuzvorzeichen" / "les bémols et les dièses" / "i simboli di bemolle e diesis" / 「降記號與升記號」.
- Also no emoji. Promotional Text is 170 characters max; What's New is 4000.
- Write store text for the App Store version currently live, not the last build — users skip the versions in between.

## iOS PrivacyInfo.xcprivacy

The file at `ios/Runner/PrivacyInfo.xcprivacy` must be added to the Xcode project (drag into Xcode navigator with "Add to target: Runner" checked). Placing the file on disk alone is insufficient — Xcode will not include it in the build without a project reference. This step must be done manually in Xcode.

## Skill routing

When the user's request matches an available skill, ALWAYS invoke it using the Skill
tool as your FIRST action. Do NOT answer directly, do NOT use other tools first.
The skill has specialized workflows that produce better results than ad-hoc answers.

Key routing rules:
- Product ideas, "is this worth building", brainstorming → invoke office-hours
- Bugs, errors, "why is this broken", 500 errors → invoke investigate
- Ship, deploy, push, create PR → invoke gstack-ship
- Release / publish to the App Store or Google Play, push a version to production → invoke release (project skill, not gstack-ship or land-and-deploy)
- QA, test the site, find bugs → invoke qa
- Code review, check my diff → invoke review
- Update docs after shipping → invoke document-release
- Weekly retro → invoke retro
- Design system, brand → invoke design-consultation
- Visual audit, design polish → invoke design-review
- Architecture review → invoke plan-eng-review
- Save progress, checkpoint, resume → invoke context-save
- Code quality, health check → invoke health

## Android CI (GitHub Actions)

`.github/workflows/android.yml` runs `flutter analyze` + `flutter test`, then builds a release APK and AAB on every PR, push to `main`, and manual run (Actions → Android → Run workflow). Download them from the run's **Artifacts**. Release signing comes from repo secrets `ANDROID_KEYSTORE_BASE64` (`base64 -w0 upload.jks`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`; the step writes `android/key.properties` at build time. Without them the build falls back to the debug key (installable, not uploadable to Play). On pushes to `main`, job **Google Play (internal testing)** also uploads an AAB to Play's internal testing track (`fastlane android internal`; testers install the paid app free and get updates from the Play Store). Version code = pubspec build × 10000 + `github.run_number` (e.g. 370112), so it never clashes with production's pubspec build; skipped with a warning without `PLAY_SERVICE_ACCOUNT_JSON`. A newer push to `main` doesn't cancel a running upload. Setup (service account "Release apps to testing tracks", tester list, opt-in link): `RELEASING.md`.

## Store Releases (`/release`)

Use the project skill **`/release`** (`.claude/skills/release/SKILL.md`) to publish to the stores; it works in cloud and local sessions. Setup and the manual path: `RELEASING.md`.

- `.github/workflows/release.yml` (Actions → Release → Run workflow on `main` or a `release/*` branch, or a pushed `v<version>` tag) publishes the `pubspec.yaml` version. Play: production track, all users (`release_status: completed`; the Actions variable `PLAY_ROLLOUT`, e.g. `0.2`, makes it staged). App Store: submits the version's build already in TestFlight (Xcode Cloud uploads every `main` build with its own build number; input `ios_build` picks one, default newest), automatic release on approval, no phased release. Only a version with no build in App Store Connect is built and uploaded by the workflow. It tags `v<version>` and creates the GitHub Release only after every selected store succeeded. Input `platforms` (both/android/ios) re-runs one store.
- Uploads are fastlane lanes in `fastlane/Fastfile` (`android release`, `ios release`; gems pinned in `Gemfile.lock`). iOS signs in CI with the manual "Apple Distribution" cert + "Harpie App Store" profile from secrets.
- Store "What's New" lives in `store/release_notes/<build>/<locale>.txt` (en, de, fr, it, es, nl, pl, cs, sv, sr, ja, ko, zh, zh_TW), one text for both stores. `dart tool/release/check_release_notes.dart` enforces ≤500 chars (Play), no ♭♮♯ and no emoji; the workflow runs it. Notes go only to listing languages that already exist (en → en-US/en-GB, zh_TW → zh-TW/zh-Hant, zh → zh-CN/zh-Hans). The old `android/fastlane/metadata/android/en-US/changelogs/` files are history only.
- **Store listing text** lives in `store/listing/<locale>/` (`title.txt` ≤30 = Play title + App Store name, `description.txt` ≤4000 = both stores' description, `short_description.txt` ≤80 = Play only), one text for both stores, uploaded by every release (`listing_for` in `fastlane/Fastfile`). Unlike notes, it **adds** missing Play listing languages (en-US, de-DE, fr-FR, it-IT, es-ES, nl-NL, pl-PL, cs-CZ, sv-SE, sr, ja-JP, ko-KR, zh-CN, zh-TW); the App Store also gets them added (`APP_STORE_LISTING_LANGUAGES`: en-US, de-DE, fr-FR, it, es-ES, nl-NL, pl, cs, sv, ja, ko, zh-Hans, zh-Hant; Apple has no Serbian). Optional `keywords.txt` (≤100, comma-separated) sets App Store keywords for that language; without it ASC's keywords stay. A language without a support URL gets the English one (ASC refuses a submission without it). App Store subtitle and promotional text stay in App Store Connect. `dart tool/release/check_store_listing.dart` checks lengths, ♭♮♯ and emoji; the workflow runs it. Edit the listing in these files, not in the store consoles, or the next release overwrites the change.
- Version bumps happen in their own bump PR (to test on TestFlight first) or in the release PR (`chore(release): v<version>`), never in feature PRs. `/release` bumps only when the `pubspec.yaml` version was already released.
- **Screenshots:** the release PR re-renders `store/screenshots/` (`tool/store_screenshots/generate.sh en fr zh_TW`, then `tool/store_screenshots/compare.py`, which reverts noise-only diffs: same-toolchain renders are pixel-identical, tolerance 0.01% of pixels). When `store/screenshots/` changed since the last `v*` tag, the workflow replaces Play's phone screenshots and every App Store size, for listing languages with a full set; input `screenshots` = `always`/`never` overrides.
