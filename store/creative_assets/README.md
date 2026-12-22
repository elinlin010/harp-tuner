# App Store creative assets

Marketing art for the App Store's **Header and Search Results** slots (App
Store Connect → your app → Product Page Information → Header and Search
Results, or Asset Library), shown on iOS 27 and iPadOS 27. Rendered by
`tool/store_screenshots/generate.sh` from the app's own widgets: a headline
and subline beside the real Tuner layout (the handheld tuner new installs
start in since 2.0.0), over a harp seen up close (neck, tuning pins and
full-height strings, the lit A-flat string behind the tuner).

| File | Slot | Size |
|---|---|---|
| `header_<theme>_<locale>.png` | Header (21:9) | 3840 × 1646 |
| `search_results_<theme>_<locale>.png` | Search Results (3:2) | 3840 × 2560 |

Themes: `maple` (light, the default for new installs) and `walnut` (dark);
use one theme for both slots. Locales: one set per language in `copy.json`: `en`, `de`, `fr`, `it`, `es`,
`nl`, `pl`, `cs`, `sv`, `sr` (Latin), `ja`, `ko`, `zh` (Simplified), `zh_TW`
(Traditional): every language the app speaks. No Russian. Upload each set to
the matching App Store localization (its listing text is in
`store/listing/<locale>/`). App Store Connect has no Serbian localization, so
the `sr` set has no slot today (Serbia's storefront shows English (U.K.)); it
is kept for Google Play or a later Apple language.

## Text

`copy.json` holds the headline (`title`) and subline (`subtitle`) per locale
and slot (harp terms as in `store/listing/<locale>/`). `\n` breaks a line; a line too long for its column shrinks
instead of wrapping. App Store text rules apply: no flat/sharp signs, no
emoji, no prices or awards. To add a language, add its block and render it.

## Layout and cropping

On iPhone the product page shows about the middle 60% of the header's width
at full height; the search card shows the whole image about 358 pt wide.
Apple guarantees only an **art safe area** on every device (header 1646 × 661
at x 1097, y 493; search results 2168 × 1030 at x 836, y 765), so the text and
the tuner's face (screen, lights and string rail) sit inside it and the render
fails if any of them leaves it. The tuner's keys below the face, and the harp
strings around everything, are background and may be cropped.

## Regenerating

```bash
DEVICES=creative tool/store_screenshots/generate.sh en de fr it es nl pl cs sv sr ja ko zh zh_TW
```
```bash
python3 tool/store_screenshots/compare.py
```

The full `generate.sh` run renders these too. Layout: `_Banner`,
`_HarpField` and `_creatives()` in
`tool/store_screenshots/store_screenshots_test.dart`.

## Uploading

The iOS release (`fastlane ios release`, run by the Release workflow) attaches
the Maple art to the version it submits, through the App Store Connect API
(`fastlane/store_art.rb`), so it is reviewed and goes live with that version.
For every App Store listing language with both files (`header_maple_<locale>.png`
and `search_results_maple_<locale>.png`; en covers en-US and en-GB, Serbian has
no listing) it:

1. finds the image in the app's Asset Library by its reference name, the file
   name plus a hash of its content (`header_maple_ko.png 3f9a1c2b7d4e`), or
   uploads it under that name, so unchanged art is never uploaded twice;
2. replaces the header and search results art the version inherited from the
   live one, unless it already shows that image.

Changing art means committing new files and releasing a version: Apple's API
can't add art to a version that is already approved, or send library art to
review on its own (the website can: Asset Library, then Publish on the live
version). The step never stops a release; a failure is logged and the version
keeps its current art. Set `STORE_ART=never` to skip it. To see what it would
do on the version being edited, run `bundle exec fastlane ios store_art`
(`apply:true` places it) with the release's API key in the environment.
A language the same release adds to the App Store gets its art on the next one.
