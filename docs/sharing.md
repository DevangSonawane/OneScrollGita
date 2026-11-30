# Sharing verses

Spec: docs/PRD_v16.md. Each verse in the reader has a share button. One tap
opens the system share sheet (no Story/Post choice) with a full-screen 9:16
picture of the verse, the translation and a link:

    https://onescrollgita.asynk.in/v/2.47        (ranges: /v/1.16-18)

## What happens when someone opens the link

- **App installed, link tapped in Safari, Chrome, Notes, Messages, WhatsApp:**
  iOS universal link / Android verified app link opens the app on that verse
  (router route `/v/:ref`).
- **Instagram, Facebook and other in-app browsers:** the web page opens.
  Android jumps to the app (`intent://`, Play as fallback). iOS shows
  "Open in One Scroll Gita" (`gitaapp://open/verse?id=…`) and "Get the app".
- **App not installed:** the store. Play carries the verse as the install
  referrer, so first launch ends on it; the App Store can't.
- **Every share:** the link is copied too, for Instagram's link sticker.

## Setup

The web files are in `web_link/`; `web_link/UPLOAD.md` has the Hostinger
steps and the checks. The app side is already set: Associated Domains in
`ios/Runner/Runner.entitlements`, the `autoVerify` filter in
`android/app/src/main/AndroidManifest.xml`, links in
`lib/core/config/app_links.dart`.

Test without the website:

    xcrun simctl openurl booted "gitaapp://open/verse?id=bg-02-047"
