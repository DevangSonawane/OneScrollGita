#!/bin/sh
# Turns the first-launch film (PRD_v13 revision 3) into the frames the app
# scrubs with the scroll: assets/journey/frame_000.jpg ... frame_NNN.jpg.
#
#   sh tool/make_journey_frames.sh path/to/journey.mp4 [frames] [width]
#
# frames: how many to keep (default 90). width: pixels (default 720).
# Re-run any time the video changes; it replaces the old frames.
set -eu
in="$1"
n="${2:-90}"
w="${3:-720}"
out="assets/journey"
dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$in")
fps=$(python3 -c "print($n / $dur)")
mkdir -p "$out"
rm -f "$out"/frame_*.jpg
ffmpeg -v error -i "$in" \
  -vf "fps=$fps,scale=$w:-2:flags=lanczos" \
  -frames:v "$n" -q:v 4 -start_number 0 \
  "$out/frame_%03d.jpg"
count=$(ls "$out"/frame_*.jpg | wc -l | tr -d ' ')
size=$(du -sh "$out" | cut -f1)
echo "Wrote $count frames ($size) to $out"
