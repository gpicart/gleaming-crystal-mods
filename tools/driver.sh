#!/usr/bin/env bash
# Runs a mod's game driver: unmodified gen1recomp (.upstream/, see
# tools/upstream.sh) boots Pokemon Crystal (or Gold or Silver, see VERSION)
# headless with this repository's mods installed, and the driver (a Lua file returning function(game), run a
# frame at a time by the engine's POKEPORT_DRIVER) plays and checks.
#
#   tools/driver.sh <driver.lua> [<extra mod folder>...]
#
# Every mods/<id>/ is copied into .upstream/mods/ for the run and taken out
# after it; extra folders (another author's mod, unpacked from its own
# Release, never committed here) are installed beside them the same way.
#
# A mod whose manifest "games" does not list the version is installed but
# not loaded by the engine; the run says which ones.
#
# Environment:
#   VERSION          the game to boot: crystal (default), gold or silver.
#                    The driver reads it as require("src.core.GameVersion")
#                    .get() or os.getenv("GLEAMING_DRIVER_VERSION").
#   CRYSTAL_ROM      the player's own Crystal 1.1 ROM,
#   GOLD_ROM         Gold's,
#   SILVER_ROM       Silver's: the one for VERSION is imported into the
#                    identity below the first time. Each version keeps its
#                    own import (<identity>/<version>/), so importing one
#                    never touches another's.
#   DRIVER_IDENTITY  the LOVE identity (save folder) the runs use
#                    (default gleaming-mods-drivers).
#   SHOT_DIR         where the driver writes screenshots (default
#                    /tmp/gleaming-mods-shots).
#   DRIVER_SPEED     logic steps per drawn frame (default 10).
#   DRIVER_MODS      only these of this repository's mods, a space list of
#                    ids (default all of them; "none" for none).
#   CART             a cartridge, <id>-<version>.g1rcart as tools/release.sh
#                    writes it: installed in the identity's carts/ for the
#                    run and played (POKEPORT_CART), as the launcher plays it
#                    (tools/drivers/carts.lua).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/.upstream"
DRIVER="${1:?usage: tools/driver.sh <driver.lua> [<extra mod folder>...]}"
shift
DRIVER="$(cd "$(dirname "$DRIVER")" && pwd)/$(basename "$DRIVER")"
[ -d "$DIR/.git" ] || { echo "no .upstream checkout: run tools/upstream.sh first" >&2; exit 2; }

VERSION="${VERSION:-crystal}"
case "$VERSION" in
  crystal) ROM_VAR=CRYSTAL_ROM; GAME="Crystal" ;;
  gold)    ROM_VAR=GOLD_ROM;    GAME="Gold" ;;
  silver)  ROM_VAR=SILVER_ROM;  GAME="Silver" ;;
  *) echo "error: VERSION must be crystal, gold or silver (got \"$VERSION\")" >&2; exit 2 ;;
esac
ROM="${!ROM_VAR:-}"

IDENTITY="${DRIVER_IDENTITY:-gleaming-mods-drivers}"
SAVE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/love/$IDENTITY"
export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-dummy}"
export POKEPORT_SPEED="${DRIVER_SPEED:-10}"
export POKEPORT_IDENTITY="$IDENTITY"
export SHOT_DIR="${SHOT_DIR:-/tmp/gleaming-mods-shots}"
export POKEPORT_SHOT_DIR="$SHOT_DIR"
export GLEAMING_MODS_ROOT="$ROOT"
export GLEAMING_DRIVER_VERSION="$VERSION"
mkdir -p "$SHOT_DIR"

installed=()
CART_FILE=""
cleanup() {
  for d in "${installed[@]}"; do rm -rf "$DIR/mods/$d"; done
  if [ -n "$CART_FILE" ]; then rm -f "$CART_FILE"; fi
}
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
echo "mods installed for the run ($VERSION): ${installed[*]}"
unloaded=()
for id in "${installed[@]}"; do
  games="$(tr -d '\n' < "$DIR/mods/$id/manifest.json" \
    | grep -o '"games"[[:space:]]*:[[:space:]]*\[[^]]*\]' || true)"
  if [ -n "$games" ] && [[ "$games" != *"\"$VERSION\""* ]]; then unloaded+=("$id"); fi
done
if [ ${#unloaded[@]} -gt 0 ]; then
  echo "not loaded on $VERSION (manifest games): ${unloaded[*]}"
fi

run_love() {
  local rc=0
  local xvfb=(xvfb-run -a -s "-screen 0 1280x960x24")
  command -v xvfb-run >/dev/null 2>&1 || xvfb=()
  (cd "$DIR" && "${xvfb[@]}" love . 2>&1) \
    | { grep -v -e '^ALSA lib' -e '^Could not open device' || true; } || rc=$?
  return "$rc"
}
if [ ! -f "$SAVE_DIR/$VERSION/rom-cache.complete" ]; then
  [ -n "$ROM" ] || { echo "no $GAME import in $SAVE_DIR/$VERSION: set $ROM_VAR" >&2; exit 2; }
  [ -f "$ROM" ] || { echo "$ROM_VAR: no such file: $ROM" >&2; exit 2; }
  POKEPORT_VERSION="$VERSION" POKEPORT_IMPORT_ONLY=1 POKEPORT_IMPORT_ROM="$ROM" run_love
  # The importer names the game by the ROM's SHA-1, not by VERSION: another
  # game's ROM lands in that game's folder and leaves this one empty.
  [ -f "$SAVE_DIR/$VERSION/rom-cache.complete" ] || {
    echo "error: $ROM_VAR did not import as Pokemon $GAME (wrong ROM or revision?)" >&2; exit 2; }
fi
if [ -n "${CART:-}" ]; then
  [ -f "$CART" ] || { echo "CART: no such file: $CART" >&2; exit 2; }
  cart_id="$(basename "$CART" .g1rcart)"
  cart_id="${cart_id%%-[0-9]*}"
  mkdir -p "$SAVE_DIR/carts"
  CART_FILE="$SAVE_DIR/carts/$cart_id.g1rcart"
  cp "$CART" "$CART_FILE"
  export POKEPORT_CART="$cart_id" GLEAMING_DRIVER_CART="$cart_id"
  echo "cartridge for the run: $cart_id"
fi
POKEPORT_VERSION="$VERSION" POKEPORT_DRIVER="$DRIVER" run_love
