#!/usr/bin/env bash
# The boss teams report (docs/dev/ai-scaling-difficulty-plan.md,
# gleaming_difficulty): builds every boss team of Crystal on each
# DIFFICULTY with tools/boss_audit.lua, on the real game through
# tools/driver.sh, and prints tools/boss_report.py's summary: spreads,
# the moves no rule of Crystal gives a Pokemon, and EV problems (510 in all,
# 252 a stat).  It fails on an EV problem, or on a move of a hand-written
# team (src/Teams.lua) that no rule gives or that is over its stage's power
# cap (Teams.STAGES).
#
#   tools/boss_report.sh [--difficulty normal,hard,ultra] [--badges N]
#                        [--only CLASS] [--mods "gleaming_difficulty ..."]
#                        [--out FILE.tsv] [--report-only FILE.tsv] [--teams]
#
# --difficulty   DIFFICULTY values to build (default all three)
# --badges       the player's badges for every team (default: guessed from
#                each team's top level)
# --only         a Lua pattern on the trainer class id
# --ordinary     the ordinary trainers' teams instead of the bosses'
# --mods         this repository's mods installed for the run (default
#                gleaming_ai gleaming_evs gleaming_difficulty)
# --out          where the TSV goes (default /tmp/boss_report.tsv)
# --report-only  skip the run, report FILE.tsv
# --teams        print every Pokemon, not only the summary
#
# CRYSTAL_ROM as tools/driver.sh reads it (the first run imports it).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LEVELS=normal,hard,ultra BADGES="" ONLY="" MODS="gleaming_ai gleaming_evs gleaming_difficulty"
OUT=/tmp/boss_report.tsv RUN=1 TEAMS="" ORDINARY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --difficulty) LEVELS="$2"; shift 2 ;;
    --badges) BADGES="$2"; shift 2 ;;
    --only) ONLY="$2"; shift 2 ;;
    --mods) MODS="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    --report-only) OUT="$2"; RUN=0; shift 2 ;;
    --teams) TEAMS=--teams; shift ;;
    --ordinary) ORDINARY=1; shift ;;
    -h|--help) sed -n 2,23p "$0"; exit 0 ;;
    *) echo "boss_report: unknown option $1" >&2; exit 2 ;;
  esac
done
rc=0
if [ "$RUN" = 1 ]; then
  log="$(mktemp)"
  BOSS_OUT="$OUT" BOSS_DIFFICULTY="$LEVELS" BOSS_BADGES="$BADGES" BOSS_ONLY="$ONLY" BOSS_ORDINARY="$ORDINARY" \
    DRIVER_MODS="$MODS" "$ROOT/tools/driver.sh" "$ROOT/tools/boss_audit.lua" >"$log" 2>&1 || true
  grep -E "\[boss_audit\]" "$log" || { tail -20 "$log"; rm -f "$log"; exit 1; }
  grep -q "\[boss_audit\] PASS" "$log" || rc=1
  rm -f "$log"
fi
python3 "$ROOT/tools/boss_report.py" "$OUT" $TEAMS
exit "$rc"
