#!/usr/bin/env bash
# Open a wave file in Surfer on a virtual display and save a screenshot.
#   ./shot.sh <wave file> <command file> <out.xwd>
set -euo pipefail
# Xvfb gives a display of its own, so other windows do not cover Surfer.
Xvfb :77 -screen 0 1400x500x24 >/dev/null 2>&1 &
XPID=$!
trap 'kill $XPID 2>/dev/null || true' EXIT
sleep 2
DISPLAY=:77 timeout 30 surfer "$1" -c "$2" >"${3%.xwd}.log" 2>&1 &
sleep 15
xwd -root -display :77 -silent >"$3"
