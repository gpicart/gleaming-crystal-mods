"""Summary of tools/boss_audit.lua's TSV (tools/boss_report.sh).

    python3 tools/boss_report.py FILE.tsv [--teams]

Per DIFFICULTY: teams, Pokemon, the EV totals seen, EV problems, the written
teams' illegal or over-cap moves (src/Teams.lua: they fail the report), and the
moves no rule of Crystal gives a Pokemon (the same list on every
DIFFICULTY while the teams are Crystal's).  On Gold and Silver the written
teams' Crystal moves are listed apart and do not fail it
(docs/dev/gold-silver-ai-plan.md).  --teams prints every Pokemon.
"""
import csv
import sys
from collections import Counter, defaultdict


def main(argv):
    if not argv:
        print(__doc__)
        return 2
    path, teams = argv[0], "--teams" in argv[1:]
    with open(path, newline="") as f:
        rows = list(csv.DictReader(f, delimiter="\t"))
    by = defaultdict(list)
    for r in rows:
        by[r["difficulty"]].append(r)
    problems = 0
    for level in ("normal", "hard", "ultra"):
        rs = by.get(level)
        if not rs:
            continue
        members = {(r["class"], r["member"]) for r in rs}
        totals = Counter(r["evTotal"] for r in rs)
        bad = [r for r in rs if r["evProblem"]]
        problems += len(bad)
        print(f"== {level.upper()}: {len(members)} teams, {len(rs)} Pokemon")
        print("   EV totals: " + ", ".join(f"{t} x{n}" for t, n in sorted(totals.items(), key=lambda x: int(x[0] or 0))))
        sizes = Counter()
        for m in members:
            sizes[sum(1 for r in rs if (r["class"], r["member"]) == m)] += 1
        print("   team sizes: " + ", ".join(f"{k} x{n}" for k, n in sorted(sizes.items())))
        held = Counter(r["item"] for r in rs if r["item"])
        print(f"   held items: {sum(held.values())}/{len(rs)}"
              + (" (" + ", ".join(f"{i} {n}" for i, n in held.most_common(8)) + ")" if held else ""))
        if rs and "bag" in rs[0]:
            bags = {}
            for r in rs:
                bags.setdefault((r["class"], r["member"]), r["bag"])
            heals = Counter(i for b in bags.values() for i in b.split(",") if i)
            print(f"   bags: {sum(1 for b in bags.values() if b)}/{len(bags)} teams carry items"
                  + (" (" + ", ".join(f"{i} {n}" for i, n in heals.most_common(8)) + ")" if heals else ""))
        print(f"   EV problems: {len(bad)}")
        for r in bad:
            print(f"     {r['member']} {r['species']}: {r['evProblem']}")
        illegal = [r for r in rs if r["illegal"]]
        print(f"   moves no rule gives: {sum(len(r['illegal'].split(',')) for r in illegal)}")
        for r in illegal:
            print(f"     {r['member']} {r['species']} {r['level']}: {r['illegal']}")
        crystal = [r for r in rs if r.get("crystalMoves")]
        if crystal:
            print(f"   Crystal moves kept on Gold and Silver (written teams, not a problem): "
                  f"{sum(len(r['crystalMoves'].split(',')) for r in crystal)}")
            for r in crystal:
                print(f"     {r['member']} {r['species']} {r['level']}: {r['crystalMoves']}")
        written = [r for r in rs if r.get("written") == "1"]
        wbad = [r for r in written if r["illegal"] or r.get("overCap")]
        problems += sum(len(r["illegal"].split(",")) if r["illegal"] else 0 for r in wbad)
        problems += sum(len(r["overCap"].split(",")) if r.get("overCap") else 0 for r in wbad)
        print(f"   written Pokemon (src/teams/): {len(written)}, illegal or over the stage's cap: {len(wbad)}")
        for r in wbad:
            print(f"     {r['member']} {r['species']} {r['level']}: {r['illegal']} {r.get('overCap', '')}")
        if rs and "abilityProblem" in rs[0]:
            abad = [r for r in rs if r.get("abilityProblem")]
            problems += len(abad)
            hidden = sum(1 for r in rs if r.get("written") == "1" and r.get("ability", "").endswith("/3"))
            print(f"   abilities: {len(abad)} problems, {hidden} written Pokemon with the hidden one")
            for r in abad:
                print(f"     {r['member']} {r['species']}: {r['abilityProblem']}")
        if teams:
            for r in rs:
                print(f"     {r['badges']:>2} {r['member']:<22} {r['species']:<11} {r['level']:>3} "
                      f"{r['item'] or '-':<13} EVs {r['evs']:<24} DVs {r['dvs']:<11} {r['moves']}"
                      + (f"  bag {r['bag']}" if r.get("bag") else ""))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
