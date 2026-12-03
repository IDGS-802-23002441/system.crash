#!/usr/bin/env bash
# Tráiler producido: cinemáticas + gameplay + póster + transiciones + música.
# Uso: ./assemble_trailer2.sh "/ruta/grabacion.mp4"
set -euo pipefail
cd "$(dirname "$0")/.."

GAMEPLAY="${1:?Uso: assemble_trailer2.sh grabacion.mp4}"
OUT="trailer_system_crash.mp4"
CINE="art/cinematics"
CARDS="art/trailer"
BED="audio/music/boss.ogg"
TMPD="build_trailer"
mkdir -p "$TMPD"

NORM="format=yuv420p,scale=1280:720:flags=lanczos,fps=30,setsar=1"
GPNORM="crop=1920:960:0:90,scale=1280:640,pad=1280:720:0:40,fps=30,format=yuv420p,setsar=1"

seg() { # seg <out> <dur> <input...> (ya incluye -ss/-t/loop del llamante)
  local out="$1" dur="$2"; shift 2
  ffmpeg -v error -y "$@" -vf "$NORM" -an -t "$dur" \
    -c:v libx264 -preset fast -crf 18 "$TMPD/$out"
}
seg_gp() { # seg_gp <out> <ss> <dur>
  ffmpeg -v error -y -ss "$2" -t "$3" -i "$GAMEPLAY" -vf "$GPNORM" -an \
    -c:v libx264 -preset fast -crf 18 "$TMPD/$1"
}

echo "-- cortando segmentos"
ffmpeg -v error -y -loop 1 -framerate 30 -i "$CARDS/intro.png" -vf "$NORM" -an -t 2.5 \
  -c:v libx264 -preset fast -crf 18 "$TMPD/seg00.mp4"
seg seg01.mp4 14.5 -ss 0 -i "$CINE/intro.ogv"
seg_gp seg02.mp4 5 20
seg seg03.mp4 6.5 -ss 0 -i "$CINE/city.ogv"
seg_gp seg04.mp4 25 15
seg seg05.mp4 6.5 -ss 6.7 -i "$CINE/world2.ogv"
ffmpeg -v error -y -loop 1 -framerate 30 -i "$CARDS/poster_boss.png" -vf "$NORM" -an -t 3 \
  -c:v libx264 -preset fast -crf 18 "$TMPD/seg06.mp4"
seg_gp seg07.mp4 40 10
seg seg08.mp4 6.5 -ss 6.7 -i "$CINE/world3.ogv"
seg seg09.mp4 4 -ss 4 -i "$CINE/ending_secret.ogv"
seg_gp seg10.mp4 50 10.36
ffmpeg -v error -y -loop 1 -framerate 30 -i "$CARDS/end.png" -vf "$NORM" -an -t 6 \
  -c:v libx264 -preset fast -crf 18 "$TMPD/seg11.mp4"

echo "-- uniendo con transiciones"
python3 - "$TMPD" <<'EOF'
import subprocess, glob, json

segs = sorted(glob.glob("build_trailer/seg*.mp4"))
durs = []
for s in segs:
    r = subprocess.run(["ffprobe", "-v", "error", "-show_entries",
                        "format=duration", "-of", "csv=p=0", s],
                       capture_output=True, text=True)
    durs.append(float(r.stdout.strip()))

trans = ["fadeblack", "smoothleft", "fadeblack", "smoothleft", "fadeblack",
         "smoothright", "fadeblack", "fadeblack", "smoothleft", "fade",
         "fadeblack"]
OV = 0.5
filt = ""
last = "[0:v]"
cum = durs[0]
cmd = ["ffmpeg", "-v", "error", "-y"]
for s in segs:
    cmd += ["-i", s]
for i in range(1, len(segs)):
    off = cum - OV
    out = f"[x{i}]"
    filt += f"{last}[{i}:v]xfade=transition={trans[i-1]}:duration={OV}:offset={off:.3f}{out};"
    last = out
    cum = cum + durs[i] - OV
filt += f"{last}format=yuv420p[vout]"
print(f"duracion total: {cum:.2f}s")
open("build_trailer/filter.txt", "w").write(filt)
open("build_trailer/total.txt", "w").write(f"{cum:.2f}")
EOF

FILTER=$(cat "$TMPD/filter.txt")
TOTAL=$(cat "$TMPD/total.txt")
ffmpeg -v error -y $(for s in "$TMPD"/seg*.mp4; do echo -n "-i $s "; done) \
  -filter_complex "$FILTER" -map "[vout]" \
  -c:v libx264 -preset medium -crf 19 "$TMPD/video.mp4"

echo "-- música (${TOTAL}s)"
FADE_START=$(python3 -c "print(round(float('${TOTAL}') - 3, 2))")
ffmpeg -v error -y -stream_loop -1 -i "$BED" -t "$TOTAL" \
  -af "loudnorm,aformat=sample_fmts=fltp:channel_layouts=stereo,afade=t=out:st=${FADE_START}:d=3" \
  -c:a aac -b:a 160k "$TMPD/audio.m4a"

ffmpeg -v error -y -i "$TMPD/video.mp4" -i "$TMPD/audio.m4a" \
  -c:v copy -c:a copy -shortest -movflags +faststart \
  -metadata title="SYSTEM.CRASH() - Trailer" "$OUT"
rm -rf "$TMPD"
echo "OK -> $OUT ($TOTAL s)"
