#!/usr/bin/env python3
"""Drafts who learns each TM, HM and tutor move under MOVESETS GLEAMING.

Reads Pokemon Showdown's data/learnsets.ts (generations 3 to 9) and
data/mods/gen2/learnsets.ts (1 and 2), fetched by hand and never
committed:

    curl -o /tmp/learnsets.ts \\
      https://raw.githubusercontent.com/smogon/pokemon-showdown/master/data/learnsets.ts
    curl -o /tmp/learnsets_gen2.ts \\
      https://raw.githubusercontent.com/smogon/pokemon-showdown/master/data/mods/gen2/learnsets.ts
    python3 -I mods/gleaming_moveset/tests/tools/teach_draft.py \\
      /tmp/learnsets.ts /tmp/learnsets_gen2.ts MOVE...

and prints, per move, the species list ready for src/Machines.lua.

The rule (Gleaming Crystal's own): for species S and move M, read the
newest generation S is in, but not newer than the last generation that
taught M (as a TM or a tutor move) to at least half as many species as the
generation that taught it to the most; S learns M when M is a TM, tutor
or level-up move for S in that generation (a Pokemon that learns a move by
level there is not also listed for its TM, as Heracross and X-Scissor).  A species also keeps whatever Crystal
taught it (generation 2's "2M" and "2T"), so no list is shorter than
Crystal's.  The species are Crystal's 251, from gen1recomp's manifest.
"""
import json
import os
import re
import sys

ENGINE = os.environ.get("ENGINE", ".upstream")
MOVE_ID = {"PSYCHIC_M": "psychic", "DAZZLINGLEAM": "dazzlinggleam"}
# Moves no game taught: ours, by rule (written out in src/Machines.lua).
OURS = {"DISCHARGE"}


def sid(name):
    return re.sub(r"[^a-z0-9]", "", name.lower())


def read_learnsets(path, sets):
    cur, inside = None, False
    with open(path, encoding="utf-8") as f:
        for line in f:
            m = re.match(r"^\t(\w+): \{", line)
            if m:
                cur, inside = sets.setdefault(m.group(1), {}), False
            elif line.startswith("\t\tlearnset: {"):
                inside = True
            elif line.startswith("\t\t}"):
                inside = False
            elif inside and cur is not None:
                m = re.match(r'^\t\t\t(\w+): \[(.*)\],?$', line)
                if m:
                    cur.setdefault(m.group(1), []).extend(re.findall(r'"([^"]+)"', m.group(2)))
    return sets


def real(code):
    return len(code) > 1 and code[1] in "LMTE"


def gen_up_to(lset, cap):
    best = 0
    for codes in lset.values():
        for c in codes:
            if real(c) and c[0].isdigit() and int(c[0]) <= cap:
                best = max(best, int(c[0]))
    return best


def last_gen(sets, move):
    count = {}
    for lset in sets.values():
        seen = set()
        for c in lset.get(move, []):
            if c[0].isdigit() and c[1:2] in ("M", "T") and c[0] not in seen:
                seen.add(c[0])
                count[int(c[0])] = count.get(int(c[0]), 0) + 1
    if not count:
        return 0
    peak = max(count.values())
    return max(g for g, n in count.items() if n * 2 >= peak)


def draft(sets, species, move_id):
    move = MOVE_ID.get(move_id, sid(move_id))
    lg = last_gen(sets, move)
    if lg == 0:
        sys.stderr.write(move_id + ": never a TM or tutor move\n")
    out = []
    for s in species:
        lset = sets.get(sid(s))
        if lset is None:
            sys.stderr.write(s + ": not in the data\n")
            continue
        codes = lset.get(move, [])
        g = gen_up_to(lset, lg) if lg else 0
        yes = any(c[:1] == str(g) and c[1:2] in ("M", "T", "L") for c in codes) if g else False
        yes = yes or "2M" in codes or "2T" in codes
        if yes:
            out.append(s)
    return out


def main():
    if len(sys.argv) < 4:
        sys.stderr.write(__doc__)
        return 2
    sets = {}
    read_learnsets(sys.argv[1], sets)
    read_learnsets(sys.argv[2], sets)
    with open(os.path.join(ENGINE, "tools", "rom_manifest_crystal.json"), encoding="utf-8") as f:
        species = json.load(f)["constants"]["speciesOrder"]
    result = {m: draft(sets, species, m) for m in sys.argv[3:] if m not in OURS}
    json.dump(result, sys.stdout, indent=0)
    return 0


if __name__ == "__main__":
    sys.exit(main())
