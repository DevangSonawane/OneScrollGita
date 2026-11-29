#!/bin/bash
set -e
W="$1"; R=/Users/devangsonawane/versescroll; F=$R/assets/fonts; S=$R/store/screenshots/play-osg; A=$HOME/versescroll_audio/out/ch02
magick -size 1920x1080 gradient:'#FBF3E6'-'#F1DCC8' \
  -font $F/Literata.ttf -fill '#4B4433' -pointsize 104 -annotate +150+430 'One Scroll Gita' \
  -font $F/Inter.ttf -fill '#8A5A2B' -pointsize 40 -annotate +156+520 'Bhagavad Gita As It Is' \
  -fill '#6B6355' -pointsize 36 -annotate +156+590 'Sanskrit · Hindi · English · Audio' \
  -fill '#6B6355' -pointsize 36 -annotate +156+645 'Free on Google Play' \
  -font $F/Literata-Italic.ttf -fill '#8A5A2B' -pointsize 30 -annotate +156+860 'Bhagavad-gītā 2.47, recited' \
  "$W/bg.png"
D=3.9; X=0.5
IN=(); for f in $S/0*.png; do IN+=(-loop 1 -t $D -i "$f"); done
FC="[0:v]scale=-2:980,setsar=1,format=rgba[v0];"
for k in 1 2 3 4 5 6 7; do FC="${FC}[$k:v]scale=-2:980,setsar=1,format=rgba[v$k];"; done
prev=v0
for k in 1 2 3 4 5 6 7; do off=$(python3 -c "print(round($k*($D-$X),2))"); FC="${FC}[$prev][v$k]xfade=transition=fade:duration=$X:offset=$off[x$k];"; prev=x$k; done
TOTAL=$(python3 -c "print(round(8*$D-7*$X,2))")
FO=$(python3 -c "print(round($TOTAL-1.5,2))")
FC="${FC}[8:v][$prev]overlay=x=1920-w-210:y=50:format=auto,format=yuv420p[vout];"
FC="${FC}[9:a]aresample=48000[a1];[10:a]aresample=48000,adelay=700|700[a2];[a1][a2]concat=n=2:v=0:a=1,apad,atrim=0:$TOTAL,afade=t=in:d=0.5,afade=t=out:st=$FO:d=1.5[aout]"
ffmpeg -y -v error "${IN[@]}" -loop 1 -t $TOTAL -i "$W/bg.png" -i $A/bg-02-047.sa.m4a -i $A/bg-02-047.en.m4a -filter_complex "$FC" -map "[vout]" -map "[aout]" -r 30 -c:v libx264 -preset medium -crf 20 -c:a aac -b:a 160k -movflags +faststart -t $TOTAL "$W/promo.mp4"
ffprobe -v error -show_entries format=duration:stream=width,height,codec_name -of compact "$W/promo.mp4"
ffmpeg -y -v error -ss 2 -i "$W/promo.mp4" -frames:v 1 "$W/frame.png"
