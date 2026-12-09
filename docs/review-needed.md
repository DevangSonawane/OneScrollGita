# Needs owner review (v2)

Everything here was written or set up by Claude Code and is marked
`reviewed: false` where the data allows it. Nothing below blocks development;
all of it must be checked **before release**.

## Must be verified before release

| Item | Where | What to check |
| --- | --- | --- |
| **Crisis helpline number** | `lib/core/config/helpline.dart` | Left **empty on purpose** (Claude Code must not invent a number). While empty, sensitive searches show the care message without a call line. Add a verified local number and service name. |
| Share link | `lib/core/config/app_links.dart` → `shareLink` | Empty for now, so the streak caption has no link. Set the store link. |
| Real-device notifications | — | Not tested on a phone. Check on at least one Android and one iPhone: a reminder arrives at the chosen time, tapping opens the app (verse notifications open that verse), reading a verse cancels the evening nudge, reminders survive a restart. |
| Release manifest | `android/app/src/main/AndroidManifest.xml` | After the first release build, confirm the **merged** release manifest has no `INTERNET` permission (main manifest has none; only debug/profile do). |

## v3: source data notes

| Item | Where | What to check |
| --- | --- | --- |
| Hindi word meanings, 2.4 | vedabase.cc source (`tool/.cache/vedabase_cc/hi/bg/2/4.json`) | A comma separates two pairs where a semicolon belongs. The app shows the English list for this verse. If vedabase.cc fixes it, re-run the importer. |
| Hindi word meanings, 13.8-12 | `tool/.cache/vedabase_cc/hi/bg/13/8-12.json` | One word has no meaning. Same fallback to English. |
| v3 paywall, stores, copy | `docs/PRD_v3.md` section 10 | Create `sadhak_yearly` and `sadhak_lifetime` in Play Console and App Store Connect, set prices, add testers. |
| Terms and privacy URLs | `lib/core/config/app_links.dart` | Privacy: https://onescrollgita.asynk.in/privacy (both stores). Terms: Apple standard EULA on iOS; Android has no terms link yet. Check the privacy page mentions store purchases. |
| Paywall wording | `lib/features/premium/paywall_screen.dart`, `lib/domain/premium.dart` (reason lines) | Headline, benefits, badges ("Recommended", "One-time"), terms line, welcome text. |
| `INTERNET` permission from Play Billing | Play Console data-safety form | Kept by owner decision. Declare Google Play Billing's diagnostic data in the data-safety form. |
| Real purchase test | phone + test track | Buy, cancel, pending, restore, and a lapsed yearly plan on Android. |
| Trainer and study wording | `lib/features/trainer/`, `lib/features/study/` | Step prompts, empty states, "Learned" text, notebook cover and footer. |
| Free limits | `lib/domain/premium.dart` (`FreeLimits`) | 10 notes; trainer verses 2.47, 4.7, 18.66. |
| PDF on a phone | Profile → Export my Gita notebook | Create and share a PDF; open it in a PDF viewer. Text in it is an image, so not selectable. |

## Written content (wording)

| Item | Where | Notes |
| --- | --- | --- |
| Message bank, 689 messages | `assets/messages/messages.json` | Original wording, no quotations. Validated by `dart run tool/validate_messages.dart`. Check tone. |
| Hindi for every message | same file, `hi` fields | Needs a native speaker. |
| 18 chapter summaries (EN + HI) | `assets/summaries/summaries.json` | Written only from the bundled translations of each chapter, 198-249 words each. Shown with "Summary. Not part of Srila Prabhupada's text." Hindi needs a native speaker. **Needs owner review before release.** |
| Theme map, 105 themes | `assets/search/themes.json`, `docs/theme-review.csv` | Every verse was found with FTS keyword search of the dataset and kept only when its translation addresses the theme. Mark each CSV row yes/no. Hindi titles and Hinglish synonyms also need a look. A "gratitude" theme was dropped because no verse text clearly addressed it. |
| Spelling aliases | `assets/search/aliases.json` | Common spellings mapped to the dataset's transliterated spellings (for example `krishna` → `kṛṣṇa`). Built from words that occur in the dataset. |
| Sensitive-query word list | `lib/domain/search/sensitive.dart` | English, Hindi and Hinglish phrases. Add any you think are missing. |

## Defaults chosen (PRD said "use the default and note it")

- Popup wording avoids "watching"; uses "Krishna is pleased with your effort."
- Milestone popups: 4-5 messages per milestone (1, 3, 7, 21, 40, 108, 365), rotated by date.
- Comeback messages never mention the length of the gap.
- An extra preference `lastOpenedDate` was added; the notification back-off (3 / 7 / 30 days) needs it.
- Notification channels: "Daily reading reminder" (invite, reflection, comeback), "Streak nudges", "Verse of the day".
- Notification icon: a plain open-book vector (`android/app/src/main/res/drawable/ic_notification.xml`). Replace with a branded monochrome icon if you like.
- Search suggestions show the first 12 themes.
- There is no CI in this repository yet. The validators are ready to run in CI: `dart run tool/validate_scripture.dart`, `dart run tool/validate_messages.dart`, `dart run tool/validate_content.dart`.

## Not done yet (on your instruction)

`flutter test`, debugging and building an APK were deferred until everything
was written. The new tests are written but have **not been run**.

## App Store (iOS)

| Item | Where | What to check |
| --- | --- | --- |
| App Store listing text | `store/app-store-listing.md` | Subtitle, keywords, description (adapted from the Play listing; widgets removed, streak/notification claim changed). |
| Paywall terms and privacy links | `lib/core/config/app_links.dart` | Set (Apple standard EULA + hosted privacy page). Build 2 on App Store Connect predates this; upload build 3. |
| Shared links on iPhone | `lib/core/config/app_links.dart` → `appStoreId` | iOS shares the App Store page once `appStoreId` is filled in; until then it shares the Play link. |
| Sadhak products in App Store Connect | `docs/app-store.md` section 2 | `sadhak_yearly` (subscription), `sadhak_lifetime` (non-consumable), Paid Apps agreement. |
| Signing team | Xcode → Runner → Signing | Project has team `5MU65B6U3F` (Aniket Jha); confirm it is the publishing account. |

## v4: Shravan audio (UI preview built)

| Item | Where | What to check |
| --- | --- | --- |
| Try the audio UI | Debug build → Listen pill | Library, player, mini player, sleep timer, Sanskrit-only, repeat, summary playback. Audio is silent with estimated lengths. |
| Recordings: file layout | — | One file per shloka, or one per chapter? Voice only, or with music? |
| Two samples | — | Send one shloka and one translation recording to tune compression by ear. |
| Library copy | `lib/features/listen/` | "The Gita, recited. Each shloka, then its meaning." and player labels. |
| Summaries before recording | `assets/summaries/summaries.json` | Review the written summaries before they are narrated. |

## v5 (stages V5-1, V5-2): check on real phones

| Item | What to check |
| --- | --- |
| Tests | `flutter test` was not run for V5-1/V5-2 (owner deferred it to the simulator session). Run it first. |
| Notifications, iPhone | Reminders on, tap "Send a test notification", lock the phone: it arrives in about 5 s. Then set the reminder 2-3 minutes ahead and close the app. |
| Notifications, Android | Same as iPhone. On Android 14+, the "Deliver at the exact time" row appears; turn it on in the system page and confirm reminders arrive on the minute. If they still arrive late on Xiaomi/Oppo/Vivo/Samsung, allow background activity in battery settings. |
| Play Console | The app now declares `SCHEDULE_EXACT_ALARM` (not `USE_EXACT_ALARM`). No declaration form is needed for it, but check the pre-launch report. |
| Type ramp | Shloka 22, transliteration 17 (was 15), translation 18. Check the reader, Home daily verse, purport, Shravan player and the share image at small and large reading sizes. |
| Nav pill | Hide it by scrolling down a long verse, then swipe back one verse: it must come back immediately. |
| Swiping | Swipe through a chapter quickly; it should feel smoother. Pull-to-turn on long verses now needs a shorter pull. |
| PRD_v5 | Draft. Confirm decisions in section 2 and pick the free-trial length. |

## v5 (stages V5-3 to V5-7)

| Item | Where | What to check |
| --- | --- | --- |
| First-launch answers | `lib/domain/first_launch.dart` | reviewed:false. Peace -> "peace" theme (first verse 2.66), Guidance -> "confusion", Study -> "knowledge", Learning by heart -> "study". Check each first verse fits. |
| First-launch copy | `lib/features/first_launch/welcome_screen.dart` | "What brings you to the Gita?", option hints, "Your first verse", "Day 1. A beginning.", "Remind me at ...". |
| Home | `lib/features/home/home_screen.dart` | Continue button position above the nav pill; "How are you feeling?" card wording and the five themes shown. "A verse for you" card not built: say yes or no. |
| Chapter end | reader | "Take a moment, then go on when you are ready." and "Reflect on this chapter". Free users get a note (not the journal). |
| Free trials | Play Console, App Store Connect | Create the trial offers and pick the length. Then open the paywall on a real phone: "7 days free, then ₹X a year" and "Start free trial" should appear; without a trial, nothing about trials shows. |
| Trial terms wording | `lib/features/premium/paywall_screen.dart` | "... Cancel before the trial ends in Google Play / your App Store settings and you will not be charged." Legal check. |
| Screenshot captions | `store/v5-screenshot-captions.md` | Draft only, for later. Hindi captions still to write. |

## v6

| Item | Where | What to check |
| --- | --- | --- |
| Owner preview flag | `lib/core/config/build_flags.dart` | Never build a store upload with `--dart-define=OWNER_PREVIEW=true`. Profile shows a red "Owner preview build" row when it is on. |
| Monk figure | `lib/features/premium/figure_art.dart` | Look on both paywalls, light and dark. |
| Lock screen widgets | iOS lock screen > Customize | Verse of the day (inline, rectangle, lotus circle) and Continue reading. |

## v9 (optional account)

| Item | Where | What to check |
| --- | --- | --- |
| Setup | `docs/auth-setup.md` | Done. Consent screen support email is officialaniketjha@gmail.com. |
| Sign-up copy | `lib/features/account/sign_up_screen.dart` | "Keep your purchases safe", the subline, the privacy line, "Not now". |
| Google button look | same file | Plain outlined button, no Google "G" logo yet. Google's brand rules prefer their logo; supply the asset or approve as is. |
| Delete wording | `lib/features/account/account_screen.dart` | Delete dialog text about cancelling store subscriptions (Apple requirement). |
| Privacy policy | `store/privacy-policy.html` | Add a section on the optional account (email, name, purchase record, deletion). Legal wording is yours. |
| Store labels | App Store Connect, Play Console | Change "Data not collected" to email, name, user ID, purchase history (linked, not tracking). Play: also add the account-deletion URL or in-app path. |
| Privacy manifest | `ios/Runner/PrivacyInfo.xcprivacy` | Still says no data collected. Update the collected data types to match the new App Store label. |
| Android Apple sign-in | — | Not built. Say if you want it. |

## v9: App Store resubmission (build 9, 2026-11-21)

| Item | Where | What to check |
| --- | --- | --- |
| App Review notes | `docs/app-review-notes-submit.txt` (pasted into App Store Connect) | `reviewed: false`. Rewritten by Claude Code for the optional account (sections 1, 3, 4). |
| App Privacy label and privacy manifest | App Store Connect > App Privacy; `ios/Runner/PrivacyInfo.xcprivacy` | Email, name, user ID, purchase history: linked to the user, app functionality, not tracking. |
| Privacy policy page | https://onescrollgita.asynk.in/privacy | Still needs an account section (Supabase sign-in, deletion). |
| Review video | `app-review-demo.mp4` | Recorded before sign-in existed; does not show the sign-up page. |
| Shravan subscription text | App Store Connect > Subscriptions > Shravan | Display name "Shravan Yearly"/"Shravan Monthly", description "Hear every shloka recited and every chapter told." Paywall badge "Flexible" on the monthly plan (`paywall_screen.dart`). |
| Shravan prices | App Store Connect | ₹1,999 / year and ₹499 / month (no ₹2,000 / ₹500 tier). Play Console products not created yet. |
| Play release notes 1.2.0 | `docs/play-store.md` | Draft "What's new" text. |
| Account deletion page | website `/delete-account` | Missing (404). Required by Play Data safety for apps with accounts. |

## Onboarding and sign-up redesign (2026-11-22)

| Item | Where | What to check |
| --- | --- | --- |
| Required sign-in, no skip | `lib/features/account/sign_up_screen.dart` | Owner decision. Risk: App Store rejection under guideline 5.1.1(v), and a new install with no internet cannot finish first launch. |
| Onboarding wording (reviewed: false) | `lib/features/first_launch/welcome_screen.dart`, `sign_up_screen.dart` | "Timeless wisdom, one verse at a time…", "Take a slow breath…", reminder text and "I will come back on my own", "Keep your journey safe" and the three benefit lines. |
| Intro numbers | welcome screen | Verses and chapters are counted from the dataset; "2 languages" means the English and Hindi translations. |
| Apple and Google buttons | `lib/features/account/sign_in_buttons.dart`, `brand_logos.dart` | Custom buttons drawn to each brand's guidelines (Apple logo from the sign_in_with_apple package, Google's four-colour G). Check them on a phone in light and dark mode. |
| Real-device sign-in | iPhone + Android | Apple and Google sheets open, finish, and land on Home. A sign-in with no reply now stops after 25 s with the offline line. |

## Onboarding v2: feature tour (2026-11-23)

| Item | Where | What to check |
| --- | --- | --- |
| New step order | `lib/features/first_launch/welcome_screen.dart` | Numbers → first verse + streak → swiping demo → Sadhak trainer demo → Shravan 1.1 → sign-in. The language choice, "What brings you here" and the reminder step were removed: language follows the phone (Hindi phones get Hindi), reminders are in Profile. |
| First verse | welcome screen | It is today's daily verse (the same one Home shows), so some days it is a less inviting verse. Say if you want a fixed opening verse instead. |
| Free 1.1 recording | `versePreviewProvider` in `lib/application/audio_providers.dart` | Everyone hears 1.1 (Sanskrit + translation) once during onboarding, without Shravan. It needs internet; offline it shows a "check your connection" line. |
| Demo verses | `DemoVerses` in `onboarding_demos.dart` | Swiping: 2.20 to 2.23. Trainer: 2.47, hidden words picked by the trainer's own rule. |
| Tour wording (reviewed: false) | welcome screen, `onboarding_demos.dart` | "One swipe, one verse", "Learn shlokas by heart", "Listen to every shloka", the streak lines, the "SADHAK" / "SHRAVAN" badges. No prices or buy buttons (v3: no launch-time upsells). |

## Home, trainer and text size (2026-11-23)

| Item | Where | What to check |
| --- | --- | --- |
| Home layout | `lib/features/home/` | Removed: date, EN/हि toggle, search button, streak chip, Continue reading card and the "Continue at …" button (search stays in the Gita tab and "See all"). Added: "Hi, {first name}" / "How are you?", the Sadhak and Shravan banners, short feeling cards. |
| Auto-sliding plan banners | `home_extras.dart` (`PlanBanners`) | Owner request. Note the v3 rule "no launch-time or timed upsells": the banners sit on Home and slide every 4 s (not under reduced motion), but they never pop up or block anything. Confirm this is fine with you. Owners of a plan see "Open" / "Listen" instead of "Explore". |
| Feeling words (reviewed: false) | `homeFeelings` in `home_extras.dart` | Peace, Stress, Confusion, Sadness, Anger, Fear, Lonely, Motivation, Grief, Doubt; each opens the dataset theme. Hindi readers see the dataset's Hindi theme titles. |
| "3D" icons | `Icon3D` in `lib/core/design/tactile.dart` | Drawn in code (gradient tile, gloss, coloured shadow). Supply real 3D artwork if you want rendered icons. |
| Trainer word bank | `lib/features/trainer/word_bank.dart` | Steps 2 to 4 now fill blanks from 3D word buttons in reading order, the same as the onboarding demo. A wrong word shakes and counts as one "help". Tapping a blank still reveals it. Step 5 (recite) is unchanged. |
| Default text size | `defaultTextScaleStep` in `lib/domain/models/app_settings.dart` | Now step 2 of 5 ("small", 0.92) instead of the middle. People who never changed it get the smaller size after updating. |

## English text from vedabase.io (2026-11-24)

English now comes from vedabase.io (`tool/fetch_vedabase_io.py`, `tool/convert_vedabase_io.py`, then `dart run tool/import_vedabase.dart --english=io`). Hindi still comes from vedabase.cc. Full list of changed verses: `docs/vedabase-io-changes.md`.

| Item | Where | What to check |
| --- | --- | --- |
| Edition change | `assets/scripture/` | vedabase.io has the revised wording (e.g. 2.20 "neither birth nor death at any time"); translations changed in 526 entries and purports in 580. Read a few verses you know well. |
| Devanagari visarga | 333 entries, e.g. 1.1 `युयुत्सव:` | vedabase.io uses an ASCII colon `:` where the visarga `ः` belongs. Kept as the source has it: owner decision (2026-11-24) to keep vedabase.io's Devanagari unchanged. |
| Split verses | 17.8, 17.9, 17.10, 18.13, 18.14, 18.36, 18.37 | vedabase.io gives these their own entries (vedabase.cc grouped them). They have no Hindi, because vedabase.cc's Hindi is per group and is not split by hand. Saved bookmarks/notes on the old group IDs open at the first verse. |
| Theme remap | `assets/search/themes.json`, `docs/theme-review.csv` | Food, health → 17.8 (was 17.8-10); happiness → 18.36 (was 18.36-37). `reviewed: false`. |
| Credit wording | `store/listing.md`, `store/app-store-listing.md`, `docs/app-review-notes-submit.txt`, in-app About (from `chapters.json`) | Now names vedabase.io (English) and vedabase.cc (Hindi). Paste the new listing text into both stores. |

## Apple Watch companion (2026-11-25, docs/PRD_v10.md)

Built and compiled; nothing here has run on a real watch or a watch simulator yet (this Mac has no watchOS simulator runtime).

| Item | Where | What to check |
| --- | --- | --- |
| Signing | Xcode, targets GitaWatch and GitaWatchWidgets | Automatic signing must create the two new App IDs (`com.onescrollgita.app.watchkitapp`, `.watchkitapp.widgets`) with the App Group `group.com.onescrollgita.app`. Open Runner.xcworkspace once, select each target, and let Xcode fix signing. |
| Install | paired iPhone + Apple Watch (watchOS 10+) | Install the iPhone app from Xcode or TestFlight; the watch app appears in the Watch app on the phone (or installs on its own if "Automatic App Install" is on). |
| Sync | watch Home, Bookmarks, Continue Reading | Bookmark a verse on the phone: it appears on the watch within seconds while both are near, or the next time the watch app opens. Read a verse on the phone: Continue Reading follows. Switch the phone to Hindi: watch translations switch. |
| Phone away | Airplane Mode on the phone | The watch still opens Today, Random, cached Bookmarks and Continue Reading. |
| Now Playing | Shravan on the phone, watch Now Playing | Play/pause and skip work from the watch; the title shows. |
| Complication | watch face edit | "Verse of the Day" appears in circular, rectangular, inline and corner slots; it shows the same verse as the phone; it changes after midnight; tapping it opens today's verse. |
| Devanagari | verse screen | Sanskrit and Hindi render in the watch's system Devanagari font and read comfortably at default and large text sizes. |
| Watch name | watch app grid | Shown as "Gita" (short to fit). Say if you want "One Scroll Gita". |
| Store listing | App Store Connect | The watch app ships inside the iOS app; add Apple Watch screenshots and decide whether to mention it in the listing. |
| Simulator runs | `flutter run` | With a watch app in the project, Flutter needs a device ID for simulator builds: use `flutter run -d <simulator id>`; plain `flutter build ios --simulator` stops with "A device ID is required". |

## Account backend (2026-11-25, docs/PRD_v9.md V9-3)

| Item | Where | What to check |
| --- | --- | --- |
| Privacy policy | account section | It now also needs: purchase status, renewal and refund details from the stores; store notification history (kept a year); the Apple sign-in token kept only to revoke it on deletion. Owner wording. |
| Store labels | App Store privacy, Play Data safety | Still email, name, user ID, purchase history; confirm nothing else is needed for the server checks. |
| Apple on Android | `APPLE_ON_ANDROID` | Off by default. Turn on only after docs/auth-setup.md 3b, and renew the Apple secret key every 6 months. |
| Not run for real | Edge Functions | Type-checked and unit-tested only. Nothing has called Apple's or Google's APIs yet: test with a sandbox purchase, a Play test notification and an account deletion. |

## Notification fixes and more messages (2026-11-25)

Users reported not getting reminders. Code fixes: reminder channels are now high importance (banner and lock screen; the old channels only showed a status-bar icon), the plugin setup is safe to call twice and retries after a failure, and a failed schedule rebuild keeps the previous schedule instead of leaving nothing.

| Item | Where | What to check |
| --- | --- | --- |
| New messages (reviewed: false) | `assets/messages/messages.json` | 125 new messages, English and Hindi: invite-0153 to 0182, reflection-0121 to 0150, streak-risk-0103 to 0127, comeback-0081 to 0105, lead-in-0021 to 0035. Check tone and Hindi. |
| Existing Hindi | `streak-risk-0018` | The Hindi body leaves out the day number ({streak}) that the English has. Harmless; change it if you want them to match. |
| New screen text (reviewed: false) | `lib/features/reminders/reminders_screen.dart` | Shown when reminders are on but notifications are blocked in phone settings: "Notifications are turned off for this app in your phone settings, so reminders cannot arrive. Allow notifications there to get them again." |
| Android channels | system notification settings | After updating, the app shows new "Daily reading reminder", "Streak nudges" and "Verse of the day" channels and removes the old ones. A channel the user had switched off stays off. Check on a phone that reminders now pop up as a banner. |
| Reminders off by default | first launch | The "Remind me at…" step was removed from first launch on 2026-11-23, so new installs get no reminders unless they find Profile > Reminders. Decide whether to offer reminders again somewhere (likely the main reason users get none). |
| Real-device check | Android and iPhone | Still not tested on a phone (see "Real-device notifications" above). |


## Store screenshots (2026-11-26)
- `store/screenshots/slides.json`: eyebrow, title and subtitle for the 10 store
  screenshots (EN). reviewed: false. Check "Swap the scroll for a verse",
  the Shravan/Sadhak captions (paid features) and that each matches the screen.

## Play listing and screenshots (2026-11-28)

| Item | Where | What to check |
| --- | --- | --- |
| Play listing text, English and Hindi (reviewed: false) | `store/listing.md` | Every line, especially the Hindi credit line. Publish the Listen lines only once 1.2.0 with audio is live. Fix the Data safety form (account data is collected) before or with this listing. |
| Play screenshots, 8 slides (reviewed: false) | `store/screenshots/play-osg/` (made with open-screenshot-generator, project in `project/`) | Captions; the home capture shows "Hi, Devang"; captures are iPhone screens with an iOS status bar. |

## v12 (2026-11-28)

| Item | Where | What to check |
| --- | --- | --- |
| Review prompt timing (reviewed: false) | `docs/PRD_v12.md`, `lib/domain/review_prompt.dart` | 3-day streak, max 3 asks, 120 days apart. Test on an internal-testing build from Play. |
| Edge-to-edge | `MainActivity.kt` | Check status/nav bar areas on Android 14 and 15+ before release. |
| Custom store listings (3, saved, not submitted) | Play Console > Store listings | Hindi, audio and As It Is keyword listings. Submit after today's listing review is approved. |
| Promo video (reviewed: false) | `store/video/promo-play-2026-11-28.mp4` | Upload to YouTube (unlisted or public), then paste the link in the listing Video field. |
| Review replies and featuring pitch (reviewed: false) | `docs/play-outreach-drafts.md` | Approve before they are posted. |

## v13 prototype: cinematic first launch

| Item | Where | What to check |
| --- | --- | --- |
| Scene captions (reviewed:false) | `lib/features/first_launch/welcome_screen.dart` → `_captions` | "Kurukshetra · before dawn", "Arjuna lowers his bow", "Time stands still", "Krishna begins to teach", "Listen". |
| Whole prototype | `docs/PRD_v13.md` | Approve the look, the art choice and the swipe on a real phone before release. |

## Pricing change, 2026-11-29 (reviewed: false)

- Listen unlock card: "Chapter 1 is free to hear. Every chapter with Shravan."
- App Store, `sadhak_monthly` display name and description: "Sadhak Monthly" /
  "Shloka trainer, notes and journal, month by month."
- Release notes draft (both stores): "New monthly plans: Sadhak and Shravan are now ₹79 a month or
  ₹499 a year. Chapter 1 of Shravan is free to hear."
- Play release notes, hi-IN: "नए मासिक प्लान: साधक और श्रवण अब ₹79 प्रति माह या ₹499 प्रति वर्ष।
  श्रवण का पहला अध्याय मुफ़्त सुनें।" (en-GB uses the English line above.)

## v13 first launch: the Kurukshetra journey (2026-11-29, docs/PRD_v13.md revision 2)

| Item | Where | What to check |
| --- | --- | --- |
| Journey wording (reviewed: false), D7 | `lib/features/first_launch/welcome_screen.dart` | "Kurukshetra." / "Before dawn, two armies wait." / "Scroll to begin"; "Between them, one chariot." / "A warrior who cannot go on."; "And Krishna begins to speak."; "The song of God." / "N verses, one conversation." (N counted from the dataset); "Hear it." / "The Gita begins with this verse."; "Read it." / "Slowly, once."; "Come back tomorrow." / reminder sentence / "I'll come back on my own". English only for now. |
| Opening verse, D1 | same file | 1.1 is heard and read (and counts day 1). Say if you want another verse. |
| Art (reviewed: false), D2 | `lib/features/first_launch/kurukshetra_journey.dart` | Drawn in code, original, filmic (backlit silhouettes, depth of field, haze, grain): field, armies, chariot, horses, Krishna (profile, crown, peacock feather, scarf, hand raised; conch on beat 4) and Arjuna (seated, head bowed). Check the depiction feels right and respectful. Screenshots: `test/widget/screenshots/journey_contact_sheet.png`. |
| First-launch sounds (reviewed: false), D8 | `assets/sounds/conch.m4a` | Synthesised by Claude (`tool/make_first_launch_sounds.py`, no samples; it also makes a flame sound, not used). Listen on a phone. |
| Sound on a real iPhone | first launch, then Shravan | With sound on: the conch mixes with music already playing. After first launch, play Shravan and check the lock screen / Now Playing controls still work (the app resets the audio session when first launch ends). |
| Journey film | `assets/journey/` (90 frames, 5.3 MB, 1280 × 720) | From the owner's first Gemini video, landscape, dissolve cut out. Gemini's visible sparkle mark was removed (ffmpeg delogo, bottom-right) at the owner's request; the owner says Google allowed it (2026-11-29). Keep that permission on file. Google's invisible SynthID watermark remains. Check the scrub on a real phone. |
| Free preview verse 2.47 (owner, 2026-11-29) | `previewVerseId` in `lib/application/audio_providers.dart` | Everyone hears 2.47 once in first launch, without Shravan. Check the audio host has chapter 2's recordings, and that a free chapter 2 sample fits the pricing note ("Chapter 1 is free to hear"). |
| Notification pop-up in first launch (owner, 2026-11-29) | `welcome_screen.dart` `_finish` | The system's permission pop-up appears straight after Read, with no screen of our own first. iOS asks only once: a "Don't Allow" can only be changed in iPhone Settings. |

## v15 onboarding (2026-11-29, docs/PRD_v15.md) (reviewed: false)
- "What brings you here?" answers and their themes (`lib/domain/first_launch.dart`):
  Feeling anxious → `stress` (first verse 2.14), Lost my way → `confusion` (2.7),
  Grieving someone → `loss-of-loved` (2.11), Looking for purpose → `purpose` (7.19),
  Just curious → 2.47. The verse is each theme's first verse in `assets/search/themes.json`,
  whose mappings are themselves still reviewed:false.
- The feeling step's sentence: "Your first verse will speak to it."
- First streak moment under Read: "Come back tomorrow for day 2."

## v16 verse links (2026-11-29, docs/PRD_v16.md) (reviewed: false)
- Web page `web_link/v/index.html`: "A verse for you", "Read it, and hear it, in the app.",
  "Open in One Scroll Gita", "Get the app", the Instagram hint, and the preview text
  "A verse from the Bhagavad-gītā · One Scroll Gita" / "Open this verse in One Scroll Gita:
  the Bhagavad-gītā, one verse at a time."
- Story share note: "Link copied. Add it to your story with the link sticker."

## App Store search update (2026-11-30)
- `store/app-store-aso-2026-11-30.md`: English keywords, Hindi keywords, Gita Jayanti In-App Event text (English and Hindi). reviewed: false.
- Custom product page promotional text (English and Hindi, 3 pages) in `store/app-store-aso-2026-11-30.md`. reviewed: false.

## Listen what you feel (owner, 2026-11-30) (reviewed: false)

| Item | Where | What to check |
|---|---|---|
| Feeling playlists | `lib/features/listen/feelings.dart`, verses from `assets/search/themes.json` | Each feeling plays the shlokas its situation-search theme already lists (picked from the dataset text, still reviewed:false). Check every theme's verses suit listening as a playlist. Chapter 1 shlokas are free; the rest show a lock and need Shravan. |
| Feeling pictures | `assets/feeling_art/` (720 px JPG copies of `assets/Listen/`) | Made smaller so the app does not grow by 9.5 MB. Only peace, stress, confusion, anger and motivation have pictures; other feelings show their name on warm colours. `assets/Listen/` is not bundled. |

## First launch slides (owner, 2026-11-30) (reviewed: false)

| Item | Where | What to check |
|---|---|---|
| Slide words | `onboardingSlides` in `lib/features/first_launch/onboarding_screen.dart` | Four titles and lines written for the owner's photos: welcome, hearing, scrolling, Sadhak verse filling. Check the wording and that each matches what the app does. |
| Slide photos | `assets/onboarding/` (1080 × 1920 JPG copies of "assets/916 ratio photos for onboarding") | The originals are 18 MB each and are not bundled. Photos are cropped to fill each screen and keep their upper part in view. |
| Old journey removed | git history (welcome_screen.dart, kurukshetra_journey.dart and its parts) | The Kurukshetra film, "What brings you here?", the first verse read and the Day 1 flame are gone from first launch. `assets/journey/` and the first-launch sounds are still bundled but unused; they can be dropped to make the app smaller. |
- iOS 1.1.3 What's New (English and Hindi), entered in App Store Connect 2026-12-01. reviewed: false.
- iOS 1.1.4 What's New (English and Hindi, Gita Jayanti + Hindi language + honest-rating line) and new English keywords, saved in App Store Connect 2026-12-03. Text in store/ios-free-growth-2026-12-03.md. reviewed: false.

## v18: Mac app (draft spec, nothing built)

| Item | Where | What to check |
| --- | --- | --- |
| Mac App Store listing | `store/` (when drafted) | Description, keywords and screenshots for the Mac. reviewed: false. |
| Notch panel and App Review | `docs/PRD_v18.md` section 4 | Decide if the notch panel is worth the review risk; v18 can ship without it. |
| Mac labels | `macos/Runner/Mac/MacBridge.swift` (`MacStrings`), `lib/features/mac/mac_settings_screen.dart`, `lib/app/mac_menus.dart` | Menu bar, notch, sidebar, Settings → Mac and menu wording. English only. reviewed: false. |
| Mac Profile subtitle | `lib/features/profile/profile_screen.dart` | "Saved on this Mac only" on the Mac Profile. reviewed: false. |
| Mac signing | Apple developer account | Add the macOS platform to the `com.onescrollgita.app` App ID (Sign in with Apple, App Group) so a signed Mac build can use Apple sign-in, the App Group and purchases. |
| Hindi text repeats in the dataset | `assets/scripture/chapter_03.json`, `chapter_08.json`, `chapter_11.json` | The imported Hindi translation of 3.40 is the text of 3.41, 8.20 is the text of 8.21, and 11.24 is the text of 11.25. The Hindi recordings are right; the source/import needs fixing (not edited by hand). |
| Hindi listen labels | `lib/features/listen/chapter_player_screen.dart` | "Language", "हिन्दी · Hindi", "Coming soon", "Hindi only", "Sanskrit + Hindi", "Hindi translation". reviewed: false. |
