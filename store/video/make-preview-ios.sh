#!/bin/bash
# App Store app preview (iPhone 6.9", portrait 886x1920, 30 fps, stereo AAC).
# Same recipe as make-promo.sh (Play), but with the App Store screenshots and
# no store name in the video (Apple rejects mentions of other stores).
# Usage: sh store/video/make-preview-ios.sh <out-dir>
set -e
W="$1"; R=/Users/devangsonawane/versescroll
S=$R/store/screenshots/appstore-osg/6.9; A=$HOME/versescroll_audio/out/ch02
mkdir -p "$W"
D=3.9; X=0.5
IN=(); for f in $S/0*.png; do IN+=(-loop 1 -t $D -i "$f"); done
FC=""
for k in 0 1 2 3 4 5 6 7; do FC="${FC}[$k:v]scale=886:1920,setsar=1,format=yuv420p[v$k];"; done
prev=v0
for k in 1 2 3 4 5 6 7; do off=$(python3 -c "print(round($k*($D-$X),2))"); FC="${FC}[$prev][v$k]xfade=transition=fade:duration=$X:offset=$off[x$k];"; prev=x$k; done
TOTAL=$(python3 -c "print(round(8*$D-7*$X,2))")
FO=$(python3 -c "print(round($TOTAL-1.5,2))")
FC="${FC}[$prev]format=yuv420p[vout];"
FC="${FC}[8:a]aresample=48000[a1];[9:a]aresample=48000,adelay=700|700[a2];[a1][a2]concat=n=2:v=0:a=1,apad,atrim=0:$TOTAL,afade=t=in:d=0.5,afade=t=out:st=$FO:d=1.5,aformat=channel_layouts=stereo[aout]"
ffmpeg -y -v error "${IN[@]}" -i $A/bg-02-047.sa.m4a -i $A/bg-02-047.en.m4a \
  -filter_complex "$FC" -map "[vout]" -map "[aout]" -r 30 \
  -c:v libx264 -profile:v high -level 4.0 -preset medium -crf 18 \
  -c:a aac -b:a 256k -ac 2 -movflags +faststart -t $TOTAL "$W/preview-ios.mp4"
ffprobe -v error -show_entries format=duration:stream=width,height,codec_name,channels,r_frame_rate -of compact "$W/preview-ios.mp4"
