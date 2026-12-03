#!/usr/bin/env bash
# Monta el tráiler desde la grabación del jugador.
# Uso: ./assemble_trailer.sh "/ruta/grabacion.mp4"
set -euo pipefail
cd "$(dirname "$0")/.."

GAMEPLAY="${1:?Uso: assemble_trailer.sh grabacion.mp4}"
OUT="trailer_system_crash.mp4"
CARDS="art/trailer"
MUSIC="audio/music/world3.ogg"
INTRO_S=3
END_S=6

# 1. Recortar barras del sistema y normalizar a 720p con bandas cine
ffmpeg -v error -y -i "$GAMEPLAY" \
  -vf "crop=1920:960:0:90,scale=1280:640,pad=1280:720:0:40,fps=30" \
  -pix_fmt yuv420p -preset medium -crf 19 gameplay_norm.mp4

DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 gameplay_norm.mp4)
TOTAL=$(python3 -c "print(round(float('${DUR}') + ${INTRO_S} + ${END_S}, 2))")
echo "gameplay=${DUR}s total=${TOTAL}s"

ffmpeg -v error -y -loop 1 -i "$CARDS/intro.png" -t $INTRO_S \
  -vf "scale=1280:720,fps=30" -pix_fmt yuv420p intro.mp4
ffmpeg -v error -y -loop 1 -i "$CARDS/end.png" -t $END_S \
  -vf "scale=1280:720,fps=30" -pix_fmt yuv420p end.mp4

# 2. Tarjetas de historia sobre el gameplay (5 x 4s)
OV=""
LAST="0:v"
N=1
I=1
for START in 6 16 26 36 47; do
  OV="$OV[$LAST][$N:v]overlay=0:0:enable='between(t,$START,$((START + 4)))'[v$N];"
  LAST="v$N"
  N=$((N + 1))
  I=$((I + 1))
done

ffmpeg -v error -y -i gameplay_norm.mp4 \
  -i "$CARDS/story_1.png" -i "$CARDS/story_2.png" -i "$CARDS/story_3.png" \
  -i "$CARDS/story_4.png" -i "$CARDS/story_5.png" \
  -filter_complex "${OV}[${LAST}]format=yuv420p[vout]" \
  -map "[vout]" -preset medium -crf 19 gameplay_cards.mp4

# 3. Unir intro + gameplay + end
printf "file 'intro.mp4'\nfile 'gameplay_cards.mp4'\nfile 'end.mp4'\n" > list.txt
ffmpeg -v error -y -f concat -safe 0 -i list.txt -c copy full_video.mp4

# 4. Música en loop + fade out
FADE_START=$(python3 -c "print(round(float('${TOTAL}') - 3, 2))")
ffmpeg -v error -y -stream_loop -1 -i "$MUSIC" -t "$TOTAL" \
  -af "loudnorm,aformat=sample_fmts=fltp:channel_layouts=stereo,afade=t=out:st=${FADE_START}:d=3" \
  -c:a aac -b:a 160k full_audio.m4a

# 5. Mezclar
ffmpeg -v error -y -i full_video.mp4 -i full_audio.m4a \
  -c:v copy -c:a copy -shortest -movflags +faststart \
  -metadata title="SYSTEM.CRASH() - Trailer" "$OUT"
rm -f gameplay_norm.mp4 intro.mp4 end.mp4 gameplay_cards.mp4 full_video.mp4 full_audio.m4a list.txt
echo "OK -> $OUT"
