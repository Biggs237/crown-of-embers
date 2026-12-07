#!/bin/sh
# Prints integrated loudness (LUFS) of each music track for scripts/logic/audio_mix.gd.
cd "$(dirname "$0")/../assets/audio/music" || exit 1
for f in *.ogg; do
  printf '%s ' "${f%.ogg}"
  ffmpeg -hide_banner -nostats -i "$f" -af ebur128 -f null - 2>&1 | grep -E '^ +I:' | tail -1 | tr -s ' '
done
