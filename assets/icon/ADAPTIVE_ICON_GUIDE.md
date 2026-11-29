# Android Adaptive Icon Implementation Guide

## 📱 What are Adaptive Icons?

Adaptive icons were introduced in Android 8.0 (API level 26). They consist of two separate layers:
- **Foreground layer**: Your icon design (transparent PNG)
- **Background layer**: Solid color or gradient

The system combines these layers and applies the device manufacturer's preferred shape (circle, squircle, rounded square, etc.).

## 📦 Files Included

### xxxhdpi (432×432) - Highest Quality
- `android_adaptive_foreground_432.png`
- `android_adaptive_background_432.png`

### xxhdpi (324×324)
- `android_adaptive_foreground_324_xxhdpi.png`
- `android_adaptive_background_324_xxhdpi.png`

### xhdpi (216×216)
- `android_adaptive_foreground_216_xhdpi.png`
- `android_adaptive_background_216_xhdpi.png`

### hdpi (162×162)
- `android_adaptive_foreground_162_hdpi.png`
- `android_adaptive_background_162_hdpi.png`

### mdpi (108×108)
- `android_adaptive_foreground_108_mdpi.png`
- `android_adaptive_background_108_mdpi.png`

## 🛠️ Implementation in Android Studio

### Method 1: Using Android Studio's Asset Studio (Recommended)

1. **Right-click** on `res` folder → **New** → **Image Asset**
2. Select **"Launcher Icons (Adaptive and Legacy)"**
3. Choose **"Image"** as asset type
4. For **Foreground Layer**:
   - Browse to `android_adaptive_foreground_432.png`
   - Adjust scaling if needed (usually 100% is good)
5. For **Background Layer**:
   - Choose "Color" 
   - Enter: `#BE4333` (your app's coral/red color)
6. Click **Next** → **Finish**

### Method 2: Manual Implementation

#### Step 1: Create drawable resources

Place files in appropriate folders:

```
res/
├── mipmap-mdpi/
│   ├── ic_launcher_foreground.png  (108×108)
│   └── ic_launcher_background.png  (108×108)
├── mipmap-hdpi/
│   ├── ic_launcher_foreground.png  (162×162)
│   └── ic_launcher_background.png  (162×162)
├── mipmap-xhdpi/
│   ├── ic_launcher_foreground.png  (216×216)
│   └── ic_launcher_background.png  (216×216)
├── mipmap-xxhdpi/
│   ├── ic_launcher_foreground.png  (324×324)
│   └── ic_launcher_background.png  (324×324)
└── mipmap-xxxhdpi/
    ├── ic_launcher_foreground.png  (432×432)
    └── ic_launcher_background.png  (432×432)
```

#### Step 2: Create adaptive icon XML

Create `res/mipmap-anydpi-v26/ic_launcher.xml`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
```

Create the same for round icon (`ic_launcher_round.xml`):

```xml
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
```

#### Step 3: Update AndroidManifest.xml

Make sure your application tag references the icon:

```xml
<application
    android:icon="@mipmap/ic_launcher"
    android:roundIcon="@mipmap/ic_launcher_round"
    ...>
```

## 📐 Safe Zone Guidelines

Adaptive icons use a 108×108 dp grid:
- **Total canvas**: 108×108 dp
- **Safe zone**: Center 72×72 dp (66.67%)
- **Icon should fit within**: 66dp diameter circle for best results

Your icon has been designed to fit comfortably within these constraints.

## 🎨 Background Color

Your adaptive icon uses:
- **Color**: `#BE4333` (RGB: 190, 67, 51)
- **Description**: Coral/Red tone matching your original design

You can change this in Android Studio or by editing the background layer files.

## ✅ Testing Your Adaptive Icon

### In Android Studio:
1. Build and run your app
2. Check the home screen launcher icon
3. Long-press the icon to see the shape clearly

### Test on Different Devices:
- **Pixel devices**: Use circular icons
- **Samsung devices**: Use squircle shape
- **Other manufacturers**: May use different shapes

### Preview Tool:
Check `ADAPTIVE_ICON_DEMO.png` to see how your icon appears in different shapes.

## 🔄 Alternative: Using Solid Color Background

If you prefer to use a solid color instead of the PNG background:

1. Create `res/values/colors.xml`:
```xml
<resources>
    <color name="ic_launcher_background">#BE4333</color>
</resources>
```

2. Update your adaptive icon XML:
```xml
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
```

This uses less storage space than PNG backgrounds.

## 📱 Backward Compatibility

For devices running Android 7.1 and earlier, you still need legacy launcher icons:
- These are the standard PNG icons (e.g., `android_192.png`)
- Place them in the appropriate `mipmap-*` folders
- They will be used automatically on older devices

## 🎯 Quick Implementation Checklist

- [ ] Copy all foreground PNG files to corresponding `mipmap-*/ic_launcher_foreground.png`
- [ ] Copy all background PNG files to corresponding `mipmap-*/ic_launcher_background.png`
- [ ] Create `res/mipmap-anydpi-v26/ic_launcher.xml`
- [ ] Create `res/mipmap-anydpi-v26/ic_launcher_round.xml`
- [ ] Update `AndroidManifest.xml` with icon references
- [ ] Build and test on multiple devices/shapes
- [ ] Verify icon looks good at small sizes

## 💡 Tips

1. **Keep it simple**: Adaptive icons work best with simple, recognizable designs
2. **Avoid text**: Small text may not be readable at smaller sizes
3. **Test thoroughly**: Check on devices with different icon shapes
4. **Consider animation**: You can add subtle animations to adaptive icons
5. **Monochrome icon**: Consider adding a monochrome version for themed icons (Android 13+)

## 🆘 Troubleshooting

**Icon appears cut off:**
- Check that your icon fits within the 72×72 dp safe zone
- Reduce the size of your foreground layer

**Background color doesn't match:**
- Verify you're using `#BE4333` (RGB: 190, 67, 51)
- Check the background layer is being applied correctly

**Icon looks different on different devices:**
- This is normal! Different manufacturers use different shapes
- Ensure your design works well in all shape variants

---

For questions or issues, refer to the [Android Adaptive Icons documentation](https://developer.android.com/develop/ui/views/launch/icon_design_adaptive).
