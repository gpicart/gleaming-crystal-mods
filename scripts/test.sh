#!/usr/bin/env bash
# Runs every mod's tests (mods/*/tests/*_test.lua) on LuaJIT, from the
# repository's root.  They need no ROM, only gen1recomp's modules, which
# they take from the pinned, unmodified checkout in .upstream/
# (tools/upstream.sh).
#
#   scripts/test.sh             every suite
#   scripts/test.sh <file>...   only these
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

if [ "$#" -gt 0 ]; then suites=("$@"); else mapfile -t suites < <(ls mods/*/tests/*_test.lua 2>/dev/null | sort); fi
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
