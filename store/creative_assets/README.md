# App Store creative assets

Marketing art for the App Store's **Header and Search Results** slots (App
Store Connect → your app → Product Page Information → Header and Search
Results, or Asset Library), shown on iOS 27 and iPadOS 27. Rendered by
`tool/store_screenshots/generate.sh` from the app's own widgets: a headline
and subline beside the real gauge, over a harp seen up close (neck, tuning
pins and full-height strings, the lit A-flat string behind the gauge).

| File | Slot | Size |
|---|---|---|
| `header_<theme>_<locale>.png` | Header (21:9) | 3840 × 1646 |
| `search_results_<theme>_<locale>.png` | Search Results (3:2) | 3840 × 2560 |

Themes: `maple` (light, the default for new installs) and `walnut` (dark);
use one theme for both slots. Locales: one set per language in `copy.json`: `en`, `de`, `fr`, `it`, `es`,
`nl`, `pl`, `zh` (Simplified), `zh_TW` (Traditional), the languages Harpie is
actually installed in plus the app's own. No Russian. Upload each set to the
matching App Store localization; Polish needs a Polish localization in App
Store Connect first (there is no `store/listing/pl/` yet).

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
the whole gauge sit inside it and the render fails if any of them leaves it.
The harp strings around them are background and may be cropped.

## Regenerating

```bash
DEVICES=creative tool/store_screenshots/generate.sh en de fr it es nl pl zh zh_TW
```
```bash
python3 tool/store_screenshots/compare.py
```

The full `generate.sh` run renders these too. Layout: `_Banner`,
`_HarpField` and `_creatives()` in
`tool/store_screenshots/store_screenshots_test.dart`.

## Uploading

Upload by hand; the release workflow does not upload these. Harpie already
has an approved version, so no new version is needed: upload and submit them
in **Asset Library**, then, once approved, pick them on the live version's
Header and Search Results tab, check them with **Preview**, and **Publish**.
(Or attach them to your next version; they then go live with it.) An approved
asset is reused later without another review.
