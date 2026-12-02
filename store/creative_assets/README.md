# App Store creative assets

Art for the App Store's **Header and Search Results** slots (App Store Connect →
your app → Product Page Information → Header and Search Results), shown on
iOS 27 and iPadOS 27. Rendered from the app's own widgets (page wood, gauge,
harp neck and strings) by `tool/store_screenshots/generate.sh`.

| File | Slot | Size |
|---|---|---|
| `header_maple.png`, `header_walnut.png` | Header (21:9) | 3840 × 1646 |
| `search_results_maple.png`, `search_results_walnut.png` | Search Results (3:2) | 3840 × 2560 |

Two themes to choose from: Maple (light, the default for new installs) and
Walnut (dark). Use one theme for both slots.

The gauge sits in the middle, which every crop of the header keeps; the
strings run edge to edge and may be cropped. Nothing in the art is
translated, so one set serves every language.

## Regenerating

```bash
DEVICES=creative tool/store_screenshots/generate.sh en
```
```bash
python3 tool/store_screenshots/compare.py
```

The full `generate.sh` run (English included) renders these as well. The
layout lives in `_Banner` / `_creatives()` in
`tool/store_screenshots/store_screenshots_test.dart`.

## Uploading

Upload by hand, once: the release workflow does not upload these. An approved
asset stays in App Store Connect's Asset Library and can be reused in either
slot without another review. It goes live with the next approved version.
Upload it again only when the art changes.
