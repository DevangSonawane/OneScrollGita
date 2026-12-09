# Publishing One Scroll Gita on Google Play

Package name: `com.onescrollgita.app` (permanent once uploaded).
Version: 1.0.0 (build 1), set in `pubspec.yaml` as `version: 1.0.0+1`.
Raise the build number (`+2`, `+3` …) for every upload.

## 1. Create your upload key (once; keep it safe forever)

```bash
keytool -genkey -v -keystore ~/onescrollgita-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties` (it is git-ignored):

```
storePassword=<the password you chose>
keyPassword=<the password you chose>
keyAlias=upload
storeFile=/Users/<you>/onescrollgita-upload.jks
```

Back up the `.jks` file and the passwords. If you lose them, you can only
recover through Play App Signing support.

## 2. Build the bundle

```bash
flutter build appbundle --release
```

Upload `build/app/outputs/bundle/release/app-release.aab`. Without
`key.properties` the bundle is signed with the debug key and Play rejects it.

## 3. Play Console answers

- **App or game:** App. **Free or paid:** Free.
- **Category:** Books & Reference.
- **Ads:** No ads.
- **Privacy policy:** host `store/privacy-policy.html` (GitHub Pages, Google
  Sites or your website), fill in your email, paste the URL.
- **Data safety:** "No data collected" and "No data shared". The app has no
  INTERNET permission, no accounts and no analytics. Data is not encrypted in
  transit because nothing is transmitted.
- **Content rating questionnaire:** Reference / education. No violence,
  sexual content, gambling, user interaction or data sharing. Religious text
  only. Expected rating: Everyone / 3+.
- **Target audience:** 13 and over (avoids the extra Families policy
  requirements; the app is still fine for all ages).
- **News app:** No. **Government app:** No. **Financial features:** None.
- **Health:** None.
- **Permissions in the bundle:** only Google Play's install-referrer
  permission (used to open a shared verse after install).

## 4. Copyright

The English scripture text is from vedabase.io and the Hindi from vedabase.cc (Śrīla Prabhupāda's books; rights held
by The Bhaktivedanta Book Trust). Keep your written permission ready: Play can
ask for proof that you may publish it. The app credits the source in Profile →
Credits and in About.

## 5. Testing track

New personal developer accounts must run a closed test with at least 12
testers for 14 days before applying for production. Start with Internal
testing, install on a real Android phone, then Closed testing.

## 6. Shared links

A shared verse link is the Play Store page with the verse as the install
referrer:
`https://play.google.com/store/apps/details?id=com.onescrollgita.app&referrer=verse%3Dbg-02-047`

- Not installed: Play opens the install page; after install, the first
  launch opens that verse.
- Installed: Play shows "Open", which opens the app (at Home, not the verse;
  opening the exact verse needs a website domain with app links, see
  docs/sharing.md).

## Release 1.2.0 (11), 2026-11-21 (in progress)

- Bundle: `flutter build appbundle --release --build-name=1.2.0 --build-number=12 --dart-define-from-file=auth.env.json`
  (production was 10 / 1.1.0; pubspec stays on the iOS number). Signed with the upload key.
- Shravan subscriptions created and active: `shravan_yearly` (base plan `yearly`, ₹2,000)
  and `shravan_monthly` (base plan `monthly`, ₹500). Play allows the exact prices; the App
  Store uses ₹1,999 / ₹499.
- Target audience stays all ages (owner, 2026-11-21), so the Families policy applies.
- Data safety: draft saved with "collects data: yes", encrypted in transit, OAuth accounts.
  Blocked on a delete-account web page (Play requires the URL) and an updated privacy policy.
- The 80 MB bundle must be uploaded by hand (browser automation limit is 10 MB).
- Release notes draft (reviewed: false): "Listen to the Gita with the new Shravan audio plan:
  shlokas recited verse by verse and every chapter narrated. Optional sign-in with Google keeps
  your purchases safe. Reading stays free."
- Build 11 was blocked by Play: the portrait lock implied a required
  `android.hardware.screen.portrait`. The manifest now declares it with
  `required="false"`; rebuilt as 12. Remove bundle 11 from the draft and upload 12.

## Release 1.2.1 (13), 2026-11-29: monthly and yearly plans

- All four plans are ₹79 / month and ₹499 / year (India set by hand; Play rounds to ₹80 / ₹500).
  New subscription `sadhak_monthly` (base plan `monthly`). `sadhak_lifetime` purchase option deactivated.
- in_app_review needs `android.builtInKotlin=false` with the Kotlin plugin applied in app/build.gradle.kts (AGP 9).
- Bundle: `flutter build appbundle --release --build-name=1.2.1 --build-number=13 --dart-define-from-file=auth.env.json`.
  Too large for browser automation; owner uploads it to the draft production release.
- Owner uploaded the bundle. Release notes (en-GB, hi-IN; reviewed: false) added, 100% rollout, sent for
  review 2026-11-29 14:2x IST. This restarted the 28 Nov store-listing review (owner chose to restart);
  listing and release are now reviewed together. Managed publishing is off, so it goes live on approval.
- 2026-12-01: 1.2.1 (13) rejected, "Families Policy Requirements: App stability" (crashed in review, no
  stack trace or pre-launch report). Only crash evidence: vitals native crashes in vulkan.adreno.so
  (vkDestroyFramebuffer) from libflutter, i.e. the Flutter GPU (preview) glass path. Fix in 1.2.2 (14):
  Flutter GPU meta-data removed from the Android manifest; Android always uses frosted glass and skips
  LiquidGlass.precache (lib/core/design/glass.dart `fullGlassSupported`). iOS unchanged.
  Bundle: `flutter build appbundle --release --build-name=1.2.2 --build-number=14 --dart-define-from-file=auth.env.json`.
  Owner uploaded the bundle; release notes copied from 1.2.1 (never shipped), 100% rollout. Sent for review
  2026-12-01 ~12:10 IST together with the 28 Nov store-listing changes (17 changes in all).
- 2026-12-01 (evening): 1.2.2 (14) also rejected, "Families Policy Requirements: App stability" (no stack trace, no
  pre-launch report). Two release-only problems found on a OnePlus (Adreno, Android 16):
  1. Impeller still ran on Vulkan (vitals: 1.1.0 SIGSEGV in vulkan.adreno.so vkDestroyFramebuffer, without Flutter GPU).
     `ImpellerBackend=opengles` is ignored in release builds (engine flutter_main.cc, debug/profile only), so the
     manifest now sets `io.flutter.embedding.android.EnableImpeller=false` (Skia on OpenGL ES). Flutter logs an
     "Impeller opt-out deprecated" warning; revisit when upgrading Flutter.
  2. Resource shrinking removed audio_service's notification icons (looked up by name), so on Android 13+ every
     playback update threw "You must specify an icon resource id to build a CustomAction": no media notification,
     no foreground service, background audio muted. `res/raw/keep.xml` now keeps `@drawable/audio_service_*`.
  Verified on device: Skia renderer, media notification and foreground service while playing in the background,
  no crashes across tabs, background/foreground and screen off/on.
  Bundle: `flutter build appbundle --release --build-name=1.2.3 --build-number=15 --dart-define-from-file=auth.env.json`.
  Owner uploaded the bundle; release notes copied from 14 (1.2.2), 100% rollout. Sent for review 2026-12-01 ~22:40 IST
  with the 28 Nov store-listing changes (17 changes in all). Managed publishing is off, so it goes live on approval.
- 2026-12-04: 1.2.3 (15) rejected again, "Families Policy Requirements: App stability" (email names version code 15;
  no stack trace, nothing in vitals, no pre-launch report).
- 2026-12-05: fresh-install review run on the OnePlus, as a phone and as a 2560x1600 landscape tablet (adb wm size/density,
  reset afterwards). Found: the sign-up screen showed "Terms" on Android although `AppLinks.termsUrl` is empty there, and
  tapping it threw an unhandled PlatformException (ACTIVITY_NOT_FOUND); the helpline `tel:` link would do the same on a
  device with no dialer (tablets, Chromebooks). Fix in 1.2.4 (16): `lib/core/utils/open_link.dart` (`openLink` never
  throws) for every external link, and Terms hidden when empty, as on the paywall. Everything else in first launch
  (onboarding, trainer, audio sample, notification allow/deny, Google sign-in and cancel), tabs, reader, player and
  paywall ran with no crash, ANR or unhandled error on both sizes. Android 16 ignores the portrait lock on large
  screens (target SDK 36); the landscape layouts held up.
  Bundle: `flutter build appbundle --release --build-name=1.2.4 --build-number=16 --dart-define-from-file=auth.env.json`.
  Owner uploaded the bundle straight to production (owner chose to skip internal testing); release notes copied from
  15 (1.2.3), 100% rollout. Sent for review 2026-12-05 ~09:55 IST with the 28 Nov store-listing changes (17 changes).

## 9 Dec 2026: 1.2.4 (16) rejected again; 1.2.5 (17)

- Google's appeal reply: still Families "app stability", no stack trace.
- Likely cause: since 22 Nov, new installs had to sign in with Google to get past first launch. Sign-in details (App access) said "No restrictions", and reviewers can't create accounts, so review stopped at the sign-in wall. The owner had no reviewer Google account to provide.
- Fix (owner decision 9 Dec): "Not now" on the sign-up step. It finishes first launch without an account; sign-in stays in Profile. Sign-in details stays "No".
- Verified on the OnePlus with a fresh install of 1.2.5: "Not now" goes to Home signed out, the app reopens on Home, no crash. flutter test: 494 passed. flutter analyze: 2 warnings that were already there (test/domain/audio_language_test.dart).
- Bundle: 1.2.5 (17), production release 10, notes copied from 16, 100% rollout. Sent for review around 22:35 IST on 9 Dec (17 changes); quick checks were still running and send automatically once they pass. Play has no expedite option.
