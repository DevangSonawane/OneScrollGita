# First-launch film: what to generate (PRD_v13 revision 3)

One continuous video. The app cuts it into frames and the user's scroll
plays it forward and back, like a camera move. Text and the paper panels
sit on top, so the video itself must have **no text**.

## Format

- Vertical 9:16, at least 1080 × 1920, 24 or 30 fps.
- 8 to 10 seconds, **one continuous shot**: no cuts, no fades, no shake.
- A slow, steady camera move forward (dolly or drone push-in). Even speed.
- Photoreal or high-end 3D (Unreal Engine look), cinematic, golden hour.
- No text, captions, logos or watermarks. Licensed for use in a paid app.

## The shot, start to end

| Time | What the camera sees | Matches |
| --- | --- | --- |
| 0–2 s | High wide view of Kurukshetra before dawn: a vast plain, two great armies facing each other with banners, mist low on the ground, deep blue sky with the last stars. One ornate chariot with four white horses stands alone between the armies, small in the centre. | "Kurukshetra. Before dawn, two armies wait." |
| 2–4.5 s | The camera glides down and forward toward the chariot; the armies slide out of frame to both sides; the sky begins to warm. | "Between them, one chariot." |
| 4.5–7 s | The chariot fills the frame, sun rising behind it. Arjuna sits in the chariot, head bowed, his bow laid down. Krishna stands at the front as charioteer, turned toward Arjuna, right hand raised, teaching. | "And Krishna begins to speak." |
| 7–9 s | Closer on Krishna, backlit by the rising sun, golden rim light, dust in the air. He lifts the conch (Panchajanya) to his lips. | "The song of God." |

**Last frame** (it stays on screen behind Hear, Read and the reminder):
Krishna's head, crown and conch in the **upper 40%** of the frame; the
lower 60% calmer (the chariot, the sky glow), because a panel covers it.

## Depiction

Traditional and respectful: Krishna blue-skinned, peacock-feather crown,
yellow silk (pitambara), garland; Arjuna a warrior prince in armour with
his bow Gandiva; white horses; a saffron flag on the chariot. Faces
consistent through the shot.

## Prompt you can paste (revision 2, after the first Gemini video)

The first video (horizontal, 1280 × 720) told the story well. Cropped to
portrait it is in the app as a preview, but it is soft on a phone (only
406 px wide) and has a dissolve before the close-up, which shows as a
double image while scrolling. This version fixes that:

> Vertical 9:16 video, 1080×1920, 10 seconds, ONE continuous shot with NO
> cuts, NO dissolves, NO transitions: a single slow, steady camera push-in
> from start to end, keeping the subject centred.
> Start: wide shot before dawn over the Kurukshetra battlefield, stars
> fading, mist on the ground; two vast ancient Indian armies with saffron
> banners on both sides; in the centre, an ornate golden chariot with four
> white horses and a saffron flag, facing the camera.
> The camera glides forward toward the chariot as the sun rises behind it,
> golden light, dust in the air.
> Middle: the chariot fills the frame: Arjuna, a warrior prince in armour,
> sits with his head bowed and his bow laid down; Lord Krishna, blue-
> skinned, peacock-feather crown, yellow silk and flower garland, stands
> beside him, right hand raised, teaching.
> The camera keeps moving in, without cutting, to a medium close-up of
> Krishna, head and shoulders with headroom above the crown, as he lifts a
> white conch shell to his lips, backlit by the rising sun, soft god rays.
> Hold this final pose almost still for the last second.
> Keep Krishna's face in the upper half of the frame at the end. Keep the
> important action inside the middle 80% of the width.
> Photoreal, Unreal Engine 5 quality, cinematic, shallow depth of field,
> consistent faces throughout. No text, no captions, no logo, no watermark.

If the tool only makes landscape, generate 16:9 at the highest resolution
it offers (4K if possible) with the chariot and Krishna kept in the centre
third, and the app's crop will still work.

## Then

Put the file anywhere and run:

    sh tool/make_journey_frames.sh path/to/journey.mp4

It writes `assets/journey/frame_000.jpg …` (90 frames, about 4–6 MB at 720 px). For a landscape video, crop it to portrait first:

    ffmpeg -i in.mp4 -an -vf "crop=ih*9/16:ih" -c:v libx264 -crf 16 portrait.mp4
 The
app uses them automatically; with none there it shows the scene painted
in code. To try more or fewer frames: `… journey.mp4 120` (smoother,
bigger) or `… journey.mp4 60` (smaller).
