# Store screenshots

Rendered from the real `TunerScreen` by `tool/store_screenshots/generate.sh`,
as a new install sees it since 2.0.0: the Tuner (device) layout.
All images are opaque RGB PNGs at the exact pixel sizes the stores accept.

| Folder | Store slot | Size |
|---|---|---|
| `ios_iphone_6.9/` | App Store Connect → iPhone 6.9" display | 1320 × 2868 |
| `ios_iphone_6.5/` | App Store Connect → iPhone 6.5" display | 1284 × 2778 |
| `ios_ipad_13/` | App Store Connect → iPad 13" display | 2064 × 2752 |
| `android_phone/` | Play Console → Phone screenshots | 1080 × 1920 |

Each folder has one subfolder per locale (`en`, `fr`, `zh_TW`), with six scenes in
upload order:

1. `01_maple_in_tune`: Maple, lever harp, A♭ in tune
2. `02_mahogany_flat`: Mahogany, E♭ reading flat
3. `03_cobalt_sharp`: Cobalt (plastic case, amber screen), C reading sharp
4. `04_maple_themes`: settings sheet with the theme picker
5. `05_linen_no_instrument`: Linen, no instrument (chromatic tuner), F♯ in tune
6. `06_blueprint_pedal_in_tune`: Blueprint, pedal harp, E♭ in tune

## Regenerating

```bash
pip install pillow                        # once
tool/store_screenshots/generate.sh        # en + fr + zh_TW, all devices
tool/store_screenshots/generate.sh de it zh      # other app locales
DEVICES=android_phone tool/store_screenshots/generate.sh en
```

Scenes, devices and status bars are defined in
`tool/store_screenshots/store_screenshots_test.dart`.

Then keep only the screenshots that really changed:

```bash
python3 tool/store_screenshots/compare.py
```

## Upload

The Release workflow uploads these when `store/screenshots/` changed since the
last release tag (see `RELEASING.md`): `android_phone/` to Play's phone
screenshots, the three `ios_*` folders to the App Store's matching sizes. A
language is uploaded only if its store listing exists and every device folder
has screenshots for it.
