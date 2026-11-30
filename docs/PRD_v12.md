# Gita App: v12 PRD (Store growth: review prompt, edge-to-edge)

Nov 28, 2026 · owner: @Devang · status: **built, not released**

Owner request (2026-11-28): "do everything possible in Play Console for 1M+
downloads, without paying" → includes the in-app review prompt and the Play
Console edge-to-edge recommendation. Extends all earlier PRDs; scripture
rules in `CLAUDE.md` still apply in full.

## 1. In-app review prompt

| Item | Value |
| --- | --- |
| Package | `in_app_review` (official store sheets: Google Play In-App Review, SKStoreReviewController). The store shows and rate-limits the sheet; the app makes no network call of its own and never learns the rating. |
| When | When the daily "Good work" streak popup closes (a calm, happy moment), only if the reader has read on at least 2 different days (not necessarily in a row) and at least 10 verses in all. Owner, 2026-11-30: was a 3-day streak, which almost no one reached. |
| How often | At most 3 asks ever, at least 90 days apart (was 120). The ask is recorded before the request, so a failure never leads to repeated asks. |
| Never | At launch, during reading or listening, on a timer, behind a paywall, or with a custom "Do you like the app?" gate. |
| Code | `domain/review_prompt.dart` (rule), `data/platform/store_review.dart`, `application/review_providers.dart`, hook in `features/streak/streak_popup.dart`. |
| Tests | `test/domain/review_prompt_test.dart`, `test/application/review_prompt_controller_test.dart`. |

## 2. Edge-to-edge (Play Console recommendation on release 12)

Android 15 draws apps targeting SDK 35 edge-to-edge. `MainActivity` now calls
`WindowCompat.setDecorFitsSystemWindows(window, false)` so every Android
version behaves the same; Flutter screens already pad with SafeArea/MediaQuery.
Adds `androidx.core:core-ktx`.

## 3. TODO

- [x] Review rule, store wrapper, controller, popup hook, tests
- [x] Edge-to-edge call in MainActivity; debug APK builds
- [ ] Check on a real Android 14 and Android 15+ phone: status bar and nav bar areas, keyboard on search, player controls above the gesture bar
- [x] Retune: second reading day, 10 verses, 90 days apart (owner, 2026-11-30)
- [ ] Check the review sheet on an internal-testing build (Play shows it only for builds installed from Play)
- [ ] Ship in the next release (bump build number; upload bundle by hand)
