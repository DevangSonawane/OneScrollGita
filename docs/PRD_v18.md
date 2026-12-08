# Gita App: v18 PRD (Mac app)

Dec 8, 2026 · owner: @Devang · status: **stages 1, 2, 4, 5 and 7 built and run on the owner's Mac (debug, unsigned); 3, 6 and 8 open**

Owner idea (2026-12-08): a Mac app for One Scroll that feels Apple-native,
with something special around the notch, not a phone app on a big screen.
Owner, later the same day: the Mac UI may be redesigned freely (Home,
Profile, Listen), use Apple's own UI kit for Liquid Glass, and the purport
opens beside the verse and follows it while scrolling.

Extends all earlier PRDs. Where it contradicts them, **this file wins**.
Scripture rules in `CLAUDE.md` apply in full. **No new network use**: the Mac
app uses exactly what the iPhone app uses (store billing, the single Supabase
project, the single audio host).

## 1. Shape of the app

| Item | Value |
| --- | --- |
| Main window | **Flutter macOS** target (`macos/`), the same `lib/` as the phone app. Domain, repositories, `canUse`, `canListen`, the daily verse and their tests are shared, not rewritten. |
| Mac-only pieces | **Native Swift inside the Flutter runner** (`macos/Runner/Mac`): the window's sidebar and toolbar, menu bar extra, notch panel, global shortcut, Handoff, App Intents, the widget data store. Desktop widgets in a native WidgetKit extension (`macos/MacWidgets`, not built yet). Added to the Xcode project by `tool/add_mac_sources.rb`. |
| Why not fully native | A third implementation of paywall rules and reading logic (after Flutter and the watch) is where bugs creep in. Only the Mac-only pieces are native. |
| Talking to Swift | Channel `com.onescrollgita.app/mac` (`lib/data/platform/mac_channel.dart`): Dart sends the Mac settings, the sidebar tabs and the verse being read; Swift sends back routes, tab choices and audio buttons. Routes are checked by `macRouteAllowed` (`domain/mac_prefs.dart`). What the menu bar, notch and widgets show comes from the same widget data as the iPhone: the Mac answers `home_widget`'s channel itself (`WidgetStore.swift`). Swift never reads `assets/scripture/` and never decides access. |
| Bundle id | `com.onescrollgita.app` (the iPhone app's), so it is one App Store record with **Universal Purchase**. |
| macOS | 14 Sonoma or later (desktop widgets). Apple Silicon and Intel (universal binary). Control Center control on macOS 26 only. |
| Sandbox | App Sandbox on. Release entitlements: outgoing network (billing, Supabase, audio host), App Group `group.com.onescrollgita.app`, Sign in with Apple, keychain group, user-selected files read/write (PDF export save). Local debug builds (`DebugProfile.entitlements`) leave out the ones that need a provisioning profile, so Apple sign-in and the shared App Group work only in a signed build. |
| Fonts | The app's bundled fonts, as on the phone. No downloads. |

## 2. Owner decisions (2026-12-08)

| # | Question | Decision |
| --- | --- | --- |
| D1 | Universal Purchase: should Sadhak and Shravan bought on iPhone unlock the Mac too? | **Yes**: same products, same bundle id. Store stays the truth (PRD_v9). |
| D2 | Mac sign-in at the end of first launch, as on phones (no Skip)? | **Yes, same rule**, Apple and Google. |
| D3 | Notch panel on by default? | **Off by default.** Turned on in Settings → Mac. Never shown on Macs or displays without a notch. |
| D4 | Global shortcut | **None by default.** The user records their own shortcut in Settings → Mac (or leaves it off). |
| D5 | Menu bar icon on by default? | **Off by default.** Turned on in Settings → Mac. "Hide Dock icon" is offered only while the menu bar icon is on. |
| D6 | "iPhone app on Mac" in App Store Connect | **Not turned on.** Only the real Mac app ships on the Mac. |
| D7 | Mac App Store screenshots and description | Claude drafts, owner approves (`reviewed: false` in `docs/review-needed.md`). |

## 3. Main window

The same screens as the phone; the tab pages are laid out for a desktop window.

| Item | Value |
| --- | --- |
| Window | AppKit's own `NSSplitViewController`: a SwiftUI **sidebar** (Home, Gita, Listen, Profile, and the Shravan player while audio plays) and a unified **toolbar** with the sidebar button and a search field (`MacSplitViewController.swift`). macOS 26 draws both in Liquid Glass; earlier versions use the standard sidebar material. Flutter draws only the page. Smallest window 760 × 600. Mac only: phones and tablets keep their layouts. |
| Desktop pages | **Home**: today's verse large on the left with a Read button, the Sadhak and Shravan banners as whole cards on the right, the feeling cards in one row. **Profile**: both banners side by side, library and study on the left, settings on the right, each section in a card like System Settings. **Listen**: every chapter as a cover in a grid, like albums, then the feelings. Columns stack below a token width. Other pages keep the phone layout at a reading width, centred (`MacPageFrame`). |
| Purport beside the verse | In the reader, Purport moves the verse to the left and slides the purport in on the right (`_WideContent` in `app/shell.dart`). Scrolling or arrow keys to another verse changes the purport to that verse's, with a crossfade. Close button or Esc puts the verse back. Under reduced motion it only fades. Windows too narrow for both open the purport as a page. |
| Reader | One verse column with a comfortable maximum line length (token); Sanskrit, transliteration, word meanings, translation, purport in the same order and from the same dataset as the phone. Reading text never on glass. |
| Glass inside pages | The app's existing glass components (`liquid_glass_renderer`, Flutter GPU on via `FLTEnableFlutterGPU`), with their frosted and solid fallbacks. Apple's native glass controls (switch, nav bar) stay iOS-only for now. |
| App menus | Native menus through Flutter's `PlatformMenuBar` (`app/mac_menus.dart`): One Scroll Gita (About, Settings ⌘,, Services, Hide, Quit), File (Export Notebook as PDF ⇧⌘E), View (Bigger/Smaller/Default Text ⌘+ ⌘- ⌘0, Full Screen), Go (Home/Gita/Listen/Profile ⌘1-4, Today's Verse ⌘T, Continue Reading ⌘R, Random Verse, Bookmarks ⇧⌘B, Search ⌘F), Listen (Play/Pause ⌥⌘P, Next/Previous Verse ⌥⌘→/←), Window. |
| Keyboard | In the reader ↑/↓, ←/→ and Page Up/Down move one verse. Everything else is in the menus above. |
| Pointer | Hover states from Flutter's Material controls. Right-click menu on a verse: not built yet. |
| Text scale | Follows the in-app text size (the Mac has no system Dynamic Type); layouts survive 2.0. |
| Paywall | The existing paywall screens, as a sheet. Store prices only. |
| Notifications | Local reminders through `flutter_local_notifications` (macOS supported). Same rules as PRD_v2. |
| Not on Mac | Play install referrer (Android), App Clip, watch pairing, in-app review prompt timing stays as PRD_v12 (`in_app_review` works on macOS). |

## 4. Notch panel ("Dynamic Notch")

Apple has no notch API. The panel is a borderless, non-activating
`NSPanel` placed over the notch area of the built-in display
(`NSScreen.safeAreaInsets` / `auxiliaryTopLeftArea`), black like the notch so
it looks like the notch is growing.

| State | What shows |
| --- | --- |
| Resting | Nothing: the notch looks normal. |
| Hover over the notch | Drops down (about 360 × 120 pt) with **today's verse**: "Bhagavad-gītā 2.47", the translation in the reading language, and two buttons: Read (opens the main window at the verse) and Listen. A long translation is never shortened or edited: the panel grows to a maximum height (token) and then scrolls. |
| Shravan playing | A small live strip either side of the notch: headphones on the left, a moving waveform on the right. Hover to expand: play/pause, previous/next verse. |
| Click outside / mouse leaves | Closes after a short delay (motion token). Reduced motion: fade only, no drop. |

Rules:
- Solid black background behind text (dataset text is never on glass).
- Only on displays with a notch; never on external displays or Macs without one; hidden while an app is full screen.
- Listen without Shravan opens the main window on the Shravan paywall (`quickActionRoute`), like the v11 widgets. The panel never decides access.
- Off by default; turned on in Settings → Mac (D3).
- Risk: App Review may question a window over the notch. If it is refused, v18 ships without the notch panel; the menu bar extra (section 5) covers the same content.

## 5. Menu bar extra

When turned on (D5), a small icon (`NSStatusItem`, the `book.closed` symbol) that opens a
popover:

- Today's verse (reference and translation, dataset text), Read button.
- Streak (today's state, as the streak widget shows it).
- Continue reading (last verse id).
- Listen row: play/pause and the current verse while playing; Start Listening otherwise (`quickActionRoute`).
- Quick search field (same search as the app, PRD_v2); Enter opens results in the main window.
- Footer: Open One Scroll Gita, Quit.

With the menu bar icon on, closing the window keeps the app running in the menu bar.

Off by default; turned on in Settings → Mac, where "Hide Dock icon" is also offered while it is on (D5).

## 6. Desktop widgets and Control Center

| Item | Value |
| --- | --- |
| Widgets | Mac versions of the iPhone `DailyVerseWidget`, `StreakWidget`, `RecentWidget` (Continue reading) and `ListenWidget`, small and medium, on the desktop and in Notification Center. Same SwiftUI views as `ios/VerseWidgets/VerseWidgets.swift` where possible (shared source files, not copies). |
| Data | The same App Group keys the iPhone widgets read. `home_widget` has no macOS side, so the Mac app answers its channel itself (`WidgetStore.swift`) and `widget_sync.dart` runs unchanged. Same content, no purchase data. |
| Smart timing | macOS has no Smart Stack; the PRD_v17 relevance code is shared but has no effect. |
| Control Center (macOS 26) | Listen and Today's verse controls, as on iPhone. |

## 7. Continuity and system features

| Item | Value |
| --- | --- |
| Handoff | Both apps advertise `com.onescrollgita.app.reading` with the verse id (the last verse read). iPhone: `SpotlightPlugin` in `ios/Runner/AppDelegate.swift`; Mac: `MacBridge.swift`. Reading 2.47 on the iPhone offers One Scroll Gita in the Mac's Dock, opening 2.47, and back. Only the verse id travels (Apple's Handoff, not our network). |
| App Intents | Mac copies of the iPhone intents: Open Today's Verse, Random Verse, Continue Reading, Bookmarks, Start Listening, plus **Open Verse** (chapter and verse). They show up in Spotlight and Shortcuts. |
| Global shortcut | None until the user records one in Settings → Mac (D4). Brings the app forward on Search. Uses `RegisterEventHotKey`, which needs no Accessibility permission. |
| Now Playing | Shravan through `just_audio_background` shows in the Mac's Now Playing, with media keys and AirPods controls. Check on macOS in stage 1. |
| Share | The system share sheet (`share_plus`), same verse links as PRD_v16. |
| Sync | None. Bookmarks, notes and history on the Mac are the Mac's own, as on any second phone (no cloud sync, per CLAUDE.md). |

## 8. Out of scope for v18

- Multiple windows and side-by-side verse compare (Flutter desktop multi-window is not stable yet).
- Screen saver, wallpaper, Stage Manager specifics, iPad-specific layout.
- Cloud sync of user data between iPhone and Mac.
- Anything new on Windows or Linux.

## 9. Package and plugin checks (stage 1)

| Package | macOS | Note |
| --- | --- | --- |
| `in_app_purchase` / `_storekit` | yes | Same products (D1). |
| `supabase_flutter`, `sign_in_with_apple` | yes | Keys still from `--dart-define`. |
| `google_sign_in` | builds | Uses the iOS client id and its URL scheme (in `macos/Runner/Info.plist`); needs a signed build to test. |
| `just_audio`, `just_audio_background`, `audioplayers` | builds | Now Playing not tried yet (no audio host in the debug build). |
| `liquid_glass_renderer` | yes | Full glass with Flutter GPU on. |
| `flutter_local_notifications`, `share_plus`, `path_provider`, `drift`, `sqlite3`, `pdf`, `url_launcher`, `in_app_review`, `package_info_plus` | yes | |
| `home_widget` | no | The Mac answers its channel itself (section 6). |
| `play_install_referrer` | no | Android only; already guarded by platform. |

No new packages are planned. If stage 1 finds a gap, ask the owner before adding one.

## 10. Stages

- [x] V18-0 Owner decisions D1 to D7.
- [x] V18-1 Add the `macos/` target, sandbox and entitlements; the app builds and reads on a Mac; plugin checks from section 9; flutter analyze, flutter test.
- [x] V18-2 Native sidebar and toolbar, desktop Home/Profile/Listen, purport beside the verse, app menus, reader keys (section 3). Not yet: right-click menu, widget tests at text scale 2.0 on the desktop pages.
- [ ] V18-3 Purchases, sign-in and audio on macOS (Universal Purchase, Supabase, Now Playing); real purchase test on the Mac with a sandbox account.
- [x] V18-4 Mac channel; Settings → Mac; menu bar extra (section 5); global shortcut.
- [x] V18-5 Notch panel (section 4) with reduced motion and the off switch. Resting state checked on screen; hover not yet.
- [ ] V18-6 Desktop widgets and Control Center controls (section 6).
- [x] V18-7 Handoff (iPhone and Mac) and App Intents (section 7). Needs a signed build on both devices to try.
- [ ] V18-8 Release build, App Store Connect Mac platform, screenshots (D7), App Review notes about the notch panel.
- [ ] Owner: check on a Mac with a notch and one without.
