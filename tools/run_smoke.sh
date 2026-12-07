#!/bin/sh
# End-to-end smoke test of the real game scene (headless). Exit 0 = pass.
cd "$(dirname "$0")/.." || exit 1
godot --headless --path . -- --shots=smoke
