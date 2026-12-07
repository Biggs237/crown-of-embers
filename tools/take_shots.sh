#!/bin/sh
# Captures every screenshot into the given folder using a virtual display.
cd "$(dirname "$0")/.." || exit 1
OUT=${1:-../builds/0.1.0/screenshots}
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
for s in ${SHOTS:-title throne town overworld battle dungeon dark boss levelup shop status name}; do
  xvfb-run -a -s "-screen 0 720x1280x24" timeout 60 godot --path . --resolution 720x1280 --audio-driver Dummy -- --shots="$OUT" --shot="$s" 2>&1 | grep -E "SHOT|ERROR|error" | head -5
done
