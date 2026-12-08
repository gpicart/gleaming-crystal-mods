#!/usr/bin/env bash
# Runs a mod's game driver: unmodified gen1recomp (.upstream/, see
# tools/upstream.sh) boots Pokemon Crystal headless with this repository's
# mods installed, and the driver (a Lua file returning function(game), run a
# frame at a time by the engine's POKEPORT_DRIVER) plays and checks.
#
#   tools/driver.sh <driver.lua> [<extra mod folder>...]
#
# Every mods/<id>/ is copied into .upstream/mods/ for the run and taken out
# after it; extra folders (another author's mod, unpacked from its own
# Release, never committed here) are installed beside them the same way.
#
# Environment:
#   CRYSTAL_ROM      the player's own Crystal 1.1 ROM, imported into the
#                    identity below the first time.
#   DRIVER_IDENTITY  the LOVE identity (save folder) the runs use
#                    (default gleaming-mods-drivers).
#   SHOT_DIR         where the driver writes screenshots (default
#                    /tmp/gleaming-mods-shots).
#   DRIVER_SPEED     logic steps per drawn frame (default 10).
#   DRIVER_MODS      only these of this repository's mods, a space list of
#                    ids (default all of them; "none" for none).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/.upstream"
DRIVER="${1:?usage: tools/driver.sh <driver.lua> [<extra mod folder>...]}"
shift
DRIVER="$(cd "$(dirname "$DRIVER")" && pwd)/$(basename "$DRIVER")"
[ -d "$DIR/.git" ] || { echo "no .upstream checkout: run tools/upstream.sh first" >&2; exit 2; }

IDENTITY="${DRIVER_IDENTITY:-gleaming-mods-drivers}"
SAVE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/love/$IDENTITY"
export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-dummy}"
export POKEPORT_SPEED="${DRIVER_SPEED:-10}"
export POKEPORT_IDENTITY="$IDENTITY"
export SHOT_DIR="${SHOT_DIR:-/tmp/gleaming-mods-shots}"
export POKEPORT_SHOT_DIR="$SHOT_DIR"
export GLEAMING_MODS_ROOT="$ROOT"
mkdir -p "$SHOT_DIR"

installed=()
cleanup() { for d in "${installed[@]}"; do rm -rf "$DIR/mods/$d"; done; }
trap cleanup EXIT
install_mod() {
  local src="$1" id
  id="$(basename "$src")"
  if git -C "$DIR" ls-files --error-unmatch "mods/$id" >/dev/null 2>&1; then
    echo "error: mods/$id is one of gen1recomp's own folders" >&2; exit 2
  fi
  rm -rf "$DIR/mods/$id"
  mkdir -p "$DIR/mods/$id"
  (cd "$src" && tar -c --exclude=./tests .) | tar -x -C "$DIR/mods/$id"
  installed+=("$id")
}
for m in "$ROOT"/mods/*/; do
  id="$(basename "$m")"
  if [ -n "${DRIVER_MODS:-}" ] && [[ " $DRIVER_MODS " != *" $id "* ]]; then continue; fi
  install_mod "${m%/}"
done
for m in "$@"; do install_mod "$(cd "$m" && pwd)"; done
echo "mods installed for the run: ${installed[*]}"

run_love() {
  local rc=0
  local xvfb=(xvfb-run -a -s "-screen 0 1280x960x24")
  command -v xvfb-run >/dev/null 2>&1 || xvfb=()
  (cd "$DIR" && "${xvfb[@]}" love . 2>&1) \
    | { grep -v -e '^ALSA lib' -e '^Could not open device' || true; } || rc=$?
  return "$rc"
}
if [ ! -f "$SAVE_DIR/crystal/rom-cache.complete" ]; then
  [ -n "${CRYSTAL_ROM:-}" ] || { echo "no Crystal import in $SAVE_DIR: set CRYSTAL_ROM" >&2; exit 2; }
  POKEPORT_VERSION=crystal POKEPORT_IMPORT_ONLY=1 POKEPORT_IMPORT_ROM="$CRYSTAL_ROM" run_love
fi
POKEPORT_VERSION=crystal POKEPORT_DRIVER="$DRIVER" run_love
