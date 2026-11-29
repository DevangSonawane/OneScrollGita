# Gita App: v15 PRD (onboarding: feeling, growing panel, first streak)

Nov 29, 2026 · owner: @Devang · status: **all stages built, not checked on device**

Owner picks (2026-11-29) from a list of onboarding ideas: 1, 2 and 5. The
Kurukshetra film (PRD_v13) stays as it is. The owner can revert from git
if it doesn't feel right. Not doing: the reminder-time step, language preview,
widget offer, sign-up in the panel.

Scripture rules in `CLAUDE.md` apply in full: the first verse is dataset
text, chosen through the bundled situation themes (`assets/search/themes.json`),
never from memory. Reading text sits on the paper panel only, never on glass
or the film.

## 1. "What brings you here?"

| Item | Value |
| --- | --- |
| Where | A new panel step between Hear and Read. |
| Asks | "What brings you here?" with four answers and a quiet fifth: Feeling anxious · Lost my way · Grieving someone · Looking for purpose · *Just curious*. |
| Then | Tapping an answer glides to Read. Read shows that answer's first verse, with the theme's title from the dataset above it (for example "Stress and anxiety"). "Just curious", or scrolling on without choosing, keeps 2.47. |
| Map | Feeling anxious → `stress`, Lost my way → `confusion`, Grieving someone → `loss-of-loved`, Looking for purpose → `purpose`. The verse is the theme's first verse. A missing theme falls back to 2.47. |
| Review | The answer wording and the answer→theme map are written content: `reviewed:false`, listed in `docs/review-needed.md`. |
| Stored | The answer stays on the phone (`firstIntent`). Nothing is sent anywhere. |
| No Skip | Still none (owner, 2026-11-22). "Just curious" is an answer, not a skip. |

## 2. The panel grows from a pill

| Item | Value |
| --- | --- |
| What | On "The song of God." a small paper pill, "Hear it", sits at the foot of the screen in place of the chevron. Scrolling on (or tapping the pill) grows the pill into the paper panel: its width, height and corners ease from the pill to the panel, and the panel's contents fade in once it is mostly open. Scrolling back shrinks it to the pill again. |
| Look | The same warm paper as the panel. No glass: the panel holds reading text. |
| Reduced motion | No growing: the pill shows on the conch beat, and the panel is simply there on Hear. |

## 3. Your first streak, in the panel

| Item | Value |
| --- | --- |
| What | After "I have read it", a flame lights above the Continue button with "Day 1. A beginning." and "Come back tomorrow for day 2." A soft haptic. |
| Motion | The flame scales and warms in once (none with reduced motion). |
| No double | The top streak pill doesn't show during first launch, because the panel shows the moment instead. The day still counts as before. |
| Review | "Come back tomorrow for day 2." is new written content: `reviewed:false`. |

## 4. Stages

- [x] 1. Feeling step (section 1; tests)
- [x] 2. Growing panel (section 2; tests)
- [x] 3. First streak in the panel (section 3; tests)
- [ ] Check on the owner's iPhone
