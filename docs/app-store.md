# Publishing One Scroll Gita on the App Store

Bundle ID: `com.onescrollgita.app` (same as the Android application id).
Team ID in the Xcode project: `5MU65B6U3F` (Aniket Jha). Check it is the team of the Apple
Developer account you publish with; if not, pick the right team in Xcode →
Runner target → Signing & Capabilities.
Version comes from `pubspec.yaml` (`1.0.0+2` → version 1.0.0, build 2).
Raise the build number for every upload.

Status: written by Claude Code, `reviewed: false`.

## Already done in the project

- iOS display name "One Scroll Gita", app icon (1024 px, no alpha), launch screen.
- `ITSAppUsesNonExemptEncryption = false` in `ios/Runner/Info.plist`: the
  app uses no encryption of its own, so no export-compliance question per
  upload.
- App privacy manifest `ios/Runner/PrivacyInfo.xcprivacy`: no tracking, no
  data collected; declares UserDefaults (CA92.1) and file timestamps (C617.1).
- Android-only code (install referrer, home-screen widgets, Play purchase
  history) is skipped on iOS.

## 1. In Xcode (once, needs your Apple ID)

1. Xcode → Settings → Accounts → add the Apple ID of the developer account.
2. `open ios/Runner.xcworkspace` → Runner target → Signing & Capabilities:
   Team = your team, "Automatically manage signing" on.
3. Add the **In-App Purchase** capability (needed for the Sadhak plan).

## 2. App Store Connect

1. Apps → + → New App: platform iOS, name "One Scroll Gita", primary
   language English, bundle ID `com.onescrollgita.app`, SKU e.g.
   `onescrollgita-ios`.
2. Agreements, Tax and Banking: accept the Paid Apps agreement and add bank
   and tax details (required before any in-app purchase works, even in
   sandbox).
3. In-App Purchases → create `sadhak_lifetime` (Non-Consumable).
   Subscriptions → create a group "Sadhak" and `sadhak_yearly`
   (auto-renewable, 1 year). Same ids as Play. Add a review screenshot of
   the paywall to each.
4. App Privacy: "Data Not Collected".
5. Age rating questionnaire: all "None" → 4+.
6. Category: Books (secondary: Reference).
7. Privacy policy URL: the same hosted `store/privacy-policy.html` as on Play.
8. Listing text: `store/app-store-listing.md`.

## 3. Build and upload

```bash
flutter build ipa --release
```

Then open `build/ios/archive/Runner.xcarchive` in Xcode (Organizer) →
Distribute App → App Store Connect → Upload. Or drag
`build/ios/ipa/*.ipa` into Apple's Transporter app.

## 4. TestFlight

The upload shows up in TestFlight after processing. Add yourself as an
internal tester and test on a real iPhone: reading, reminders, sharing, PDF
export, and buy / restore with a Sandbox account (App Store Connect → Users
and Access → Sandbox).

## 5. Screenshots

Apple does not accept the 1080 x 1920 Play screenshots. Required:
- iPhone 6.9": 1320 x 2868 (iPhone 17 Pro Max simulator), `store/ios/iphone/`.
- iPad 13": 2064 x 2752 (the app also runs on iPad), `store/ios/ipad/`.

## Links

- Paywall: Privacy https://onescrollgita.asynk.in/privacy; Terms = Apple's
  standard EULA on iOS (`AppLinks.termsUrl`). In App Store Connect leave the
  EULA field on "Apple's standard license agreement".
- Shared verse links on iPhone: the App Store page once `AppLinks.appStoreId`
  is set (App Store Connect → App Information → Apple ID).

## Decisions made during the first submission (2026-11-13)

- **Lifetime product id on iOS is `sadhak_lifetime_ios`.** `sadhak_lifetime` was
  used and deleted in App Store Connect, and Apple never frees a deleted id.
  Play keeps `sadhak_lifetime`; the app queries both (`SadhakProducts.all`).
- **Prices:** yearly ₹699, lifetime ₹1,999 (India base; Apple sets the rest).
- **iPhone-only** (`TARGETED_DEVICE_FAMILY = 1`) from build 4, so no iPad
  screenshots are needed. iPads still run it in iPhone mode.
- **App icon** generated from `store/icon-512.png`, scaled up to 1024 (build 6
  onward; builds 2-5 carry the Flutter default icon and must not be submitted).
  Replace with a native 1024 px original when available.
- **Screenshots:** `store/ios/iphone-6.3/` (1206 x 2622, uploaded) and
  `store/ios/iphone-6.9/` (1320 x 2868). Review screenshot for both products:
  `store/ios/review-paywall.jpg`.
- No App Store feature graphic exists; the optional product-page header asset
  needs 3840 x 1646 or larger, so the 1024 x 500 Play graphic is not used.

## Build 7 (2026-11-14)

- **Home-screen widgets on iOS** to match Android: "Verse of the day" and
  "Continue reading" (`ios/VerseWidgets/`, WidgetKit extension
  `com.onescrollgita.app.VerseWidgets`). The app shares data with it through
  the App Group `group.com.onescrollgita.app` (entitlements on both targets;
  privacy manifests declare UserDefaults reason 1C8F.1).
- The paywall asks each store only for its own lifetime id, which fixes the
  duplicate "Lifetime" plan on iOS.
- The Android-only battery tip on the Reminders screen is hidden on iOS.
- Uploaded to App Store Connect from Xcode on 2026-11-14.

## Build 9 (2026-11-21)

- Optional account (v9): Sign in with Apple / Google through Supabase. Built with
  `--dart-define-from-file=auth.env.json`. Privacy manifest now declares email,
  name, user ID and purchase history (linked, app functionality, no tracking).
- Listen (Shravan audio) is on in store builds, streaming from the audio host.
  Chapter downloads are hidden until V4-6.
- Shravan is now a subscription group "Shravan": `shravan_yearly` ₹1,999 and
  `shravan_monthly` ₹499 (closest Apple price points to ₹2,000 / ₹500).
- Build 8 was uploaded first but never submitted (stale privacy manifest, audio off).
- Uploaded with `xcodebuild -exportArchive` (destination upload) using the Xcode account.
- Submitted 2026-11-21 22:18 with all 7 items: version 1.0.0 (9), `shravan_yearly`,
  `shravan_monthly`, group Shravan, `sadhak_yearly`, group Sadhak, `sadhak_lifetime_ios`.
  Lesson: removing a version from review also pulls every product submitted with it;
  re-add them all before resubmitting.

## 1.1.0 (11), 2026-11-29

- Built with `--dart-define-from-file=auth.env.json`, uploaded with `xcodebuild -exportArchive` (destination upload).
  Build 10 also reached App Store Connect but has the Flutter placeholder launch image; do not use it.
- Launch screen now shows the app icon (LaunchImage.imageset).
- Apple required an Apple Watch screenshot (the binary includes GitaWatch). No watchOS simulator was
  installed, so `store/screenshots/watch/` was rendered from the watch app's own VerseContent view and
  gita_watch.json at 422x514. Install a watchOS simulator before the next release and capture real ones.
- Listing matched to Play (see store/app-store-listing-1.1.0.md), Hindi localization added.
- Submitted for review 2026-11-29 10:09 IST, automatic release after approval.

## Individual → organization conversion (requested 2026-11-29)

- Goal: App Store developer name "Asynk" instead of "Aniket Jha" (owner decision: option 2, no app transfer).
- Request sent from Aniket Jha's Apple account via Contact Us → Membership and Account → Program Enrolment.
  Case ID 103027848116. Team ID 5MU65B6U3F stays the same; apps, subscriptions and Sign in with Apple IDs are unaffected.
- Organization: Asynk, D-U-N-S 643783519 (same as the Google Play organization account).
- Next: Apple emails/calls Aniket to verify; he may need to accept updated agreements in App Store Connect afterwards.

## 1.1.0 (12), 2026-11-29: monthly and yearly plans

- Owner decision: Sadhak and Shravan are ₹79 a month and ₹499 a year; no lifetime.
- Price changes scheduled from 30 Nov 2026 for `shravan_monthly` (₹499 → ₹79), `shravan_yearly`
  (₹1,999 → ₹499) and `sadhak_yearly` (₹699 → ₹499); existing subscribers move to the lower price.
- `sadhak_lifetime_ios` removed from sale. New `sadhak_monthly` (group Sadhak, ₹79, all countries,
  review screenshot store/ios/review-paywall-monthly.png).
- 1.1.0 (11) was removed from review; build 12 (pricing change, chapter 1 free to hear) submitted
  14:08 IST together with `sadhak_monthly`.
- Xcode had no saved account; the owner signed in again before the upload.

## 1.1.1 (14), 2026-11-30: store search update

- Built with `flutter build ipa --release --build-name=1.1.1 --build-number=14 --dart-define-from-file=auth.env.json`,
  uploaded with `xcodebuild -exportArchive` (method app-store-connect, destination upload). Upload succeeded 13:08 IST.
- Declares English and Hindi (CFBundleLocalizations, knownRegions) so the store page lists both.
- Includes: rating prompt on the second reading day (PRD_v12), one-tap verse share (PRD_v16).
- Version 1.1.1 in App Store Connect: new subtitle "As It Is: English Shloka Audio", new English and
  Hindi keywords, app preview video (store/video/ios/preview-ios.mp4). See store/app-store-aso-2026-11-30.md.
- Build 14 attached to version 1.1.1 (2026-11-30). Next: Add for Review (owner).

## 1.1.2 (15), 2026-11-30: new first launch, Listen what you feel

- Built with `flutter build ipa --release --build-name=1.1.2 --build-number=15 --dart-define-from-file=auth.env.json`,
  uploaded with `xcodebuild -exportArchive` (method app-store-connect, destination upload) at 22:50 IST.
- Includes the new first-launch slides and "Listen what you feel" (both still reviewed:false in docs/review-needed.md).
- What's New (English and Hindi) approved by the owner on 2026-11-30.
- Build 15 attached and submitted for review 2026-11-30 ~23:00 IST ("Waiting for Review"), automatic release
  after approval, all users at once. The owner chose to submit with the reviewed:false onboarding and feeling content as is.
- Expedited review requested 2026-11-30 (reason: Gita Jayanti); Apple confirmed "We'll expedite review" at once. The form asked for no reason text.

## 1.1.3 (17), 2026-12-01: App Clip, Smart Stack timing, new header

- Built with `flutter build ipa --release --build-name=1.1.3 --build-number=17 --dart-define-from-file=auth.env.json`,
  uploaded with `xcodebuild -exportArchive` (destination upload) at 17:05 IST, no warnings.
- Build 16 was uploaded first but got ITMS-90876 (missing `associated-appclip-app-identifiers`). Fixed in
  `ios/Runner/Runner.entitlements` (that key plus `appclips:onescrollgita.asynk.in`); do not use build 16.
- Contains the App Clip `com.onescrollgita.app.Clip` (6.9 MB, PRD_v17) and Smart Stack timing.
- Product page header: `store/ios/header/header-3840x1646.png` (owner's second banner, 2026-12-01; Hindi uses the English one).
- App Clip card (English and Hindi): `store/ios/app-clip/card-1800x1200.jpg` (chapter 2 art), action Open, subtitle
  "Read this Bhagavad Gita verse." (owner's wording) / "यह भगवद गीता श्लोक पढ़ें।". Domain status: 1 valid domain.
- Submitted for review 2026-12-01 17:20 IST ("Ready for Review"), build 17.
- What's New written by Claude Code (reviewed: false, see docs/review-needed.md).
- Website: `.well-known/apple-app-site-association` with the `appclips` section deployed on Hostinger 2026-12-01.
  `v/index.html` (App Clip banner tag) is NOT uploaded yet: upload it after 1.1.3 is live (web_link/UPLOAD.md).
- Gita Jayanti event: its card image was submitted alone (Asset Library) on 2026-12-01 15:38 and is in review;
  the event itself can be submitted only after that image is approved.

## 1.1.4 (18), 2026-12-03: Hindi language, new keywords

- Adds `ios/Runner/en.lproj` and `hi.lproj` (InfoPlist.strings) so the store lists English and Hindi.
- Built with `flutter build ipa --release --build-name=1.1.4 --build-number=18 --dart-define-from-file=auth.env.json`,
  uploaded with `xcodebuild -exportArchive` (method app-store-connect, destination upload) at 03:59 IST.
- New English keywords and What's New (English and Hindi), see store/ios-free-growth-2026-12-03.md.
- App Clip card had to be filled again on this version (same image, "Read this Bhagavad Gita verse." /
  "यह भगवद गीता श्लोक पढ़ें।", action Open).
- Release: automatically after approval. Submitted for review 2026-12-03 04:14 IST ("Waiting for Review").
- Domain status: "1 invalid domain" (Bad JSON Content). https://onescrollgita.asynk.in/.well-known/apple-app-site-association
  returns the website's index.html (site redeployed 2026-12-01 21:12 UTC without `.well-known`). Re-upload
  `web_link/.well-known/apple-app-site-association` to Hostinger; App Clip and shared-link opening need it.
- 2026-12-03 ~04:30 IST: recreated `public_html/onescrollgita/.well-known/` on Hostinger (File Manager edits are
  staged; press Deploy): apple-app-site-association (served as application/json, valid JSON),
  assetlinks.json, .htaccess. Owner uploaded `v/index.html`, `v/og.jpg`, `v/icon.png` the same day; `/v/2.47`
  and both images load.
  Likely cause: a site deploy that replaced the folder. Re-check these after every website deploy.


## 1.1.5 (19), 2026-12-03: native iOS 26 bars, word meanings under each word

- Commit `3829421`. Built with `flutter build ipa --release --build-name=1.1.5 --build-number=19 --dart-define-from-file=auth.env.json`,
  uploaded with `xcodebuild -exportArchive` (method app-store-connect, destination upload); upload succeeded 15:25 IST
  (Apple's package analysis took ~40 minutes).
- Includes: smaller icon-only tab bar while scrolling, Apple's UINavigationBar on purport / feeling player / Profile
  pages, word meanings in brackets under each word, reader settles after word meanings close, simpler Today's verse
  card, same heading on Home / Listen / Profile, paywall reason pill and "stays free" card removed, onboarding plan
  badges removed.
- What's New (English and Hindi) drafted by Claude Code and approved by the owner on 2026-12-03.
- App Clip card filled again (same image, "Read this Bhagavad Gita verse." / "यह भगवद गीता श्लोक पढ़ें।", action Open).
  The English header image upload got stuck at "Waiting for card-1800x1200.jpg" after a tab reload and blocked
  Add for Review ("app clip header image uploads in progress"); fixed by deleting it and uploading again in one tab
  without reloading until it showed "Processing".
- Release: automatically after approval, all users at once, rating kept. Submitted for review 2026-12-03 ~15:58 IST
  ("Waiting for Review").
