# Gita App: v13 PRD (First launch: the Kurukshetra journey)

Nov 29, 2026 · owner: @Devang · status: **revision 3: film player built, waiting for the owner's video; not yet checked on a real phone**

Owner request (2026-11-29, revision 2): "take the user as an experience":
one scroll that moves from a distant view of Kurukshetra, where Krishna is
teaching Arjuna, in close to Krishna; then hearing and reading; then the
reminder; then sign-in. Original art (not the chapter paintings). No diya,
no doubt cards. The conch can be reused: Krishna blows it. Extends all
earlier PRDs. Scripture rules in `CLAUDE.md` still apply in full.

History: revision 1 (same day) was a step flow over the chapter paintings
with doubt cards and a hold-to-light diya. Its rule, diya and doubt code
were removed; the sounds (`assets/sounds/`, `audioplayers`, D8) and the
haptics helper stay.

## 1. What this overrides

| Earlier rule | v13 revision 2 |
| --- | --- |
| v5 section 4 + owner note 2026-11-23: feature tour (numbers, first verse, swipe demo, Sadhak demo, Shravan 1.1, sign-in) | The journey in section 3. |
| First verse = today's daily verse | The first verse heard and read is 1.1, the opening of the Gita. Reading it counts day 1 under the existing qualifying-read rule. |

Unchanged: no Skip (every beat is reached by scrolling or its button), the
user can always scroll back, language follows the phone, no prices or buy
buttons (v3: no launch-time upsells), sign-in last and required (owner
2026-11-22).

## 2. Feel

- One vertical scroll, snapping beat to beat. The finger drives the camera:
  scrolling slowly moves it slowly. Nothing plays on a timer.
- Premium: painterly silhouettes in dawn light, slow parallax, dust in the
  air, few words per beat, generous space.
- About 45 seconds for a user who doesn't stop.

## 3. The beats

| # | Scene (camera) | Words (reviewed: false) | Action |
| --- | --- | --- | --- |
| 0 | Far: the plain before dawn, two armies under an indigo sky, a small chariot between them with a faint glow | "Kurukshetra." / "Before dawn, two armies wait." | Scroll hint |
| 1 | Moving in: the armies part to the sides, banners lift, the sky warms | "Between them, one chariot." / "A warrior who cannot go on." | Scroll |
| 2 | Close on the chariot: Arjuna seated, head bowed, bow laid down; Krishna standing, hand raised, teaching; the sun rises behind them | "And Krishna begins to speak." | Scroll |
| 3 | Krishna raises the conch; rings of light open from it | "The song of God." / "700 verses, one conversation." (700 counted from the dataset) | Conch sound (if sound on) and one heavy haptic, once |
| 4 | The scene stays above; a paper panel rises | "Hear it." + the 1.1 recording card (Sanskrit, play) | Play (needs internet; offline says so) |
| 5 | Same, panel | "Read it." + verse 1.1 in full (Sanskrit, transliteration, translation) | "I have read it" counts day 1 |
| 6 | Same, panel | "Come back tomorrow." / reminder sentence | "Remind me at …" or "I'll come back on my own": finishes |
| 7 | Sign-up (v9), its own page, heading "Keep your journey safe", breathing lotus | | Sign in |

- Reading text is only ever on the solid paper panel, never on the art.
- A thin progress line on the right edge shows where the user is.
- Speaker toggle top right, off by default, first launch only (D8).

## 4. Art

- Painted in code (`CustomPainter`), original, no image files: sky gradient
  that warms with the scroll, sun, far hills, army rows with spears and
  banners (fixed seeds, so every frame is the same), the chariot with its
  wheel, canopy and flag, horses, and the two figures as silhouettes with a
  gold rim light. Krishna: crown with a peacock feather; Arjuna: seated,
  head bowed.
- The camera is a zoom and a focus point per beat, eased between beats.
- Colours and timings live in design tokens.

### Art pass 2 (owner, 2026-11-29: "it looks like SVG")

- Filmic rendering: the figures are backlit by the sunrise (deep shadow,
  soft glowing edge, a hot rim, warmth wrapping the top), more detail
  (Krishna in profile with long curls, tall crown with side points, scarf
  and sash lifting in the wind, garland, dhoti pleats, a fine peacock
  feather; Arjuna's hair, armour, quiver with arrows, strung bow; horses'
  manes and tails in strands, harness and bell; carved chariot with tassels).
- Depth of field (the background softens when close; grass at the lens is
  out of focus), haze and dust over the field, lit clouds, sun bloom and
  god rays, lens flare, bokeh, colour grade, moving film grain.
- Photoreal people can't be drawn in code; silhouettes against the sun
  are the deliberate choice. Painted or photographic layers can replace
  them later behind the same camera.

### Panel and sign-in

- Hear, Read and the reminder share one paper panel that rises with the
  scroll, swaps its contents once the user is past halfway, and eases its
  height to fit (the reminder panel is short, so the chariot shows above).
- Sign-in (step 7) sits on the same dawn scene: Krishna and Arjuna above,
  the paper panel rising with "Keep your journey safe", the benefits and
  the sign-in buttons. At large text the whole panel scrolls.

### Revision 3 (owner, 2026-11-29): a generated 3D film

- "The characters still look SVG; I can generate a video." The owner
  generates one continuous video (brief: `docs/journey-film-brief.md`).
  `tool/make_journey_frames.sh` cuts it into `assets/journey/frame_NNN.jpg`
  and `JourneyFilm` (`features/first_launch/journey_film.dart`) scrubs the
  frames with the scroll over beats 0–3, holding the last frame for 4–6.
  Frames are decoded on demand (a small window is kept). Without frames
  the painted scene shows, so nothing breaks.
- Sign-in is its own page again (as before the journey), without step
  dots, with the lotus breathing slowly in a warm glow (still with reduced
  motion). The journey ends at the reminder.

### Revision 3b (owner, 2026-11-29): the film in a cinematic frame

- Gemini makes landscape video only, so the film is never cropped: the
  whole 16:9 frame sits as wide as the screen allows (up to 42% of its
  height), with the same frame blurred and darkened filling the rest of
  the screen. Story beats: the film and its words are centred together;
  from beat 3 to 4 the film glides to the top and the panels rise below it
  (never over it, unless the space left is under 280 pt). A thin scrubber
  under the film shows progress.
- Checked on six screen shapes (small iPhone, iPhone, 20:9 Android,
  foldable, iPad portrait and landscape) and at text size 2.0:
  `test/widget/journey_screens_test.dart`.
- Bundled frames: the owner's first Gemini video, landscape 1280 × 720,
  with the dissolve before the close-up (6.68–7.3 s) cut out and Gemini's
  visible mark removed (owner: Google allowed it, 2026-11-29); 90 frames,
  5.3 MB.

### Owner test on iPhone (2026-11-29)

- Hear and Read use **2.47**, Krishna's words, not 1.1 (owner). The free
  preview recording is now 2.47; Read counts day 1 on 2.47.
- Hear and Read must fit without scrolling: Hear is the play button and
  the verse number; Read is Sanskrit and translation (no transliteration).
- The reminder page is gone: after Read, "Continue" asks for notifications
  with the system's own pop-up (owner), then sign-in. Allowing turns on the
  daily reminder (time and switch in Profile).
- Sign-in only shows to someone not signed in (PRD_v9). "Reset all saved
  data" keeps the account signed in, so to see first launch with sign-in:
  sign out (Profile), which also restarts first launch.

## 5. Motion, sound, accessibility

- Reduced motion: no continuous camera; each beat shows its own still frame
  with a cross-fade; no dust drift, no rings, no ambient movement.
- Haptics: the conch (heavy, once) and a light tick as each beat settles.
- Sound: the conch on beat 3 (if sound is on). Turning sound on at the
  conch beat plays it. Mixes with other audio; the audio session goes back
  to normal playback when first launch ends.
- Text scale 2.0: the panels scroll inside; buttons stay reachable. Touch
  targets at least 48 dp. The scene is decorative and hidden from screen
  readers; every beat's words are read out.

## 6. Code

| Area | Files |
| --- | --- |
| Screen | `features/first_launch/welcome_screen.dart` (vertical `PageView`, beats) |
| Art | `features/first_launch/kurukshetra_journey.dart` (painter + camera) |
| Hear | `features/first_launch/listen_card.dart` (the 1.1 card, from the old tour) |
| Sound, haptics | `data/platform/cinema_sounds.dart`, `features/first_launch/cinema_feel.dart` |
| Tests | `test/widget/cinematic_onboarding_test.dart`, `test/widget/first_launch_feel_test.dart`, `test/widget/app_flow_test.dart` |

## 7. Owner decisions

- **D1** Opening verse: 1.1 (heard and read). Say if you want another.
- **D2** Art: drawn in code (this revision). Commission paintings later if wanted.
- **D7** All new wording (English; Hindi to come), reviewed: false.
- **D8** Decided: `audioplayers`; sounds synthesised in
  `tool/make_first_launch_sounds.py` (listen and approve).

## 8. Stages

- [x] R2-1: Art painter and camera, with screenshots
- [x] R2-2: Scroll journey screen, beats 0–6, sign-up heading restored
- [x] R2-3: Sound, haptics, reduced motion, text scale 2.0
- [ ] R2-4: Tests, analyze, check on a real iPhone and Android phone
