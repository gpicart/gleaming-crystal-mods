#!/usr/bin/env bash
# The trainer AI report (docs/dev/ai-scaling-difficulty-plan.md,
# gleaming_ai): plays every trainer of Crystal against a stock team with
# tools/ai_audit.lua, on the real game through tools/driver.sh, then prints
# tools/ai_report.py's numbers.  About a minute in the cloud for one level.
#
#   tools/ai_report.sh [--ai crystal,improved,sharp] [--seed N] [--only CLASS]
#                      [--mods "gleaming_ai ..."] [--player TEAM]
#                      [--policy attack|setup|human] [--difficulty normal|hard|ultra]
#                      [--out FILE.tsv] [--base BEFORE.tsv]
#                      [--report-only FILE.tsv]
#
# --ai           TRAINER AI levels to run (default crystal)
# --seed         DRIVER_SEED (default 1)
# --only         a Lua pattern on the trainer class id
# --mods         this repository's mods installed for the run (default
#                gleaming_ai alone, so Crystal's own moves and data)
# --player       a fixed player team (AUDIT_PLAYER, see tools/ai_audit.lua);
#                "abilities" is a team whose abilities stop moves (put
#                gleaming_abilities in --mods)
# --policy       how the player plays (AUDIT_POLICY): attack (default) or
#                setup (raises Attack, Sp. Atk or Speed first) or human
#                (switches, heals, puts to sleep, sets up: its own team)
# --difficulty   gleaming_difficulty's DIFFICULTY (AUDIT_DIFFICULTY; put
#                gleaming_evs and gleaming_difficulty in --mods)
# --out          where the TSV goes (default /tmp/ai_report.tsv)
# --base         a TSV from an earlier run: every number reads before -> after
# --report-only  skip the run, report FILE.tsv
#
# CRYSTAL_ROM as tools/driver.sh reads it (the first run imports it).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
AI=crystal SEED=1 ONLY="" MODS=gleaming_ai PLAYER="" POLICY="" DIFFICULTY="" OUT=/tmp/ai_report.tsv BASE="" RUN=1
while [ $# -gt 0 ]; do
  case "$1" in
    --ai) AI="$2"; shift 2 ;;
    --seed) SEED="$2"; shift 2 ;;
    --only) ONLY="$2"; shift 2 ;;
    --mods) MODS="$2"; shift 2 ;;
    --player) PLAYER="$2"; shift 2 ;;
    --policy) POLICY="$2"; shift 2 ;;
    --difficulty) DIFFICULTY="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    --base) BASE="$2"; shift 2 ;;
    --report-only) OUT="$2"; RUN=0; shift 2 ;;
    -h|--help) sed -n 2,30p "$0"; exit 0 ;;
    *) echo "ai_report: unknown option $1" >&2; exit 2 ;;
  esac
done
if [ "$RUN" = 1 ]; then
  log="$(mktemp)"
  AUDIT_OUT="$OUT" AUDIT_AI="$AI" AUDIT_ONLY="$ONLY" AUDIT_PLAYER="$PLAYER" AUDIT_POLICY="$POLICY" AUDIT_DIFFICULTY="$DIFFICULTY" DRIVER_SEED="$SEED" \
    DRIVER_MODS="$MODS" "$ROOT/tools/driver.sh" "$ROOT/tools/ai_audit.lua" >"$log" 2>&1 || true
  grep -E "\[ai_audit\] (mods|stats|PASS|FAIL|ERROR)" "$log" || { tail -20 "$log"; rm -f "$log"; exit 1; }
  if ! grep -q "\[ai_audit\] PASS" "$log"; then rm -f "$log"; exit 1; fi
  rm -f "$log"
fi
args=("$OUT")
[ -n "$BASE" ] && args+=(--base "$BASE")
python3 "$ROOT/tools/ai_report.py" "${args[@]}"
