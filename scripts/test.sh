#!/usr/bin/env bash
# Runs every mod's tests (mods/*/tests/*_test.lua) and the repository's
# own (tests/*_test.lua: the packs) on LuaJIT, from the repository's root.
# They need no ROM, only gen1recomp's modules, which they take from the
# pinned, unmodified checkout in .upstream/ (tools/upstream.sh).
#
#   scripts/test.sh                   every suite
#   scripts/test.sh <file>...         only these
#   scripts/test.sh --changed <base>  only the suites of the mods that
#                                     changed between <base> and HEAD (what
#                                     the CI runs on a pull request)
#
# Each mod's tests live in its own folder and run when that mod changes.
# The repository's own run when any mod, a cartridge, an index listing or
# tests/ changes.
# A change to what every suite shares (this script, tools/upstream.sh and
# its engine pin, the CI workflow, .luacheckrc) runs them all; a change to
# nothing but docs, the README or the CHANGELOG runs none.
#
# LUA overrides the interpreter (luajit by default).  ENGINE overrides the
# gen1recomp checkout (.upstream by default).  A suite that can also check
# itself against the player's own imported Crystal data reads it from
# CRYSTAL_DATA (a folder holding moves.lua and type_chart.lua, as gen1recomp
# writes them on import) and skips that part without it.
set -uo pipefail
cd "$(dirname "$0")/.."
LUA=${LUA:-luajit}
export ENGINE=${ENGINE:-.upstream}
command -v "$LUA" >/dev/null 2>&1 || { echo "no lua interpreter '$LUA' (set LUA=...)" >&2; exit 2; }
[ -f "$ENGINE/src/link/Json.lua" ] \
  || { echo "no gen1recomp checkout in $ENGINE: run tools/upstream.sh first" >&2; exit 2; }

SHARED='^(scripts/test\.sh|tools/upstream\.sh|\.github/workflows/ci\.yml|\.luacheckrc)$'
if [ "${1:-}" = "--changed" ]; then
  base="${2:?--changed needs a base revision}"
  changed="$(git diff --name-only "$base"...HEAD)"
  if echo "$changed" | grep -Eq "$SHARED"; then
    echo "shared files changed: every mod's suites"
    mapfile -t suites < <(ls mods/*/tests/*_test.lua tests/*_test.lua 2>/dev/null | sort)
  else
    mapfile -t mods < <(echo "$changed" | sed -n 's|^mods/\([^/]*\)/.*|\1|p' | sort -u)
    suites=()
    for m in "${mods[@]}"; do
      [ -n "$m" ] || continue
      echo "changed: $m"
      for s in mods/"$m"/tests/*_test.lua; do [ -f "$s" ] && suites+=("$s"); done
    done
    if echo "$changed" | grep -Eq '^(mods/|carts/|docs/dev/index-listing/|tests/)'; then
      echo "changed: the repository's own tests"
      for s in tests/*_test.lua; do [ -f "$s" ] && suites+=("$s"); done
    fi
  fi
  if [ "${#suites[@]}" = 0 ]; then echo "no mod changed: no suite to run"; exit 0; fi
elif [ "$#" -gt 0 ]; then
  suites=("$@")
else
  mapfile -t suites < <(ls mods/*/tests/*_test.lua tests/*_test.lua 2>/dev/null | sort)
fi
pass=0; fail=0; failed=()
for s in "${suites[@]}"; do
  if out="$("$LUA" "$s" 2>&1)"; then
    pass=$((pass + 1)); echo "ok   $s"
  else
    fail=$((fail + 1)); failed+=("$s"); echo "FAIL $s"; echo "$out" | sed 's/^/     /'
  fi
done
echo "$pass/$((pass + fail)) suites passed"
[ "$fail" = 0 ] || { printf 'failed: %s\n' "${failed[@]}"; exit 1; }
