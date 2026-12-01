# Gita App: v17 PRD (App Clip for verse links, Smart Stack timing)

Dec 1, 2026 · owner: @Devang · status: **code written, not built (owner, 2026-12-01: a release build was in progress elsewhere); App Clip target not yet added to the Xcode project**

Owner picks (2026-12-01) from a list of iOS native ideas: 1 (App Clip from
verse links) and 7 (smarter Smart Stack). Turned down: Health mindful
minutes, more Siri phrases (already there), interactive widget buttons,
CarPlay, Focus filters, alternate icons, iMessage, TipKit, SharePlay,
Journaling Suggestions, Live Activity. Watch japa counter: not yet.

Extends all earlier PRDs. Scripture rules in `CLAUDE.md` apply in full. No
new network use: the App Clip makes no network calls at all.

## 1. App Clip

Someone without the app taps a shared verse link
(`https://onescrollgita.asynk.in/v/2.47`, PRD_v16). Instead of the web page,
iOS offers a small App Clip card; one tap shows that verse, with no install.

| Item | Value |
| --- | --- |
| Target | `ios/GitaClip`, native SwiftUI (no Flutter, so it stays well under Apple's 15 MB limit). Bundle id `com.onescrollgita.app.Clip`, iOS 17+. Embedded in Runner. |
| Verse text | The watch's file `ios/GitaWatch/Shared/gita_watch.json` and its loader `Scripture.swift`, shared, not copied. It is written only by `tool/build_watch_scripture.dart` (PRD_v10), so the clip is in step after every import. Dataset text only, never shortened. |
| Opens | `/v/<chapter>.<verse>[-<end>]` from the invocation URL. A verse inside a range opens the range; anything unknown opens today's verse (same rule as `DailyVerse.swift`). The query form `?v=2.47` is accepted too (Apple's default App Clip link). |
| Screen | One verse, like the reader: "Bhagavad-gītā 2.47", chapter and verse line, Sanskrit, transliteration, translation, then the source attribution. An EN \| हि switch for the translation (starts in the phone's language: Hindi if the phone's first language is Hindi, otherwise English). Reading text on solid paper colours, never glass. Light and dark. Dynamic Type. |
| Fonts | Bundled copies of the app's own fonts (Tiro Devanagari Sanskrit, Literata, Noto Serif Devanagari), with their OFL licences. No downloads. |
| Get the app | Apple's own install banner (`SKOverlay`) at the bottom, shown when the verse appears. No custom upsell, no timers. |
| Into the app | The clip saves the verse id in the shared App Group (`clip_verse_id`). On its first launch the full app opens that verse when first launch ends, as the Play referrer does on Android (PRD_v16). Read once, then cleared. |
| Not in the clip | Browsing, audio, sign-in, purchases, notifications, analytics, network. |

### Website and App Store Connect (owner)

- `web_link/.well-known/apple-app-site-association` gets an `appclips`
  section for `5MU65B6U3F.com.onescrollgita.app.Clip` (in the repo; upload it).
- `web_link/v/index.html`: the Smart App Banner tag names the clip
  (`app-clip-bundle-id`), so Safari shows the clip card.
- App Store Connect, after the build with the clip is uploaded: set the
  default App Clip experience (header image 1800×1200, subtitle, action
  "Open") and an advanced experience for the URL prefix
  `https://onescrollgita.asynk.in/v/`.
- Instagram's in-app browser does not open App Clips; there the web page
  (PRD_v16) still shows. Messages, Safari and Notes do.

## 2. Smart Stack timing

The verse of the day widget rises to the top of a Smart Stack at the time
the reader usually reads; the Listen widget rises at the time they usually
listen. iOS decides in the end; the widgets only say when they matter.

| Item | Value |
| --- | --- |
| How | WidgetKit `TimelineEntryRelevance` on the widgets' timeline entries: score 1 from 30 minutes before the moment until 90 minutes after, 0 otherwise. |
| Reading moment | The usual time of day of the last 20 verses opened (history), once there are at least 3. Before that, the daily reminder time if reminders are on, else 07:00. |
| Listening moment | The usual time of day of the last 14 times chapter audio started playing, once there are at least 3. Before that, none: the Listen widget never asks to rise. |
| Usual time | The circular mean of the times (so 23:50 and 00:10 average to 00:00), rounded to the minute. Pure Dart in `domain/smart_stack.dart`. |
| Data | The app writes `smart_stack` (`{read: minutes, listen: minutes or null}`) to the App Group with the other widget data. Times of day only; no dates, no verse ids, nothing leaves the phone. |
| Not changed | The streak and Continue reading widgets. Android (no Smart Stack). |

## 3. Stages

- [x] 1. Smart Stack timing (section 2; tests)
- [x] 2. App Clip sources, screen and fonts (`ios/GitaClip`, section 1); Swift type-checks
- [x] 2b. Add the target: create the App ID `com.onescrollgita.app.Clip` (with the App Group and Associated Domains), then run `tool/add_app_clip_target.rb` (tested on a copy of the project) and build
- [x] 3. Clip verse into the full app's first launch (section 1; tests)
- [x] 4. Website files (section 1)
- [ ] Owner: upload `web_link/.well-known/apple-app-site-association` and `web_link/v/index.html` after the clip is live (see `web_link/UPLOAD.md`)
- [ ] Owner: App Clip experiences in App Store Connect
- [ ] Check on the owner's iPhone (clip from Messages and Safari; Smart Stack over a few days)
