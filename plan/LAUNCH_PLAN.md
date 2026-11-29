# Harpie — App Store & Play Store Launch Plan

> **Current state snapshot (2026-04-09)**
> - App name: "Harpie" — correctly set in `AndroidManifest.xml` (`android:label`) and `ios/Runner/Info.plist` (`CFBundleDisplayName`).
> - One branding inconsistency found: `CFBundleName` in `Info.plist` is still `harp_tuner` (the Dart package name). This is the name Xcode uses internally and must be fixed.
> - `pubspec.yaml` name field is `harp_tuner` — correct for a Dart package identifier; does not surface to users.
> - Icons: iOS has the full appiconset scaffold (16 PNGs) but they are the default Flutter blue grid icons. Android has `ic_launcher.png` in all five mipmap densities — also default Flutter icons.
> - No `PrivacyInfo.xcprivacy` file exists yet (required for App Store since May 2024).
> - No `flutter_launcher_icons` in `pubspec.yaml` yet.
> - `version: 1.0.4+4` — a clean 1.0.0 is preferable for a first public release; can be decided later.

---

## Open Questions — Decide Before Starting

| # | Question | Impact |
|---|----------|--------|
| Q1 | **Bundle ID (iOS) / Application ID (Android)?** Suggest `com.harpie.app` or `io.harpie.app`. Must be chosen before creating App Store Connect / Play Console records — cannot be changed after. | Blocks Phase 2 |
| Q2 | **Pricing model?** Free, free with tip jar (in-app purchase), or paid (e.g. $2.99)? | Affects store metadata, IAP entitlements, App Store Review guidelines compliance |
| Q3 | **Privacy policy URL?** Both stores require a public privacy policy URL before submission. Can use a simple hosted page (e.g. on the landing site). | Blocks Phase 2 |
| Q4 | **Apple Developer account enrolled?** ($99/yr). Is it individual or organisation? | Blocks Phase 2 |
| Q5 | **Google Play Developer account enrolled?** ($25 one-time). | Blocks Phase 2 |
| Q6 | **Reset version to 1.0.0+1 for launch?** Recommend yes — cleaner public debut. | Phase 1 housekeeping |
| Q7 | **Screenshots: real device or designed mockups?** Mockup frames (e.g. using Figma device frames) look more polished. Do we have design resources for this? | Phase 3 |
| Q8 | **Supported languages on the stores?** App ships 6 locales (en, de, fr, it, zh, zh_TW). Store listings can match these — localised metadata takes significant time. Start English-only and expand? | Phase 3 |
| Q9 | **Adaptive icon background color for Android?** The adaptive icon system needs a foreground layer + a background color/shape. Recommend the linen `#F5F0E8` background with the terracotta harp mark as foreground. | Phase 1 |
| Q10 | **App category?** iOS: Music. Android: Music & Audio. Any objection? | Phase 2 |

---

## Phase 1 — Icon, Branding & App Package Cleanup

**Goal:** Every branding touchpoint is consistent and production-quality before opening any store account.
**Effort estimate:** 1–2 days (icon design is the long pole).

### 1.1 Fix `CFBundleName` in Info.plist

**File:** `ios/Runner/Info.plist`
**Problem:** `CFBundleName` is `harp_tuner`. This is the internal bundle name Xcode uses; it should match the display name.

```xml
<!-- Change this: -->
<key>CFBundleName</key>
<string>harp_tuner</string>

<!-- To this: -->
<key>CFBundleName</key>
<string>Harpie</string>
```

### 1.2 Set Bundle ID / Application ID

**iOS — Xcode:**
1. Open `ios/Runner.xcworkspace` in Xcode.
2. Select the Runner target → General → Bundle Identifier.
3. Set to your chosen ID (e.g. `com.harpie.app`). Xcode writes this into `Runner.xcodeproj/project.pbxproj`.

**Android — `android/app/build.gradle`:**
```gradle
android {
    defaultConfig {
        applicationId "com.harpie.app"   // replace harp_tuner default
        ...
    }
}
```

### 1.3 App Icon Design Direction

The icon must read at 20×20 pt (notification tray) and look distinctive at 1024×1024. Follow the DESIGN.md aesthetic: Artisan Warmth, terracotta brand mark.

**Concept direction:**
- Background: warm linen cream (`#F5F0E8`) — the canonical app background
- Mark: a single stylised harp string column or tuning fork silhouette in terracotta (`#c84b2f`) with a subtle gradient endpoint at `#9e3420`
- No text in the icon — the name is shown by the OS beneath it
- No gradients on the background — flat cream reads better at small sizes
- No lens flare, glow rings, or 3D bevel effects (anti-patterns for 2026 flat icon conventions)
- The mark should be geometric-but-warm: think hand-drawn proportions at pixel-perfect precision
- White 1px inner shadow on the mark creates separation without dropping a shadow on the background

**Master file requirements:**
- Format: SVG or 1024×1024 px PNG, 32-bit RGBA, no rounded corners (the OS clips)
- iOS: no alpha channel (icons are always opaque on iOS)
- Android: provide a foreground layer (the mark, with padding ~10%) and a separate background layer (flat `#F5F0E8`), both 1024×1024, for the adaptive icon system

**Tools:** Figma, Sketch, or Adobe Illustrator. Export a single 1024×1024 PNG master.

### 1.4 Generate Icon Assets with `flutter_launcher_icons`

**Step 1 — Add to `pubspec.yaml`:**

```yaml
dev_dependencies:
  flutter_launcher_icons: ^0.14.1   # add under dev_dependencies

flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icon/icon.png"          # 1024x1024 master PNG
  adaptive_icon_foreground: "assets/icon/icon_foreground.png"   # Android adaptive foreground
  adaptive_icon_background: "#F5F0E8"         # Android adaptive background (linen)
  min_sdk_android: 21                          # matches your minSdkVersion
  web:
    generate: false
  windows:
    generate: false
  macos:
    generate: false
```

**Step 2 — Create asset directory and place master PNGs:**
```
assets/
  icon/
    icon.png              # 1024×1024 opaque master
    icon_foreground.png   # 1024×1024 foreground layer with alpha, ~10% safe-zone padding
```

**Step 3 — Run generation:**
```bash
../flutter/bin/flutter pub get
../flutter/bin/flutter pub run flutter_launcher_icons
```

This overwrites:
- `ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png` (all 16 sizes)
- `android/app/src/main/res/mipmap-*/ic_launcher.png`
- `android/app/src/main/res/mipmap-*/ic_launcher_round.png`
- `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` (adaptive icon XML)
- `android/app/src/main/res/drawable/ic_launcher_foreground.xml` (or PNG)

**Step 4 — Verify:**
```bash
../flutter/bin/flutter run   # on a real device, check the home screen icon
```

### 1.5 Android Adaptive Icon — Additional Detail

Android 8.0+ uses adaptive icons (foreground + background layers that the OS masks). The generated `mipmap-anydpi-v26/ic_launcher.xml` will reference the foreground and background. Ensure `android/app/src/main/res/drawable-v21/launch_background.xml` also matches the linen background for the splash screen.

**Splash / launch background check:**
- `android/app/src/main/res/drawable/launch_background.xml`
- `android/app/src/main/res/drawable-v21/launch_background.xml`
- Set the background item color to `#F5F0E8` in both files to match the app theme.

### 1.6 iOS Launch Screen

The launch screen storyboard is at `ios/Runner/Base.lproj/LaunchScreen.storyboard`. Verify the background color matches linen cream. If it is white (`#FFFFFF`), update it to `#F5F0E8` to avoid a flash on app open.

### 1.7 Version Number

Current: `1.0.4+4` in `pubspec.yaml`. Before the first public release, decide whether to reset to `1.0.0+1`. If you keep `1.0.4`, the App Store and Play Store will show "Version 1.0.4" to users on day one — which is fine but may invite "why is this 1.0.4?". Either is acceptable.

### 1.8 pubspec.yaml Description Cleanup

```yaml
# Current (surfaces on pub.dev searches, not stores):
description: "A beautiful harp tuner app for lever, pedal, and lap harps."

# Suggested (lap harp was removed):
description: "Harpie — a warm, accurate chromatic tuner for lever and pedal harps."
```

---

## Phase 2 — Store Setup & Compliance

**Goal:** Both store records created, all compliance requirements met before any build is submitted.
**Effort estimate:** 2–4 days (Apple compliance is the long pole).

### 2.1 iOS — App Store Connect Setup

#### 2.1.1 Signing & Provisioning

1. In Apple Developer portal (`developer.apple.com`):
   - Register your App ID: `com.harpie.app` (or chosen ID) — enable no special capabilities (no Push, no iCloud needed).
   - Create a **Distribution Certificate** (Apple Distribution) if you don't have one.
   - Create an **App Store Provisioning Profile** linked to the App ID.
2. In Xcode: Runner target → Signing & Capabilities → select your team, set provisioning profile to the Distribution profile for Release builds. Or use Automatic Signing (simplest for solo developer).

#### 2.1.2 Create App Record in App Store Connect

1. Go to `appstoreconnect.apple.com` → My Apps → "+" → New App.
2. Platform: iOS.
3. Name: **Harpie** (this is what appears on the App Store, up to 30 characters).
4. Primary Language: English (U.S.).
5. Bundle ID: select `com.harpie.app` from the dropdown (must already be registered in Developer portal).
6. SKU: a unique internal identifier, e.g. `harpie-ios-001`.

#### 2.1.3 App Store Metadata

All fields below are required before submitting for review.

| Field | Value / Notes |
|-------|---------------|
| Name | Harpie |
| Subtitle | Harp Tuner for Lever & Pedal | (max 30 chars) |
| Description | (see template below) |
| Keywords | harp tuner, chromatic tuner, lever harp, pedal harp, instrument tuner, pitch detector, celtic harp, music tuner | (max 100 chars total) |
| Support URL | your support page or GitHub issues URL |
| Marketing URL | landing page URL (optional but recommended) |
| Privacy Policy URL | **(required)** — your privacy policy page |
| Category | Primary: Music |
| Age Rating | 4+ (no objectionable content) |
| Price | Free (or your chosen price — see Q2) |

**App description template (1,000 char budget — can be up to 4,000):**

```
Harpie is a chromatic tuner built for the harp.

Pluck a string and the arc gauge shows instantly how sharp or flat you are — no numbers to decode, no music theory required. Designed for parents of young harpists, beginners, and Celtic / lever harp players.

Features:
• Arc gauge with smooth needle — reads pitch in real time
• Lever harp (19–40 strings) and pedal harp (47 strings) layouts
• Reference mode — tap any string to hear it and tune to it
• Calibration from 430 to 450 Hz
• Five themes: Linen, Milk, Blueprint, Void, Phosphor
• Supports ♭/♯ preference and octave display
• Available in English, Deutsch, Français, Italiano, 中文 (繁/簡)
```

#### 2.1.4 Screenshot Requirements

Apple requires screenshots for every device class you support. **Minimum required sets:**

| Device | Size (px) | Notes |
|--------|-----------|-------|
| iPhone 6.9" (iPhone 16 Pro Max) | 1320×2868 | **Required** (new as of 2024) |
| iPhone 6.5" (iPhone 14 Plus / 15 Plus) | 1284×2778 | Required |
| iPad Pro 13" (M4) | 2064×2752 | Required if you claim iPad support |

Optional but recommended:
- iPhone 5.5" (iPhone 8 Plus): 1242×2208 — older device users

**Count:** 3–10 screenshots per device class. First screenshot is the hero.
**Format:** PNG or JPEG, no alpha, sRGB.

**Screenshot content strategy:**
1. Hero: full-screen tuner gauge mid-session (needle slightly left of center, showing active tuning)
2. String list view: all strings visible, one highlighted in reference mode
3. Settings sheet: showing the theme picker row and A4 calibration
4. Split view or caption overlay: "Lever harp • 19–40 strings" and "Pedal harp • 47 strings"
5. Reference mode active: tone playing indicator, string glowing

Avoid: screenshots with real microphone audio data or personal information. Show the Linen (default) theme on the primary screenshots.

#### 2.1.5 App Preview Video (Optional but High-Impact)

A 15–30 second video of real tuning sessions converts significantly better than screenshots alone. Not required for submission, but recommended before the launch marketing push.

#### 2.1.6 Privacy Manifest — PrivacyInfo.xcprivacy (REQUIRED since May 2024)

Apple requires a `PrivacyInfo.xcprivacy` file for any app using APIs that access user data. Harpie uses the microphone (for pitch detection) and `UserDefaults` / `NSUserDefaults` (via Flutter's `shared_preferences`).

**Create the file at:** `ios/Runner/PrivacyInfo.xcprivacy`

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSPrivacyAccessedAPITypes</key>
    <array>
        <!-- NSUserDefaults — used by shared_preferences for settings persistence -->
        <dict>
            <key>NSPrivacyAccessedAPIType</key>
            <string>NSPrivacyAccessedAPICategoryUserDefaults</string>
            <key>NSPrivacyAccessedAPITypeReasons</key>
            <array>
                <string>CA92.1</string>
            </array>
        </dict>
    </array>
    <key>NSPrivacyCollectedDataTypes</key>
    <array>
        <!-- Audio data — processed on-device only, never transmitted -->
        <dict>
            <key>NSPrivacyCollectedDataType</key>
            <string>NSPrivacyCollectedDataTypeAudioData</string>
            <key>NSPrivacyCollectedDataTypeLinked</key>
            <false/>
            <key>NSPrivacyCollectedDataTypeTracking</key>
            <false/>
            <key>NSPrivacyCollectedDataTypePurposes</key>
            <array>
                <string>NSPrivacyCollectedDataTypePurposeAppFunctionality</string>
            </array>
        </dict>
    </array>
    <key>NSPrivacyTracking</key>
    <false/>
</dict>
</plist>
```

**Add to Xcode project:** In Xcode, drag `PrivacyInfo.xcprivacy` into the Runner target (make sure "Add to target: Runner" is checked). This is required — just adding the file to the filesystem without adding it to the Xcode project is insufficient.

#### 2.1.7 App Store Data Practice Questionnaire

In App Store Connect, under "App Privacy", you must complete the data practice survey. For Harpie:
- **Data Collected:** Audio (microphone) — processed on-device, not transmitted, not linked to user
- **Tracking:** No
- **Analytics / Crash Reporting:** No (unless you add Firebase or similar)

This will result in a clean "No data linked to you" privacy label.

#### 2.1.8 Build Upload

```bash
# Build the iOS release archive
../flutter/bin/flutter build ios --release

# Then in Xcode: Product → Archive → Distribute App → App Store Connect
# Or use xcrun altool / Transporter for command-line upload
```

---

### 2.2 Android — Google Play Console Setup

#### 2.2.1 Signing Keystore

**Generate a keystore (do this once, store securely — losing it means you can never update your app):**

```bash
keytool -genkey -v \
  -keystore ~/keys/harpie-release.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias harpie
```

Store `harpie-release.jks` outside the repository. Never commit it to git.

**Configure signing in `android/app/build.gradle`:**

```gradle
android {
    signingConfigs {
        release {
            storeFile file(System.getenv("HARPIE_KEYSTORE_PATH") ?: "../keys/harpie-release.jks")
            storePassword System.getenv("HARPIE_STORE_PASSWORD")
            keyAlias "harpie"
            keyPassword System.getenv("HARPIE_KEY_PASSWORD")
        }
    }
    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
    }
}
```

Use environment variables (or a local `key.properties` file added to `.gitignore`) to avoid hardcoding credentials.

#### 2.2.2 Create App in Google Play Console

1. Go to `play.google.com/console` → Create app.
2. App name: **Harpie**
3. Default language: English (United States)
4. App or game: App
5. Free or paid: (your decision per Q2)
6. Accept declarations.

#### 2.2.3 Play Store Metadata

| Field | Value |
|-------|-------|
| Short description | Chromatic tuner for lever and pedal harps | (max 80 chars) |
| Full description | (same content as App Store description, reformat for Play Store conventions) |
| App icon | 512×512 PNG (the same master, cropped to 512) |
| Feature graphic | 1024×500 PNG — hero banner shown on the store listing page |
| Phone screenshots | 2–8 screenshots, 16:9 or 9:16, min 320px per side |
| Tablet screenshots | 7" and 10" recommended |
| Category | Apps → Music & Audio |
| Tags | tuner, harp, instrument, chromatic, lever harp, pedal harp |
| Content rating | Conduct the IARC questionnaire (will result in "Everyone") |
| Privacy policy URL | **(required)** |
| Email address | Support contact |

#### 2.2.4 Target SDK and Permissions Review

Google Play requires targeting the current API level. Check `android/app/build.gradle`:

```gradle
android {
    compileSdk 35      // should be 35 for 2026
    defaultConfig {
        minSdk 21
        targetSdk 35
    }
}
```

**Permissions declared in `AndroidManifest.xml`:**
- `RECORD_AUDIO` — required for mic input, correct
- No other permissions needed — verify no `INTERNET`, `READ_CONTACTS`, or other sensitive permissions have crept in (they would trigger Play Store policy review)

**Permissions review for Play Console Data Safety section:**
- Microphone audio: collected, not shared, purpose = App functionality
- No location, no contacts, no advertising ID

#### 2.2.5 Build AAB (Android App Bundle)

Google Play now requires AAB format (`.aab`), not APK:

```bash
../flutter/bin/flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

Upload the `.aab` to Play Console → Production → Create new release.

#### 2.2.6 Play App Signing

Enroll in Google Play App Signing (mandatory for new apps). Play will re-sign your app with a Google-managed key. You upload the `.aab` signed with your keystore; Play handles distribution signing. Keep your upload keystore safe regardless.

---

## Phase 3 — Launch Preparation

**Goal:** Screenshots, store copy, privacy policy, and a staged rollout plan.
**Effort estimate:** 3–5 days.

### 3.1 Privacy Policy

Both stores require a publicly accessible privacy policy URL. The policy must cover:
- What data is collected (microphone audio — processed locally, not stored or transmitted)
- No personal data is collected or shared
- Settings are stored locally on device only
- Contact information

A simple one-page HTML document hosted at `https://harpie.app/privacy` (or wherever your landing site lives) is sufficient. There is no need for a cookie consent banner since no tracking is performed.

### 3.2 Screenshots Workflow

**Option A — Real device capture (faster, lower polish):**
1. Run on iPhone 16 Pro Max and an iPad Pro 13".
2. Use `xcrun simctl io booted screenshot screenshot.png` on Simulator, or capture directly.
3. Crop/resize to exact App Store dimensions.

**Option B — Designed mockup frames (recommended):**
1. Export key screens from the running app (Simulator).
2. Place inside device frame mockups in Figma (Apple provides official device frames at `developer.apple.com/design/resources/`).
3. Add a single-line caption below each frame (e.g. "Tune by ear, not by eye") in Instrument Serif italic — matching the landing page aesthetic.
4. Export at 2× resolution to meet pixel requirements.

**Recommended screenshot sequence (5 screens, all locales):**
1. Tuner active — lever harp mode, linen theme, needle slightly sharp
2. String list — reference mode, one string highlighted with tone playing indicator
3. Pedal harp layout — all 47 strings visible
4. Settings sheet — A4 calibration, string count row visible
5. Theme selection — Blueprint or Void theme to show range

### 3.3 Localised Store Listings (Optional for v1.0 Launch)

The app ships 6 locales. Localised App Store / Play Store listings (translated metadata) are optional for launch. Priority order if you do localise:
1. English (launch blocker — must exist)
2. German (`de`) — large iOS market share in Europe, translations already in app
3. French (`fr`)
4. Italian (`it`)
5. Traditional Chinese (`zh-TW`)
6. Simplified Chinese (`zh-Hans`)

### 3.4 App Store Review Prep

**Common rejection reasons to pre-empt:**
- Missing privacy policy URL → add before submission (Phase 2)
- Microphone permission string unclear → current string in `Info.plist` is good: "Harpie needs microphone access to detect pitch and help you tune your strings."
- `PrivacyInfo.xcprivacy` not included → add in Phase 2
- App crashes on launch → run `flutter analyze` and full test suite; test on a real device, not just Simulator
- Placeholder or "lorem ipsum" content → not applicable here
- App does not do what the description says → ensure reference mode works cleanly end-to-end

**Timeline expectation:** App Store review typically takes 24–72 hours for a first submission. Rejections add 24–72 hours per cycle. Plan for a 1-week buffer.

### 3.5 Google Play Review Prep

New apps on Google Play go through a review period of 3–7 days before appearing in search results. After approval, you can choose a staged rollout:
- 10% rollout → monitor crash rate (Firebase Crashlytics recommended) → expand to 50% → 100%

### 3.6 Launch Checklist

#### iOS Pre-Submission Checklist

- [ ] `CFBundleName` changed to `Harpie` in `Info.plist`
- [ ] Bundle ID set in Xcode and Developer Portal
- [ ] Distribution certificate and provisioning profile created
- [ ] `PrivacyInfo.xcprivacy` added to Runner target in Xcode
- [ ] App record created in App Store Connect
- [ ] All required metadata fields filled (name, subtitle, description, keywords, URLs)
- [ ] Privacy policy URL live and accessible
- [ ] Data practice survey completed in App Store Connect
- [ ] Screenshots uploaded for all required device sizes
- [ ] Age rating set to 4+
- [ ] Pricing set
- [ ] Build uploaded via Xcode Archive or Transporter
- [ ] Build selected in App Store Connect and associated with the submission
- [ ] `flutter analyze` passes with no errors
- [ ] Tested on real iPhone (not just Simulator) — mic permission flow, reference tone playback, settings persistence

#### Android Pre-Submission Checklist

- [ ] Application ID updated in `build.gradle`
- [ ] `targetSdk 35` set (or current Play Store minimum)
- [ ] Release keystore generated and stored securely (outside repo)
- [ ] Signing config in `build.gradle` pointing to keystore via env vars
- [ ] App record created in Play Console
- [ ] All store listing fields filled (short description, full description, feature graphic)
- [ ] Privacy policy URL live
- [ ] Content rating (IARC) questionnaire completed
- [ ] Data Safety section filled in Play Console
- [ ] Screenshots uploaded (phone + tablet)
- [ ] App Bundle (`.aab`) built and uploaded to Production track
- [ ] Google Play App Signing enrolled
- [ ] `flutter analyze` passes with no errors
- [ ] Tested on a real Android device — mic permission, audio routing (mic pause during tone playback)

---

## File Paths Reference

| File | Purpose |
|------|---------|
| `pubspec.yaml` | Add `flutter_launcher_icons`, update description |
| `assets/icon/icon.png` | 1024×1024 master icon (create this directory) |
| `assets/icon/icon_foreground.png` | Android adaptive icon foreground layer |
| `ios/Runner/Info.plist` | Fix `CFBundleName`, verify mic permission string |
| `ios/Runner/PrivacyInfo.xcprivacy` | Create — Apple privacy manifest |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/` | Overwritten by `flutter_launcher_icons` |
| `ios/Runner/Base.lproj/LaunchScreen.storyboard` | Verify launch background color is linen `#F5F0E8` |
| `android/app/src/main/AndroidManifest.xml` | Verify `android:label="Harpie"` (already correct) |
| `android/app/build.gradle` | Set `applicationId`, `targetSdk`, signing config |
| `android/app/src/main/res/mipmap-*/` | Overwritten by `flutter_launcher_icons` |
| `android/app/src/main/res/drawable/launch_background.xml` | Set splash background to `#F5F0E8` |
| `android/app/src/main/res/drawable-v21/launch_background.xml` | Same — night/v21 variant |

---

## Effort Summary

| Phase | Tasks | Estimated Effort |
|-------|-------|-----------------|
| Phase 1 | Icon design + generation, branding fixes, pubspec cleanup | 1–2 days (icon design dominates) |
| Phase 2 | Store account setup, compliance files, signing, metadata entry | 2–4 days |
| Phase 3 | Screenshots, privacy policy, staged rollout | 3–5 days |
| **Total** | | **6–11 days** (excluding Apple/Google review wait times) |

**Review buffer:** Add 1 week for App Store review cycles (plan for at least one rejection on a first submission). Google Play is typically faster at 3–7 days.

---

## Recommended Sequence

```
Week 1:
  Day 1-2:  Design the icon (blocking everything else — do this first)
  Day 2:    Fix CFBundleName, set Bundle/Application ID, run flutter_launcher_icons
  Day 3:    Create PrivacyInfo.xcprivacy, fix launch screen colors
  Day 3-4:  Create App Store Connect and Play Console records, fill metadata
  Day 4:    Write and publish privacy policy

Week 2:
  Day 5-6:  Produce screenshots (5 screens × 3 device sizes)
  Day 7:    Build + upload iOS archive to App Store Connect
  Day 7:    Build + upload Android .aab to Play Console
  Day 7:    Submit both for review

Week 3:
  Day 8-14: Review waiting period — fix any rejection issues
  Day 14+:  Staged rollout — 10% → 50% → 100%
```
