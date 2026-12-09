#!/usr/bin/env bash
# Get Loom and TSE at the pinned commits into out/ for the trials #8 and #12.
# out/ is not in git. The permanent copy of Loom goes into third_party/ (PER2-19).
#   ./fetch.sh
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
get() {  # get <url> <folder> <commit>
    local dir="$HERE/out/$2"
    [ -d "$dir/.git" ] || git clone -q "$1" "$dir"
    git -C "$dir" checkout -q "$3"
    echo "$2 $(git -C "$dir" rev-parse --short HEAD)"
}
get https://github.com/thomasgilbert481/tt_um_loom.git loom bd6dc4d
get https://github.com/Sameerakhatoon/Jane-Street-Protocol-Emulator-ASIC-Competition.git tse 97104e6
