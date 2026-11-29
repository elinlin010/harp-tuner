# Handoff: Wood & Gold harp themes (harp-tuner)

Repo: `elinlin010/harp-tuner` (Flutter). Target files: `lib/theme/app_theme.dart`, `lib/theme/theme_provider.dart`, `lib/widgets/tuner_gauge.dart`, `lib/widgets/string_visualizer.dart`, `lib/widgets/mode_toggle.dart`, `lib/widgets/settings_display.dart`, `lib/screens/tuner_screen.dart` (`_SettingsSheet`, `_ListenButton`, `_ThemePickerRow`, `_ThemeSwatch`, `_SheetSwitchRow`).

## Overview
This handoff adds four **wood themes** inspired by concert harps (wood body, gold hardware): **Maple** and **Spruce** (light), **Mahogany** and **Walnut** (dark). They sit **first** in the theme picker, and **Maple is the new default theme**. The existing themes (Linen, Milk, Blueprint, Void) stay, and also get the harp detailing: a framed gauge and a harp-neck rail with tuning pins above the string visualizer.

## About the design files
The HTML files in this folder are **design references**: prototypes that show the intended look and behaviour. They are not code to ship. Recreate them in the existing Flutter app using its patterns (`TunerThemeData`, `CustomPainter`, `AnimatedContainer`, and so on). Open `Harp Tuner Prototype.dc.html` in a browser to try it:
- Tap **Settings** to open the sheet and switch themes.
- Toggle **Dark mode** to jump to the paired theme.
- Tap **Start** to simulate a string drifting in and out of tune.

## Fidelity
**High-fidelity** for colours, the wood and gold treatments, and theme behaviour. Layout, spacing and gauge geometry are unchanged from the current app (the prototype mirrors the existing Dart code), so change only the styling described below.

---

## 1. Theme model changes (`TunerThemeData`)
Add these fields. Suggested names:

| Field | Type | Purpose |
|---|---|---|
| `isWood` | bool | Turns on the wood-grain surfaces and gold treatments |
| `pageDecoration` | BoxDecoration / painter | Scaffold background (wood grain on wood themes, flat `bg` otherwise) |
| `gold` | Color | Gold accent: triangles, frame lines, borders |
| `gaugeBorder` | Color + width | Outer frame of the gauge card |
| `gaugeInnerLine` | Color | 1px inner frame line, inset 7px |
| `neckColors` | List<Color> (top→bottom gradient) | Harp neck rail above the strings |
| `neckEdge` | Color(s) | 1px top and bottom inset lines on the neck |
| `pinGradient` | Gradient | Tuning pin fill (gold or silver) |
| `tuneGreen` | Color | Needle and in-tune circle colour on wood themes |

The "in tune" colour (`inTune`) on wood themes is gold. It is used for the mode-toggle tab, toggles, the selected swatch and the in-tune zone on the arc. **The needle and the in-tune note circle are green** (`tuneGreen`), so the tuner still reads as "correct" at a glance.

### Theme order, default and pairing
```
light: [maple, spruce, linen, milk]
dark:  [mahogany, walnut, blueprint, void]
default (first launch): maple
dark-mode toggle pairs: maple↔mahogany, spruce↔walnut, linen↔blueprint, milk↔void
```
`toggleDarkMode()` currently jumps to the first theme of the other brightness. Replace that with the explicit pair map above. `ThemeNotifier.build()` should return `maple`.

---

## 2. Colour tokens

### Wood themes
Grain = the colours below with a wood-grain overlay (see §3).

**Maple** (light)
- page: gradient `#F4E6C8 → #EAD6AE` (top → bottom) + light grain
- card / sheet: `#FCF5E4` + light grain; card border 1px `#B8892E`
- chip (toggle / settings pills): `#F6EAD0`, border 1px `#B8892E`
- gauge card: gradient `#FCF3DF → #F2E3C2` + light grain; border 2px `#B8892E`; inner line 1px `rgba(160,115,35,0.55)`
- gauge shadow: `0 10 24 rgba(90,50,15,0.25)`
- textPrimary `#2B1709`, textSecondary `#5E4020`, textDim `#9C7E56`, divider `#D8BE88`
- ticks `#6B4A14`, arc `#8A6420` (stroke 2.5), in-tune zone `rgba(200,150,50,0.7)`, triangles `#9A7228`
- inTune (UI accent) `#A87B22`, sharp `#A8322A`, flat `#2F5A8C`, tuneGreen `#3F7A4E`
- strings: C `#B3261E`, F `#1E1A18`, others `#7E5A2E`
- neck: gradient `#D4AE72 → #B08548` + light grain, 14px tall; edges: bottom `#9A7228`, top `#F2D98A`; shadow `0 3 6 rgba(90,55,20,0.3)`

**Spruce** (light)
- As Maple, except:
  - page `#E8CD9A → #DDBC84`
  - card `#F7E9CC`
  - chip `#F3E2C0`
  - gauge `#F6E7C8 → #EDD7AC`
  - textSecondary `#5E3F20`, textDim `#9A7A52`, divider `#C9A15A`
  - neck `#8A5A2E → #5E3818` with dark grain, edges `#D4AF5A` (top and bottom)

**Mahogany** (dark)
- page: gradient `#4A1E14 → #2C110A` + dark grain
- card / sheet `#4A2217` + dark grain, border 1px `#B08236`
- chip `#4A2217`, border 1px `#A87A30`
- gauge: radial gradient (centre 50%/30%) `#5C2A1A → #32140C` + dark grain; border 2px `#C9A04A`; inner line `rgba(212,175,90,0.45)`; shadow `0 12 30 rgba(0,0,0,0.5)` + inner shadow `inset 0 0 24 rgba(0,0,0,0.4)`
- textPrimary `#F8E6CE`, textSecondary `#E2BD98`, textDim `#A07458`, divider `#7A3A26`
- ticks and arc `#E6C66E` (arc 2.5), zone `rgba(242,217,138,0.75)`, triangles `#E6C66E`
- inTune `#E0BA5A`, sharp `#F29274`, flat `#92B6E8`, tuneGreen `#7CC08A`
- strings: C `#F06A52`, F `#9AB6DC`, others `#F2D8AA`
- neck `#7A3520 → #4A1C10` + dark grain, edges `#E6C66E`, shadow `0 3 6 rgba(0,0,0,0.5)`

**Walnut** (dark)
- As Mahogany, except:
  - page `#3A2414 → #24160C`
  - card and chip `#3A2618`, borders `#9A7228`
  - gauge radial `#4A2F1A → #2A190D`
  - textPrimary `#F5E6C6`, textSecondary `#D6BB8A`, textDim `#8E7250`, divider `#6A4A28`
  - sharp `#E57A60`, flat `#86AEDF`
  - strings: C `#E8604A`, F `#8AA8D0`, others `#EBD3A4`
  - neck `#6A4122 → #3E2410`

### Existing themes (Linen, Milk, Blueprint, Void)
Keep every existing colour. Add only:
- gauge card border: 2px `surfaceRim`; inner line 1px `surfaceRim` at 60% alpha, inset 7px (radius 22). Shadow: light `0 10 24 rgba(40,30,15,0.10)`, dark `0 12 30 rgba(0,0,0,0.45)`.
- neck rail: 14px, vertical gradient `surfaceHi → surfaceRim`. Top edge: white at 60% alpha (light themes) or 14% (dark themes). Bottom edge: `textSecondary` at 33% alpha. Shadow `0 3 6` black at 15% (light) or 50% (dark). **No green lines.**
- tuning pins: silver gradient (see §3).
- in-tune note circle, needle and swatch dots: unchanged (`inTune`).

---

## 3. Materials

**Gold gradient** (tuning pins, the active mode tab, the Stop button, and toggle thumbs on wood themes). Angle 135°:
`#8A6420 0%, #E6C66E 32%, #B8892E 52%, #F2D98A 74%, #9A7228 100%`

**Silver gradient** (pins on non-wood themes). Angle 135°:
`#7E7E7E 0%, #F2F2F2 35%, #A6A6A6 55%, #E4E4E4 78%, #8A8A8A 100%`

**Wood grain.** Three stacked repeating stripes, near-vertical (about 89–91°), over the base colour. Light variant:
- 1px stripes of `rgba(90,50,15,0.07)`, every 6px, at 91°
- 2px stripes of `rgba(255,255,255,0.18)`, every 13px, at 89.3°
- 3px stripes of `rgba(110,60,20,0.06)`, every 29px, at 90.6°

Dark variant: `rgba(0,0,0,0.22)`, `rgba(255,210,150,0.05)` and `rgba(0,0,0,0.18)`, same widths and spacing.

In Flutter, draw this with a small `CustomPainter`, or ship a subtle tileable wood PNG per theme (roughly 256×256 at 2×, repeated) if the painter costs too much performance.

---

## 4. Component changes

### Tuner gauge (`tuner_gauge.dart`)
- Geometry is **unchanged**: sweep 1.4 rad, chord inset 100, `cy = r + 30`, ticks every 1¢ (short), 5¢ (medium) and 10¢ (major).
- Card: radius 28, filled with `gaugeDecoration`, a 2px outer border, and a 1px inner line inset 7px (radius 22), drawn as an overlay.
- Arc stroke is 2.5 on wood themes (1.5 on the others). Ticks, arc and triangles use the colours in §2.
- Needle and anchor dot in tune: `tuneGreen` on wood themes, `inTune` otherwise. Flat and sharp use `flat` / `sharp`.
- **In-tune note circle (wood themes):**
  - 160×160, radial gradient centred at 35%/30%: `#7FB07A → #3F7A4E (60%) → #265238`
  - **no border**
  - shadows `0 0 16 5 rgba(70,140,85,0.4)` and `0 0 32 10 rgba(80,150,90,0.2)`, plus inset `0 2 4 rgba(255,255,255,0.25)`
  - note text `#FFF4DA`
- Other themes keep the current circle: `inTune` at 55% alpha, white text.
- ⚠️ Don't animate the circle's border between states (it caused a dark ring ghost when the circle faded out). Use no border at all, and animate only the colour and shadow.
- Note font: **Outfit w300**, 112 (letter) and 48 (accidental). The serif options were rejected.
- ♭/♯ bulbs: the inactive border is `gold` at 60% alpha on wood themes and `surfaceRim` at 60% otherwise. The active state is unchanged.

### String visualizer (`string_visualizer.dart`)
- Behind the strings, add a full-width **neck rail**: 14px tall, positioned 12px from the top of the 116px row.
- Each string gets a 9px **tuning pin** circle at y≈9px, with shadow `0 1 2 rgba(0,0,0,0.5)`. The string starts 3px under the pin, is 70px long, and has radius 3.
- Inactive string width is now **3px** for all themes (active stays 4px). The glow and label rules are unchanged.

### Mode toggle, settings pills, top settings cards
- Wood themes: the active tab has a gold gradient fill, a 0.5px `#F2D98A` border, and `#2B1709` text/icon. Container fill `chip`, border 1px gold.
- Settings cards: `card` fill (grain), 1px gold border, shadow `0 3 10 rgba(90,50,15,0.18)`.

### Listen button
- Listening on wood themes: gold gradient fill, 1px `#F2D98A` border, shadow `0 6 18 rgba(120,80,20,0.4)`, text and icon `#2B1709`.
- Idle on wood themes: `card` fill, 1.5px `#B8892E` border, `textSecondary` text.

### Settings sheet
- Wood themes:
  - background `card` (grain)
  - 1.5px top border in `gold` (`#9A7228` light / `#E6C66E` dark)
  - drag handle `gold` at 70% alpha
  - dividers use the theme's divider colour
- Toggles on wood themes: track `inTune` at 25% alpha, border `inTune` at 55% alpha, thumb **gold gradient**.

### Theme picker (`_ThemePickerRow` / `_ThemeSwatch`)
- Shows four swatches per brightness, in the order from §1. The 56px circles are 16px apart.
- **Wood swatch:** circle filled with the theme's page material (grain), 1.5px border `#B8892E` at 60% alpha, 16px **gold-gradient dot** in the centre.
- **Selected swatch:** 2.5px border in the current `inTune` + glow `0 0 10 1` `inTune` at 35% alpha + check icon. Check colour: `#5E3F20` on light wood, `#F6DE92` on dark wood, `inTune` on the other themes.
- Label: 13px, `inTune` and w600 when selected, `textSecondary` otherwise.

---

## 5. Interactions and state
- Theme selection persists through `SharedPreferences` (existing `theme_id` key). The new ids are `maple`, `spruce`, `mahogany`, `walnut`.
- The dark-mode toggle switches to the paired theme (§1).
- Transitions: keep the existing 200–300ms `AnimatedContainer` durations. Theme switches can crossfade the scaffold background over 300ms.
- Respect `MediaQuery.disableAnimations`, as the current code does.

## 6. Assets and fonts
- Fonts: Outfit (already used through google_fonts). No new fonts.
- Icons: Material Rounded (already in the app).
- No images are required, unless you choose a wood PNG texture instead of the painter (§3).

## Files
- `Harp Tuner Prototype.dc.html`: the **final** interactive reference (all eight themes, settings sheet, simulated tuning).
- `Harp Tuner Wood & Gold.dc.html`: the exploration canvas. Only turn 3 (Maple and Mahogany) and turn 2 (the settings sheet) reflect decisions that are still current. The final in-tune circle, needle colour, theme order and non-wood detailing are in the prototype only.
