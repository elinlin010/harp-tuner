# Changelog

All notable changes to Harp Tuner are documented here.

## [Unreleased]

### Fixed
- iPhone and iPad: notes stay right when the microphone's sample rate changes while Harpie is open. Before, the first rate was kept until the app was closed, so every note could read about 1.5 semitones off.
- iPhone and iPad: a microphone that records in stereo is read correctly. Its notes would have read an octave low. Both were found by reading the code; neither has been seen on a real device.

## [2.1.0+51] - 2026-12-30

### Added
- Hold the phone or tablet sideways and the tuner lays itself out for it, in both layouts. The Tuner layout puts the screen in the middle, instrument, A4 and settings on the left, Start / Stop on the right and the strings along the bottom. The Classic layout uses the same places on phones, with the auto / reference toggle over Start / Stop. Turning never interrupts tuning.
- Listen on open: opening Harpie, or coming back after 10 minutes away, starts listening without a tap, once you have had a string in tune and allowed the microphone. It doesn't start while another app plays audio, and stops after 2 minutes without a note. Switch it off in Settings.
- Usage stats: whether a tuning session was started by a tap or by itself (`tuning_start` {start}), and changes of the new switch (`listen_on_open_changed`).

### Changed
- Tapped strings sound like a plucked harp, all equally loud and exactly in tune. Before, they sounded metallic and read 3 to 15 cents sharp on a tuner.
- iPhone: with the microphone off, a tapped string rings out instead of being cut off after about a second.
- The microphone is let go of while Harpie is in the background, and taken back on return.
- The idle text names the Start key by its label ("Tap Start Tuning to begin").

## [2.0.4+50] - 2026-12-25

### Changed
- When the microphone can't be used (a call or another app has it, its permission is off, or it couldn't start), one alert over the tuner says what happened and how to fix it, in both layouts. It replaces the card that squeezed the tuner.
- New installs pick their instrument from pictures: Lever Harp, Pedal Harp or Another instrument. Lever Harp opens its string count and lowest / highest string in the same dialog, starting at 34 strings. One button, **Save settings**, saves it all, and nothing is picked beforehand. As before, updates never see it.
- Usage stats: the layout and whether the install is new or an update are now set when the app opens, not only when tuning starts.

## [2.0.3+49] - 2026-12-22

### Fixed
- When the microphone can't start because a call or another app is using it, Crashlytics no longer counts a crash (first seen on iPhone in 2.0.0). The alert with Try Again is unchanged.

## [2.0.2+48] - 2026-12-22

### Added
- New installs are asked once which instrument they tune (Lever Harp, Pedal Harp or Another instrument), then shown where to change it: the HARP key or Settings. Until now everyone started on the lever harp. Updates, and installs from 2.0.0 or 2.0.1, are not asked.
- Usage stats: the theme in use, at most once a day when the app opens (`theme_in_use`), and the answers to the instrument question.
- Releases now attach the App Store header and search results art to the iOS version they submit.

### Changed
- Tuner layout: the raised keys are shallower, with a softer shadow. Store screenshots and App Store header and search art show the new keys.

### Fixed
- iPhone: tapping a string plays its tone. The tone was handed to iOS as a file it couldn't open, so every tap was silent, listening or not. A tone that fails to play is now reported to Crashlytics.
- Mahogany and Walnut: the Start key's label is light gold instead of dark ink on a dark key.

## [2.0.1+47] - 2026-12-21

### Fixed
- Harpie's font (Outfit) is now built into the app instead of downloaded on first use. With no internet the app no longer falls back to another font, and the failed download is no longer reported to Crashlytics as a crash (iOS issue first seen in 2.0.0).

## [2.0.0+46] - 2026-12-15

### Added
- The Tuner layout, reworked: Harpie as a handheld tuner, with the note and a needle on the screen, ♭ / in tune / ♯ lights, the string row, one big labelled Start key, and keys on the case for the instrument ("HARP / Lever · 34") and A4 ("A4 / 440 Hz") that open Settings at that section. There are no modes: it always tunes to the nearest string, and tapping a string plays it.
- Settings › Layout (installs updated from 1.x): two pictures, Classic and Tuner, as the first section of Settings, so either layout's settings key leads straight back to the other one.
- Updating from 1.x: a one-time "Meet the new layout" offer. **Try it** switches and shows a note with **Switch back**; **Maybe later** shows a note with a **Settings** button that opens the layout picker.

### Changed
- New installs start in the Tuner layout. They get no offer and no Layout section in Settings. Installs updated from 1.x keep the layout they had (Classic unless they picked Tuner).
- Usage stats: `layout_changed` (where a layout was picked: offer, settings or switch back), the offer's answers, and user properties `layout` and `install_cohort` (`new` or `upgrade`).
- Store screenshots and App Store header and search art show the Tuner layout. The reference-mode scene is replaced by Cobalt reading sharp.

### Fixed
- iPhone: tapping a string now plays its tone while the tuner is listening. It used to stay silent until the tuner stopped.
- Google's test devices (Play pre-launch reports) no longer count as Harpie users.

## [1.5.9+45] - 2026-12-10

### Added
- Czech and Swedish, in the app (Settings > Language) and on the Google Play and App Store listings.

### Changed
- Releases now set App Store keywords per language and give new App Store languages the English support URL.

## [1.5.8+44] - 2026-12-09

### Changed
- Same as 1.5.7: App Store listing in Polish, Japanese, Korean, Spanish and Dutch. 1.5.7 went live with 1.5.6's build and without the new languages, because 1.5.6 was still in review when it was submitted. No app changes.

## [1.5.7+43] - 2026-12-08

### Changed
- App Store listing in Polish, Japanese, Korean, Spanish and Dutch (the release now adds missing App Store languages, as it already did on Google Play). No app changes.

## [1.5.6+42] - 2026-12-08

### Fixed
- Turning off **Share anonymous usage stats** could close the app when its opt-out record couldn't be saved. The record's error is now handled, so the switch just turns off.

## [1.5.5+41] - 2026-12-06

### Changed
- Usage stats (only with **Share anonymous usage stats** on): each tuning session now reports every mode it used (Auto and Reference) with its own time and outcome, plus how often the mode was switched, instead of one "mixed" mode. Leaving the app while tuning now ends the session, so those sessions are counted too; coming back still listening starts a new one. Nothing visible changes in the app.

## [1.5.4+40] - 2026-12-05

### Added
- Polish, Serbian, Japanese and Korean: Settings › Language now offers Polski, Srpski, 日本語 and 한국어. The Google Play listing is available in these languages too.

### Removed
- Russian. Anyone who had picked Русский now sees Harpie in English. The store listings no longer include Russian.

## [1.5.3+38] - 2026-12-03

### Added
- Spanish, Dutch and Russian: Settings › Language now offers Español, Nederlands and Русский. The store listing is available in these languages too.
- Reference mode: tapping a string while the device's media volume is off still plays it, and a short alert says to turn the volume up, so the string never seems silent. It shows for 4 seconds, or until tapped.

## [1.5.2+36] - 2026-12-01

### Added
- On first launch, Harpie asks once for help making it better: sharing usage stats shows which features people use and where tuning gets tricky. **I agree** closes it; **Go to Settings** opens Settings at the **Share anonymous usage stats** switch so you decide there. Everyone sees it once, new installs and updates alike, unless stats are already off.
- Turning usage stats off sends one record of it (where it was turned off, platform and app version; no user, install or device ID) to Firestore, so the weekly dashboard can count opt-outs. Analytics can't carry it: once collection stops, it may drop the event.

## [1.5.1+35] - 2026-11-30

### Added
- The gauge's big note can now show its octave number, set small under its ♭ or ♯ (or in that spot when there is none), so the note stays centred. With a harp selected, Settings → Note → **Show scientific octave** turns it on (A♭4). It's off by default, since the string row already names each string (3A♭); your choice is saved once you change it. With Instrument set to **None**, Harpie is a chromatic tuner for any instrument: the octave is always shown, and the switch is shown on and locked, like Always show flats with a harp.

### Changed
- Microphone alerts now say what happened and how to fix it, with one button that does it. Microphone access off: **Open Settings**. A call or another app is using the microphone: **Try Again**. Any other microphone problem: **Try Again**, and restart Harpie if it keeps happening. They used to show a technical error message, and the permission alert pointed to a "Tuner" entry in Settings that doesn't exist.
- The app now sends crash reports (Firebase Crashlytics) so crashes can be found and fixed faster.
- Harpie now shares usage stats (Firebase Analytics: no account, no advertising ID, no free text; a per-install app ID only) to help improve the app. Settings → **Share anonymous usage stats** turns it off; it's on by default, and your choice is saved once you change it.
- Store screenshots: a new scene shows Harpie with no instrument (with the octave number), the pedal harp scene uses the Blueprint theme, and the settings scene shows the new Show scientific octave switch.

### Fixed
- iOS: fixed two crashes with the microphone. One happened while tuning, when the microphone sent audio to the app from a background thread. The other happened when the microphone couldn't start, for example during a call; the app now shows the "Try Again" alert instead.
- ♭ and ♯ no longer draw bigger than the letters at large accessibility text sizes.
- Simplified Chinese now uses Simplified characters throughout. Most of it was showing Traditional Chinese.

## [1.5.0+34] - 2026-10-19

### Added
- Lever harp: you can now choose the lowest and highest string, not just the number of strings. Settings → Instrument has a one-line Range row (◀ 4G ▶ – ◀ 1A♭ ▶), and the string count follows the range you pick (19–40 strings, anywhere from A♭1 to E♭7). The string-count slider keeps your top string and only moves it when the bass end runs out. Settings show strings in harp notation (e.g. "4G", "1A♭"), like the string row.
- Lever harp: 23 strings now default to 4G–1A♭ (G3–A♭6). If you already used 23 strings, you keep your 4D–1E♭ layout.

### Fixed
- Choosing **None** as the instrument is now remembered when you reopen the app. Before, it went back to the lever harp on every launch. If you use None, select it once more after updating.

## [1.4.4+33] - 2026-09-27

### Fixed
- iOS: low strings no longer jump to a wrong note name, e.g. a bass D showing as A or E♭ showing as G. The microphone often picks up a low string's overtones (A is D's 3rd harmonic, G is E♭'s 5th), and two such readings in a row used to count as a new note. Overtone readings are now ignored unless they keep coming for about a quarter of a second, which means a string at that pitch was really plucked. In reference mode, plucking the selected string still switches right away. Android is unchanged.

## [1.4.3+32] - 2026-09-27

### Fixed
- iOS: plucking the same note an octave away (e.g. G5 while G4 still rings) now switches to the new octave. It used to stay on the old one until both strings were silenced. A note whose pluck first reads an octave high now also settles on the right octave. A brief overtone flash on a held note still never changes the octave, and the lowest strings (below 130 Hz) still hold their octave. Android is unchanged.
- Maple and Spruce: the detected or tapped string now lights up the way it does on the dark wood themes. It turns coral (C), sky blue (F) or white with an orange glow (other strings). Before, it switched to its dark string colour, so the highlight looked dimmed.

## [1.4.2+31] - 2026-09-26

### Changed
- Under-the-hood update to the app's build tooling. Nothing changes in how tuning works.
- Android: switches to the Android Gradle Plugin's built-in Kotlin support. The audio, preferences, screen-wake, app-info and device-info plugins are updated to versions that support it (device_info_plus 13, package_info_plus 10, wakelock_plus 1.8, audioplayers 6.8).
- iOS: the microphone plugin and the permission plugin are now ready for Swift Package Manager. The app itself still builds with CocoaPods, so Firebase keeps the same iOS 15.0 packaging that App Store Connect accepts.

## [1.4.1+30] - 2026-09-26

### Fixed
- iOS: the Stop button is solid gold again. It could look washed out or half-transparent, especially after tapping Start/Stop a few times.
- The glow on the detected or tapped string is easier to see again. The new themes had made it too faint.
- ♭ and ♯ now look the same on iPhone, Android and iPad, in the gauge's big note, the string labels and the settings. They are set small at the top right of the letter. They used to come from each phone's own fallback font, so their size and position varied, and on iPhone the big note could sit off-centre.

### Changed
- Android build tooling upgraded to Gradle 9.3.1 / AGP 9.1.0 / Kotlin 2.4.0.

## [1.4.0+29] - 2026-09-25

### Added
- Four wood themes inspired by concert harps — wood-grain surfaces with gold hardware: **Maple** and **Spruce** (light), **Mahogany** and **Walnut** (dark). The gauge sits in a gilded frame, the strings hang from a harp neck with gold tuning pins, and the Start/Stop button, mode toggle and switches are gold leaf. The needle and the in-tune note circle stay green, so "in tune" still reads at a glance. The wood themes come first in the theme picker.
- The dark-mode switch now jumps to each theme's partner: Maple ↔ Mahogany, Spruce ↔ Walnut, Linen ↔ Blueprint, Milk ↔ Void.

### Changed
- Linen, Milk, Blueprint and Void pick up the same detailing as the new design. The tuner gauge sits in a framed card: a border, a thin inner frame line and a soft shadow. The settings cards and the Settings/feedback buttons get a fine border. The note name uses a lighter weight.
- Every theme now shows the harp neck above the strings: a rail with a tuning pin at the top of each string. The wood themes use a wood-grain rail with gold pins; Linen, Milk, Blueprint and Void use a plain rail in their own colours with silver pins. Strings are slightly thicker (3px).
- Tapping a string in reference mode is gentler. The tapped string now lights up with a soft glow that hugs it and fades in, then fades out slowly when you move to another string. Before, a box-shaped highlight popped in around it. The string row also stays where it is when you tap, instead of sliding the string you just touched to the middle; it only scrolls if the string is partly off the edge. In auto mode the detected string is still centred.
- New installs open on Maple. Existing installs keep the theme they already have (Linen unless you picked another) — nothing changes until you choose a wood theme in Settings → Theme.

## [1.3.0+28] - 2026-09-21

### Added
- The screen now stays awake while the tuner is listening. Tuning string by string means long stretches without touching the phone, so the display used to dim and lock in the middle of a session. The screen is held awake only while a session is actually running: it is released the moment you stop tuning, so the display is never kept on in the background or after you put the app down. Tapping strings in reference mode keeps the session alive, so the screen stays on while you work through a tone at a time. If something interrupts you — a call, locking the phone, switching apps — the hold is re-established when you come back, so an interrupted session doesn't quietly lose it and start dimming again.

## [1.2.1+27] - 2026-07-14

### Fixed
- iOS: switching strings no longer requires damping the previous one first. Plucking the next string while the last one was still ringing could leave the display stuck on the old note until both strings were silenced — the detector treated every reading of the new note as a stray outlier and waited for a silence gap that never came. A genuine note change now re-locks within a few frames even while the previous string rings, in both auto and reference mode. Overtone rejection is unchanged: a brief harmonic flash on a held note still never switches the display. Android was not affected.

## [1.2.0+26] - 2026-07-13

### Added
- In-app feedback. Send feedback from a new button on the main screen or from Settings, with an optional 4-level satisfaction rating (Love it / It's fine / Needs work / Frustrating). A prompt also appears if a tuning session ends without ever locking a note. Feedback is anonymous (no account, no tracking) and includes app/device context to help diagnose issues. Available in all 6 languages.

## [1.1.15+25] - 2026-06-18

### Changed
- iOS and Android now use separate, independently-tuned pitch-detection algorithms instead of one shared one. They had been cross-interfering: tuning detection for Android (slower devices) was degrading accuracy on iOS, where notes were misread as wrong or wrong-octave pitches. Each platform's detector is now frozen to the version that worked well in its own store — iOS to the App Store 1.1.10 behavior, Android to the Play Store 1.1.11 behavior — and kept independent so future tuning of one platform can't regress the other. The recent iOS-targeted detection experiments (the bass-interval, sub-harmonic, and octave-guard tweaks) are rolled back in favor of iOS's known-good store algorithm.

## [1.1.14+24] - 2026-06-09

### Fixed
- A plucked note is no longer occasionally shown an octave too high (e.g. B♭4 displayed as B♭5), on any note. The acquisition re-anchor added in 1.1.13 was treating a string's strong 2nd harmonic — which sounds exactly one octave up — as if it were a sub-harmonic, and jumping the display up an octave when that overtone flashed during the attack. Re-anchoring is now limited to the twelfth (÷3, a different pitch class, e.g. the C-read-as-F case), which is unambiguous; the octave-class overtones (×2, ×4) are no longer re-anchored, so the displayed octave stays put. The C-read-as-F fix from 1.1.13 is unchanged.

## [1.1.13+23] - 2026-06-06

### Fixed
- A freshly plucked string is no longer occasionally detected as a wrong, much lower note — e.g. playing C showing F, or the display refusing to switch until you plucked a second time. The cause was a sub-harmonic misread (the detector reading C4 as its ÷3 sub-harmonic F2): if that wrong low reading arrived first in the pluck attack, the real higher note was folded down onto it and the note locked low. Acquisition now re-anchors up to the true fundamental when incoming readings are a persistent higher multiple of the seed, so notes lock onto the right string on the first pluck. Applies in chromatic, lever, and pedal harp modes. Sustained notes are unaffected (a held string still rejects overtones without drifting).

## [1.1.12+22] - 2026-06-05

### Fixed
- iOS pitch detection no longer misreads notes as a nearby wrong note an octave off (e.g. playing B showed E). The Android reliability fix had widened a bass harmonic-correction rule too far, so any real fourth or fifth above a bass note (anything from E3 / 165 Hz upward) was collapsed back onto the lower note instead of switching. The correction is now limited to the very lowest strings (below 130 Hz), where weak fundamentals genuinely make the detector jump between overtones. Real melodic intervals in the playable bass now switch correctly, while the original weak-bass fix (a ~61 Hz string read as its 124/184 Hz overtones) still holds. Detection behaves identically across chromatic, lever harp, and pedal harp.

## [1.1.11+21] - 2026-05-31

### Fixed
- Pitch detection is far more reliable on Android, especially on slower devices. Notes are detected faster after pressing start, moving between strings no longer stalls for a second or two, and low strings no longer flip to the wrong note (e.g. a low C reading as G).
- Bass strings hold the correct note instead of jumping between octaves. A weak-fundamental string whose harmonics confuse the detector (reading as a fifth or octave away) is now pulled back to the note you actually played.
- A freshly plucked string no longer flashes a wrong note for a moment before settling — the attack transient is filtered out.
- Held strings read a steady cents value you can tune against, instead of the needle floating.
- Gauge now shows only the note letter and accidental (e.g. "A♭") without the octave or register number, which was redundant with the string list below.
- Note text on the gauge was being clipped by the in-tune circle on devices with different font metrics (observed on iPhone 17). Removed the `Clip.antiAlias` constraint and changed the `FittedBox` alignment from a downward y-offset to exact center, keeping all glyph corners equidistant from the circle edge.

## [1.1.10+20] - 2026-05-29

### Fixed
- Pitch detection now reliably catches notes played in quick succession (~1 per second). Previously, any note plucked during the ~100 ms compute window was silently dropped — its attack never reached the detector. Audio now accumulates continuously; only the detection trigger is gated, so back-to-back notes are no longer missed.
- Fixed three race conditions in the audio pipeline that could occur during rapid reference-mode tapping: a stop-then-start cycle no longer emits stale detection results into the new session, does not reset the new session's concurrency guard, and no longer allows two compute isolates to run simultaneously against the same accumulator.

## [1.1.9+19] - 2026-05-29

### Changed
- String labels now use harp-convention register numbering instead of scientific octave notation. The top two pedal harp strings (G and F) are register 0; each descending group of seven diatonic strings increments the register. The register number appears before the note letter — for example, `0G♭`, `1E♭`, `4C♭`, `7C♭` — matching the numbering harpists use. Both the string list and the tuner gauge now display this format.

## [1.1.8+18] - 2026-05-29

### Fixed
- `PitchDetectionService._startMic`: mic setup now properly yields before emitting errors, so callers can subscribe to the stream before any error is delivered (broadcast streams silently drop events with no listeners).
- `_startMic` now guards against a double-start race: if `start()` is called a second time before the first yield resolves, the stale coroutine detects the controller has been replaced and exits cleanly — preventing a leaked mic subscription that would double CPU usage.
- `MicStream.sampleRate` callback is now guarded with `.catchError` so an unhandled rejection cannot silently corrupt the YIN sample rate; the default of 44100 Hz is preserved on error.
- `PitchServiceError` now `implements Exception` so Dart's zone/stream error system reliably delivers it through broadcast streams on both Android and iOS.

### Changed
- Test coverage for `PitchDetectionService` increased from 85% to 94%. Eleven new tests added: accumulator overflow trim, mic stream injection (catch block, data callback, error wrapping), and pitch accuracy at A4 (440 Hz), C4, G3, A5, C5 — each within ±15 cents. Amplitude-independence and 50% overlap window tests verify the cross-platform detection pipeline.

## [1.1.7+17] - 2026-05-29

### Fixed
- Android pitch detection: switched microphone audio source from `DEFAULT` to `UNPROCESSED` (`AudioSource.UNPROCESSED`, API 24+). Google's audio HAL on Pixel and other Android devices applies AGC and noise suppression on the default source, subtly distorting the YIN autocorrelation waveform and producing a small systematic pitch offset compared to iOS (which uses `.measurement` mode, disabling all signal processing). `UNPROCESSED` bypasses these effects for a raw signal equivalent to iOS.

## [1.1.6+16] - 2026-05-29

### Fixed
- Auto mode with a harp selected: note names now snap to the nearest harp string label (never ♯) instead of using chromatic 12-tone snapping. The displayed note always matches the highlighted string in the string visualizer.
- `togglePreferFlats` now resets the hysteresis counters (`_confirmedNote`, `_challengeNote`, `_challengeCount`) so the new accidental notation takes effect on the very next pitch frame rather than waiting out the challenge delay.
- `setA4Hz` with a harp selected: recalculates cents against the harp string frequency instead of re-running chromatic snapping, preventing the note label from reverting to an off-harp name (e.g. `G4` → `G♭4`).

### Changed
- Six regression tests added to `tuner_notifier_test.dart` guarding the preferFlats/alignment invariants: no-♯ in auto mode, closest-string alignment for common accidental pitches, `setA4Hz` label stability, and hysteresis reset on `togglePreferFlats`.

## [1.1.5+15] - 2026-05-28

### Fixed
- YIN pitch detection now runs on a background isolate (`compute()`), eliminating main-thread jank during pitch analysis. A `_processing` guard drops incoming audio frames while the isolate is busy so the UI never stalls.
- Reference tone playback on iOS: `_suppressUntil` and the early-stop timer are now armed before `play()` instead of after, so the mic suppression window actually covers the tone.
- Reference tone playback on Android: microphone is paused before `play()` starts (restoring correct speaker routing — AudioRecord + MediaPlayer active simultaneously routes output to the earpiece).
- Android restart timer: `_tonePlayer.stop()` is now properly awaited inside an `async` callback; a stop failure no longer silently leaves the mic paused with no recovery path.
- Mode switch mid-suppression: switching from reference to auto mode clears `_suppressUntil` so pitch detection is not silently deaf for up to 1.5 s after the switch.
- iOS early-stop timer now checks `_disposed` before calling `_tonePlayer.stop()`.
- `stopListening()` explicitly stops the tone on iOS when it cancels the pending early-stop timer.
- `fake_async` dev dependency pinned to `^1.3.3` (was unconstrained `any`).

### Changed
- Test coverage raised from 95% to 98.7% (337 tests, all passing). New suites cover the pitch-detection pipeline via a `processChunkForTest` hook, TunerNotifier error handlers and timer callbacks via `FakeAsync`, reference tone playback paths, and the non-const `TunerScreen` constructor.

## [1.1.4+14] - 2026-05-27

### Fixed
- In-tune note circle now clips correctly on iOS — Outfit font glyphs are slightly larger on CoreText than on Skia, causing the note letter to overflow the circle edge. Fixed by moving FittedBox directly inside the AnimatedContainer (tight 160×160 constraints) and adding `clipBehavior: Clip.antiAlias`.

### Changed
- In-tune color scheme inverted: the note circle fills with a medium sage colour (55% alpha) and the gauge card returns to its standard `surfaceHi` background. Previously the card glowed light green and the circle was transparent.
- In-tune note text is white (92% alpha for the letter, 87% for the accidental, 65% for the octave) for legibility against the sage circle. Text colour returns to the standard note colour when out of tune.
- Note font weight no longer changes on in-tune — always `w400`, no bold jump.

## [1.1.3+13] - 2026-05-27

### Changed
- Test coverage raised from 78% to 95% (306 tests, all passing). New test suites cover the tuner state machine, settings persistence error paths, reference tone synthesis, gauge rendering, all 6 locales, and the app entry point.

## [1.1.2+12] - 2026-05-26

### Changed
- Pitch state is now shown directly in the note name area: ♭ and ♯ indicators flank the detected note as glowing circular bulbs, and the note lights up inside a large green circle when you're in tune.
- Note name is larger and bolder when in tune for instant recognition at a glance.
- In dark themes (Blueprint, Void, Phosphor), the note name uses a softer colour to reduce eye strain at display size.
- Flat/sharp bulbs have a transparent background when inactive, matching the clean look of the gauge.
- Removed the separate pitch indicator row below the gauge — pitch feedback is now integrated into the note display.

## [1.1.1+11] - 2026-05-15

### Changed
- CocoaPods updated from 1.12.0 to 1.16.2 (iOS dependency manager maintenance update).

## [1.1.0+10] - 2026-05-11

### Added
- In-tune glow: the gauge section background and note readout text animate to the accent color when the needle is within ±15¢ of the target pitch. Matches the same stability-gated signal used by the pitch light bulbs, so all three indicators agree.

### Fixed
- Gauge card background is now always visible (uses surfaceHi base color) so the card padding is not invisible in idle or out-of-tune states.
- Reminder snackbar English copy: "Set all pedals to ♭ before tuning" → "Set all pedals to flat before tuning".

## [1.0.9+9] - 2026-05-10

### Changed
- Tuning reminder setting renamed from "Show tuning reminder" to "Tuning Reminder" with a short description underneath explaining what it reminds you to do.
- Tuning reminder snackbar is now tappable anywhere to dismiss — no longer requires tapping a small "Got it" button. The dismiss button is now a larger, bold "OK" label for quicker reading.
- Snackbar message text is larger (16px) and more concise, making it easier to read at a glance before you start tuning.
- Swipe-to-dismiss on the tuning reminder snackbar is intentionally disabled — the reminder is safety-critical and should not be accidentally swiped away.

## [1.0.8+8] - 2026-04-24

### Changed
- When a harp is selected, the "Always show flats" toggle is now locked ON and visually dimmed — harps are conventionally notated in flats, so the setting is not user-configurable while a harp type is active.
- Lever harp string count is now shown inline directly below the Lever Harp option in the instrument settings, making the connection between instrument type and string count clearer.
- The instrument display card on the main screen now combines the harp type and string count into a single card ("Lever · 34") instead of two separate cards. The A4 calibration card remains alongside it.

## [1.0.7+7] - 2026-04-10

### Changed
- App renamed to **Harpie** with a new terracotta harp icon across iOS and Android.
- Bundle ID set to `com.career010.harpie` for both platforms.
- Launch screen updated to terracotta background on iOS and Android.
- App defaults to lever harp on first launch so the tuner is immediately usable without setup.

### Fixed
- Android adaptive icon now uses the correct per-density foreground layers with terracotta background.
- Android launch background corrected to use `@color` reference (raw hex was invalid in `<item android:drawable>`).
- Android `MainActivity` moved to `com.career010.harpie` package to match the updated namespace.

## [1.0.6+6] - 2026-04-09

### Changed
- Lever harp string range is now treble-anchored: the top string is always E♭7 and the bass end varies with string count (40 strings → A♭1–E♭7, 34 strings → G2–E♭7, 19 strings → A♭4–E♭7). The subtitle in the harp selector and settings now shows the actual bottom note for the selected count.
- Chinese name for lever harp corrected to 撥鍵豎琴 (was 槓桿豎琴) in zh and zh_TW.
- Tuning reminder snackbar reworded in all 6 locales to lead with "Before tuning, …" structure for clearer action framing.

## [1.0.5+5] - 2026-04-09

### Added
- Tuning reminder: when the tuner starts listening, a snackbar prompts pedal harp users to set all pedals to the flat position and lever harp users to disengage all levers before tuning. The reminder persists until dismissed with "Got it" or the tuner stops.
- Settings toggle: "Show tuning reminder" — disabling it hides the snackbar immediately if it's active; re-enabling it while the tuner is running brings the reminder back.

### Fixed
- Reminder snackbar updates its text in real time when you switch harp type while the tuner is active.
- Reminder snackbar colours are correct across all 5 themes: dark themes use the surfaceHi background with an inTune accent and border ring for clear visibility against near-black screens.
- German translation typo: "obste Raste" corrected to "oberste Raste".

## [1.0.4+4] - 2026-04-07

### Changed
- App renamed from "Harp Tuner" to "Harpie" across Android manifest, iOS Info.plist, and app title

## [1.0.3+4] - 2026-03-26

### Fixed
- Reference mode on Android: tapping a string now plays the tone immediately through the speaker instead of after stopping tuning. Root cause was an Android audio routing conflict — `AudioRecord` (mic) and `MediaPlayer` (tone) simultaneously active routes output to the earpiece. Fix: mic is paused while the tone plays and automatically restarts 2.3 s later.
- Tone synthesis tail wobble: polarisation beating and frequency jitter now fade out faster than the main tone (4× decay multiplier) so the sustain tail rings clean and stable.
- Reference tone pitch accuracy: removed the pitch glide (+8 cents at onset) which could cause users to tune sharp if they matched the attack rather than the settled pitch. Reference tones are now pitch-accurate from the first sample.
- iOS AppDelegate no longer activates `AVAudioSession` at launch (which was interrupting background music and risked App Store rejection). Audio session configuration now happens only when the mic is first activated.
- Body resonance filter: `bodyGain` is now clamped to 1.0 to prevent the 180 Hz resonant peak from boosting partials above unity and causing clipping on bass strings.
- Concurrent precompute: background tone synthesis is now limited to 4 simultaneous isolates (was unbounded), preventing OOM spikes on pedal harp (47 strings × ~9 MB peak = ~420 MB before the fix).
- Double-subscription guard added to `_attachMicSubscription` to prevent a second mic stream being created if called while one is already active.
- Rapid double-tap bug: the mic restart timer now uses `state.isListening` (intent) rather than `_pitchSub != null` (actual) so tapping two strings quickly no longer leaves the mic paused indefinitely.

### Changed
- Tone synthesis upgraded from 4 acoustic layers to 8: register-scaled inharmonicity, pitch-dependent decay, dynamic partial count, soundboard body filter, pluck noise burst, body knock impulse, partial frequency jitter, polarisation beating.
- Reference tone precomputation: all harp string tones are synthesised in the background when entering reference mode so the first tap plays instantly.

## [1.0.2+3] - 2026-03-22

### Added
- Reference mode: tap any string in the string visualizer to hear a harp-like synthesised tone and pin it as the tuning target; the gauge then shows how many cents you are from that specific string
- Reference tone synthesis: inharmonic partials, two-phase pluck decay, polarisation-plane beating, and early reflections for a natural harp-string timbre
- Mic suppression window after playback prevents speaker output from confusing the pitch detector
- `TunerMode.reference` state with `referenceString` and `isPlayingTone` fields; all 5 localisations updated
- `modeAuto` / `modeReference` / `referenceTapHint` localisation strings (EN, DE, FR, IT, ZH)
- `audioplayers` dependency for low-latency audio playback

### Changed
- Mode toggle labels now use `sans` style instead of `label` — removes inappropriate `letterSpacing: 2.5` from mixed-case tab text
- Settings section headers use `sans` with `w600` weight instead of `label` (removes all-caps letter-spacing from body UI labels)
- Dark-mode string colors: removed hardcoded bypass — each theme now uses its own `stringC/F/Natural` from `TunerThemeData`
- Harp select card shadows softened: opacity 40% → 8%, blur 12 → 16 px (lighter, papery lift)
- String visualizer height increased to 116 px, string lines to 68 px for better touch targets
- Gauge arc sizing: proportional cap (`maxH × 0.65`) replaces fixed 150 px floor — prevents `clamp(lower, upper)` crash on small screens in reference mode
- Idle readout icon: `music_note` → `mic_none` (not listening) / `graphic_eq` (listening)
- Gauge layout: `mainAxisSize.min` + `Expanded` wrapper so dead space below button is eliminated
- Pitch light bulb sizes reduced (flat/sharp 40→30 px, in-tune 60→44 px)

### Fixed
- `isPlayingTone` now always resets to `false` via `try/finally`, even when `AudioPlayer` throws
- `TonePlayerService.play()` captures `AudioPlayer` locally before async gap — prevents NPE if `dispose()` runs during `compute()`
- `setTunerMode` errors logged via `try/catch` instead of silently discarded
- Reference mode with no string tapped no longer falls through to auto-mode note detection

## [1.0.1+2] - 2026-03-22

### Added
- Reduced-motion support: animations skip or jump-cut when `MediaQuery.disableAnimationsOf` is set (gauge, fade-in, page transitions)
- Semantics annotations on gauge (stale-reading label), mic error banner, and settings button for screen reader support

### Changed
- Gauge needle: spring physics with EMA smoothing; needle tail anchors at arc midpoint; ±50/0 labels only (removed mispositioned CENT label)
- F-string dark-mode color: inverted landmark approach — near-white `#CDCDC8` on dark themes so F strings are legible at full contrast across all dark themes (Void, Blueprint, Phosphor)
- Landmark string inactive opacity raised to 0.92 (vs 0.65 for naturals) to reinforce C/F identity in all modes
- White rim opacity on dark-mode strings raised from 0.30 → 0.45 for better legibility
- Mic error banner: replaced `Colors.amber` with `theme.sharp` for proper theme integration
- Pitch light indicator: label size 16 → 14px, active weight w700 → w600 (less dominant, better hierarchy)
- Settings button: vertical padding 16 → 10 (less dead space, tighter feel)
- Harp select screen: label capitalisation changed to sentence case; gold accent colours replaced with `textSecondary` for subtler hierarchy
- Language row: `ConstrainedBox(minHeight: 48)` ensures accessible touch target

### Fixed
- Mic error banner Semantics labels were hardcoded English — now use `AppLocalizations` keys
- Dead conditional in `StringCell._inactiveAlpha` simplified (`_isDark ? 0.65 : 0.65` → `0.65`)
- `pumpAndSettle` in widget smoke test caused timeout with repeating `AnimationController` — changed to single `pump()`
- Widget test expected removed text — updated to `find.text('Start Tuning')`

## [1.0.0+1] - initial release
