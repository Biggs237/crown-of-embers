#!/bin/sh
# Runs the headless test suite. Exit code 0 means every check passed.
cd "$(dirname "$0")/.." || exit 1
godot --headless --path . --import >/dev/null 2>&1
godot --headless --path . res://tests/test_main.tscn
