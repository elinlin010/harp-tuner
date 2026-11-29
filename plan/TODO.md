# Harpie ASO — TODO

## Decisions needed (blocking, from user)
- [ ] **Confirm public app name** — metadata assumes "Harpie" (bundle is `com.career010.harpie`).
- [ ] **Confirm pricing** — free / paid / freemium. The "own the category" strategy assumes **free**.

## Next step (immediate)
- [ ] **Cross-check store copy vs. in-app ARB terminology.** Verify the localized store listings (`ASO-LOCALIZED.md`) use the same words the app UI uses for "lever / pedal / cents / A4" in each locale (`lib/l10n/app_de.arb`, `app_fr.arb`, `app_it.arb`, `app_zh.arb`, `app_zh_TW.arb`). Flag and fix any mismatch so store ≠ app wording doesn't confuse users.

## Visual assets (highest ASO leverage)
- [ ] Design app icon that reads as **a harp** at 60px (not a generic tuning fork/needle). Use terracotta #C4462B.
- [ ] Produce 5 captioned screenshots per device class (captions in `ASO-AUDIT.md` §5).
- [ ] iPhone 6.7" + 6.5" + iPad sizes (Apple); phone + 7"/10" tablet (Play).
- [ ] (Optional, later) 15s app preview video: pluck string → needle settles → light turns green.

## Compliance / submission prep
- [ ] Add `PrivacyInfo.xcprivacy` to the Xcode Runner target (file-on-disk is not enough).
- [ ] Mic usage string: "Harpie uses the microphone to detect the pitch of your harp strings."
- [ ] Google Play Data Safety form: mic audio processed on-device, not stored/transmitted.
- [ ] Age rating 4+ / Everyone.
- [ ] (Reminder) Apple Developer enrollment — Phase 2 launch blocker per project memory.

## Post-launch (first 2 weeks)
- [ ] Reply to every review within 24–48h (strong early ranking signal).
- [ ] Prompt for rating after a successful tuning session (not on launch).
- [ ] Ship a small update in week 2 (signals active development).
- [ ] Track keyword rank for `harp tuner` daily; expect top 3 quickly.
- [ ] Run store-listing A/B tests (icon, SS1 caption, subtitle) one variable at a time — see `ASO-AUDIT.md` §6.

## Reference
- `plan/ASO-AUDIT.md` — full audit + English listing pack
- `plan/ASO-LOCALIZED.md` — 6-language listing pack
- `plan/session.md` — session summary
