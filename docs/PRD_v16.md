# Gita App: v16 PRD (verse links that open the app)

Nov 29, 2026 · owner: @Devang · status: **built and live on the site (2026-11-29); not yet tested from Instagram on phones**

Owner, 2026-11-29: someone posts a verse to their Instagram story with a
link; a friend taps it and lands on that verse in the app, or on the store if
they don't have it. Every share should bring people in.

The app makes no new network calls: links are opened by the system. The
website is static files the owner uploads to `onescrollgita.asynk.in`
(Hostinger). No tracking on the page, no cookies, no scripture text on the
web (licence not checked for the web).

## 1. The link

| Item | Value |
| --- | --- |
| Shape | `https://onescrollgita.asynk.in/v/2.47`; ranges `…/v/1.16-18` (owner pick). |
| Made by | `AppLinks.verseUrl(id)` on both platforms. Replaces the store links shared before. |
| In the app | `/v/<chapter>.<verse>[-<end>]` opens the reader at that verse, like `gitaapp://open/verse?id=`. A verse inside a range opens the range. Anything else opens Home. During first launch the verse waits until first launch ends (as today). |

## 2. Opening it

| Where it is tapped | What happens |
| --- | --- |
| Safari, Chrome, Notes, Messages, WhatsApp (app installed) | iOS universal link / Android verified app link: the app opens straight on the verse. |
| Instagram, Facebook, other in-app browsers | They show the web page first. On Android the page opens the app at once (`intent://`, falling back to Play with the verse as the install referrer). On iOS the page shows **Open in One Scroll Gita** (`gitaapp://`) and **Get the app**, because iOS in-app browsers don't follow universal links and opening a scheme without a tap shows an error. |
| App not installed | **Get the app**: Play (the verse goes along as the install referrer, so first launch ends on it, as today) or the App Store (iOS has no referrer, so the reader starts at Home). |

## 3. The web page (`web_link/`, uploaded by the owner)

- `v/index.html`: one static page for every verse. It reads the reference from
  the address and shows "Bhagavad-gītā 2.47", the app name, and the two buttons.
  Warm paper colours, light and dark. No scripts beyond reading the address, no
  external requests.
- Preview card (WhatsApp, iMessage, Instagram): a fixed title "A verse from the
  Bhagavad-gītā · One Scroll Gita", a one-line description and the store feature
  graphic. Not per verse: a static page can't vary it.
- `.well-known/apple-app-site-association` (Team `5MU65B6U3F`, `/v/*`) and
  `.well-known/assetlinks.json` (`com.onescrollgita.app`, **the Play app signing
  SHA-256 from Play Console is needed from the owner**).
- `.htaccess` lines: `/v/…` to `v/index.html`, and the Apple file served as JSON.
  They go above the site's existing single-page rules.
- `web_link/UPLOAD.md`: step-by-step for Hostinger's File Manager.

## 4. Sharing

| Item | Value |
| --- | --- |
| Verse share | One tap opens the system share sheet: the full-screen 9:16 picture + translation + "Read it in One Scroll Gita: <link>". No Story/Post choice (owner, 2026-11-30): the tall picture fills Instagram Stories and WhatsApp Status and still works in chats. |
| Link copied | Every share also copies the link, with a note: "Link copied. Add it to your story with the link sticker." Instagram doesn't take a link from the share sheet. |
| Streak and completion shares | Use the site's home (`https://onescrollgita.asynk.in`), which `AppLinks.shareLink` was waiting for. |

## 5. App setup

- iOS: Associated Domains `applinks:onescrollgita.asynk.in` in the Runner entitlements.
- Android: an `autoVerify` intent filter for `https://onescrollgita.asynk.in/v/…`.

## 6. Stages

- [x] 1. Link format, routing and sharing (sections 1, 4; tests)
- [x] 2. App setup (section 5)
- [x] 3. Web page and upload guide (section 3)
- [x] Play app signing SHA-256 in `assetlinks.json`; `web_link/` uploaded to
  `public_html/onescrollgita` and one `/v/` rule added to its `.htaccess` (deployed 2026-11-29).
  Google's Digital Asset Links API confirms the Android link.
- [x] One-tap share, no Story/Post choice (owner, 2026-11-30)
- [ ] Test from Instagram on both phones (Apple's CDN may take up to a day to pick up the file)
