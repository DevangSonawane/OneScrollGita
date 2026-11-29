# Gita App: v14 PRD (Now Playing cover, motion, streak widget, StandBy, Spotlight)

Nov 29, 2026 · owner: @Devang · status: **all stages built, not checked on device**

Owner picks (2026-11-29) from a list of UI and system ideas: animated SF
Symbols, a streak widget, StandBy, a playable Listen widget, Spotlight, and a
fix for the missing cover in the Dynamic Island and on the lock screen.
Turned down: chapter progress, reading time, single-verse image cards, year
in review, changes to the player screen. Later (owner, 2026-11-29): glass bottom sheets
and search in the tab bar. Added the same day: the morphing reader bar
(section 7).

Extends all earlier PRDs. Scripture rules in `CLAUDE.md` apply in full:
widgets and Spotlight show dataset text only and never shorten it by hand
(the system may truncate with "…" where space runs out, as the daily verse
widget already does). No network, no analytics. Listening access still goes
through `canListen`; widgets never decide access (PRD_v11).

## 1. Now Playing cover (bug fix)

| Item | Value |
| --- | --- |
| Problem | Lock screen, Control Center and the Dynamic Island showed Shravan with no picture: the `MediaItem` had no `artUri`. |
| Fix | `data/audio/now_playing_art.dart` copies the chapter's cover (`assets/chapter_art/chNN.jpg`) once into the app support folder and passes it as a `file://` `artUri`. Summary tracks (`summary-N`) use their chapter's cover. If the copy fails the audio still plays, without a picture. |
| Tests | `test/data/now_playing_art_test.dart`. |

## 2. Animated SF Symbols (iOS 26 native views only)

System symbol effects, which already respect Reduce Motion:

- Streak pill: the flame does one bounce when the pill appears.
- Tab bar: not possible. UIKit has no public way to animate a tab item's
  symbol; iOS 26 already animates the glass selection itself.
- Native "…" verse menu and glass buttons: no change (menus animate already).
- Listen: tapping a locked chapter makes its lock wiggle once before the
  paywall opens. The card is Flutter, so this is a Flutter wiggle through
  the `Motion` helper (none with reduced motion).

## 3. Streak widget

| Item | Value |
| --- | --- |
| Sizes | Home Screen small; Lock Screen circular, rectangular and inline; a Control Center control showing "4-day streak" that opens Profile (owner, 2026-11-29). iOS only for now. |
| Shows | The flame, "4-day streak" (or "Read a verse to begin"), and the last 7 days as dots (small and rectangular only). |
| Tone | Calm, as in PRD_v2: never "you will lose it", no red, no countdown. |
| Data | The app writes current streak and the 7-day pattern to the shared app group whenever the streak changes (same route as the daily verse widget). No scripture text. |
| Tap | Opens Profile. |

## 4. StandBy

The daily verse small widget gets a StandBy layout: when iOS shows it in
StandBy (phone charging on its side), it uses larger text and no card
background. iOS adds its own red night tint. Same dataset text and
reference as the normal widget.

## 5. Playable Listen widget

| Item | Value |
| --- | --- |
| What | The Listen widget's Play disc becomes a real button (an App Intent) instead of opening the app. |
| When it plays in place | Only while Shravan audio is already loaded in the app (the app has checked access). Then the button plays or pauses, and the icon shows the state. |
| Otherwise | It opens the app at Start Listening, as today, so the app decides: play, or the paywall. |
| Never | The widget never sees purchase data and never starts audio the app has not allowed. |

## 6. Spotlight

| Item | Value |
| --- | --- |
| What | Every verse is in iPhone search: typing "2.47", "BG 2.47" or words from a translation shows the verse; tapping opens it in the reader. |
| Content | Title "Bhagavad-gītā 2.47"; description is the dataset's English translation (and Hindi, when the reading language is Hindi). |
| How | Core Spotlight, indexed on the phone by a small Swift bridge in Runner after import data loads; re-indexed only when the dataset version changes. No network. |
| Opens | `gitaapp://open/verse?id=bg-02-047`, the link the daily verse widget already uses. |

## 7. Morphing reader bar (iOS 26)

| Item | Value |
| --- | --- |
| What | At the top of a chapter the reader shows its three glass controls (chapter, summary, EN \| हि). While the reader scrolls down they melt into one small glass pill with the verse number ("2.47"); scrolling back up, or reaching the top, splits them again. |
| How | The existing native reader bar (`NativeReaderBarView`, one `UIGlassContainerEffect` group) animates between the two layouts, so the glass merges the system way. Tapping the small pill expands it again. |
| Fallback | Android, older iOS, simplified glass: the current Flutter bar, unchanged. |
| Reduced motion | A cross-fade instead of the merge. |

## 8. Android streak widget (owner, 2026-11-29)

| Item | Value |
| --- | --- |
| Where | Android home screen widget (2×2, resizable) and a Quick Settings tile "Streak". Android has no lock screen widgets on phones, so the tile stands in for Control Center. |
| Shows | Same as iOS (section 3): flame, "4-day streak" or "Read a verse to begin", and the last 7 days as dots. The tile shows "4-day streak" as its subtitle. |
| Data | The same `streak_days` the iOS widget reads; the widget counts the streak itself with the app's rule, and refreshes at midnight. |
| Tap | Opens Profile (`gitaapp://open/profile`). |

## 9. Glass "Go to verse" sheet (iOS 26)

Owner, 2026-11-29: try the chapter and verse picker in Liquid Glass without
losing the app's calm, paper-like feel.

| Item | Value |
| --- | --- |
| What | The Go to verse sheet floats as one native glass panel (`UIGlassEffect`, tinted with the app's surface so it stays warm and readable), inset from the screen edges like iOS 26's own sheets. The reader shows softly through it. |
| Not glass | Everything inside stays as today: solid chapter cards, verse chips, the reference box. One glass surface only, no glass on glass, no scripture text on glass. |
| Fallback | Android, older iOS, simplified glass: the current solid sheet, unchanged. |
| Scope | Go to verse only. Other sheets (summary, word meanings) can follow if the owner likes it. |

## 10. Stages

- [x] 1. Now Playing cover (section 1; tests)
- [x] 2. Animated symbols (section 2; tests)
- [x] 3. Streak widget (section 3; tests)
- [x] 4. StandBy layout (section 4)
- [x] 5. Playable Listen widget (section 5; tests)
- [x] 6. Spotlight (section 6; tests)
- [x] 7. Morphing reader bar (section 7; tests)
- [x] 8. Android streak widget and tile (section 8)
- [x] 9. Glass Go to verse sheet (section 9; tests)
- [ ] Check each on the owner's iPhone
