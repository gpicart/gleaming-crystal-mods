#!/usr/bin/env python3
"""The trainer AI report (docs/dev/ai-scaling-difficulty-plan.md,
gleaming_ai): reads tools/ai_audit.lua's TSV and prints, per TRAINER AI
level, the battles, the moves that did nothing, the knock-outs not taken,
status moves against their chances, heals and switches.

    python3 tools/ai_report.py AFTER.tsv [--base BEFORE.tsv] [--top N]

With --base every number reads "before -> after".  Ported from Gleaming
Crystal's AI report, for Crystal's own moves and items.
"""
import argparse
import collections as C
import csv
import sys

SLEEP = {"HYPNOSIS", "SLEEP_POWDER", "SING", "SPORE", "LOVELY_KISS"}
PARALYSIS = {"THUNDER_WAVE", "STUN_SPORE", "GLARE"}
POISON = {"POISONPOWDER", "POISON_GAS", "TOXIC"}
CONFUSION = {"SUPERSONIC", "CONFUSE_RAY", "SWEET_KISS", "SWAGGER"}
SELF_HEAL = {"REST", "RECOVER", "SOFTBOILED", "MILK_DRINK", "MORNING_SUN", "SYNTHESIS", "MOONLIGHT"}
SACRIFICES = {"EXPLOSION", "SELFDESTRUCT"}
HEAL_ITEMS = {"FULL_RESTORE", "MAX_POTION", "HYPER_POTION", "SUPER_POTION", "POTION", "FRESH_WATER", "SODA_POP",
              "LEMONADE", "MOOMOO_MILK", "BERRY_JUICE", "ENERGYPOWDER", "ENERGY_ROOT"}
# What stops a Pokemon that sets up (gleaming_ai PR 4): slowing it down,
# clearing or lowering the boost, or forcing it out.
ANSWERS = SLEEP | PARALYSIS | {"TOXIC", "LEECH_SEED", "HAZE", "ROAR", "WHIRLWIND", "ENCORE", "PERISH_SONG",
                               "GROWL", "CHARM", "SCARY_FACE", "STRING_SHOT", "COTTON_SPORE"}
RACE_STATS = ("attack", "specialAttack", "speed")
BADGES = ("0", "1-2", "3-4", "5-7", "8", "9+")
LEVELS = ("crystal", "improved", "sharp")
MAX_TURNS = 80


def bucket(b):
    b = int(b)
    return "0" if b == 0 else "1-2" if b <= 2 else "3-4" if b <= 4 else "5-7" if b <= 7 else "8" if b == 8 else "9+"


def load(path):
    with open(path) as f:
        return list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))


def pct(a, b):
    return round(100 * a / max(1, b), 1)


def measure(rows, level):
    R = [r for r in rows if r["ai"] == level]
    if not R:
        return None
    m = {}
    ends = [r for r in R if r["act"] == "END"]
    n = max(1, len(ends))
    m["battles"] = len(ends)
    m["AI wins"] = sum(1 for r in ends if int(r["pAlive"]) == 0)
    bosses = [r for r in ends if r["boss"] == "1"]
    m["bosses"] = len(bosses)
    m["bosses that win"] = sum(1 for r in bosses if int(r["pAlive"]) == 0)
    m["player KOs per battle"] = round(sum(int(r["pTeam"] or 6) - int(r["pAlive"]) for r in ends) / n, 2)
    m["turns per battle"] = round(sum(int(r["turn"]) for r in ends) / n, 1)
    m["stalled battles (%d turns)" % MAX_TURNS] = sum(
        1 for r in ends if int(r["turn"]) >= MAX_TURNS and int(r["pAlive"]) > 0 and int(r["eAlive"]) > 0)
    D = [r for r in R if r["act"] in ("move", "switch", "item")]
    acts = C.Counter(r["act"] for r in D)
    m["switches"], m["items"] = acts["switch"], acts["item"]
    M = [r for r in D if r["act"] == "move" and r["chosen"]]
    free = [r for r in M if "|" in r["scores"] or r["flags"] == "hook"]
    m["free choices"] = len(free)
    m["non-damaging %"] = pct(sum(1 for r in free if r["power"] == "0"), len(free))
    mixed = 0
    for r in free:
        t = r["tied"].split(",")
        if len(t) < 2:
            continue
        pw = {p.split(":")[0]: int(p.split(":")[2]) for p in r["scores"].split("|")}
        if any(pw.get(i, 0) > 0 for i in t) and any(pw.get(i, 0) == 0 for i in t):
            mixed += 1
    m["attack-vs-status coin flips %"] = pct(mixed, len(free))
    ko = C.defaultdict(lambda: [0, 0])
    instead = C.Counter()
    for r in free:
        kos = [x for x in r["koMoves"].split(",") if x and x not in SACRIFICES]
        if kos:
            k = bucket(r["badges"])
            ko[k][0] += 1
            if r["chosen"] not in kos:
                ko[k][1] += 1
                instead[r["chosen"]] += 1
    tot = [sum(v[0] for v in ko.values()), sum(v[1] for v in ko.values())]
    m["KO in hand"] = tot[0]
    m["KO not taken %"] = pct(tot[1], tot[0])
    for k in BADGES:
        if ko[k][0]:
            m["  KO not taken %%, %s badges" % k] = pct(ko[k][1], ko[k][0])
    m["_instead"] = instead
    fail, used = C.Counter(), C.Counter()
    for r in M:
        used[r["chosen"]] += 1
        if "failed" in r["result"] or "immune" in r["result"]:
            fail[r["chosen"]] += 1
    m["moves that did nothing"] = sum(fail.values())
    m["  of them into an immunity"] = sum(1 for r in M if "immune" in r["result"])
    # Crystal's own rule (a trainer's status and stat-down moves miss a
    # quarter of the time): not the AI's choice, not counted above.
    m["Crystal's 1/4 miss for trainers' status moves"] = sum(1 for r in M if "aimiss" in r["result"])
    m["_fail"], m["_used"] = fail, used
    # A status move "in the set": every free choice whose Pokemon knows it
    # (a move the mod picked on its own records no scores of the others).
    power = {}
    for r in M:
        power[r["chosen"]] = r["power"]
        for p in r["scores"].split("|"):
            if p.count(":") == 2:
                mid, _, pw = p.split(":")
                power[mid] = pw
    chances, uses = C.Counter(), C.Counter()
    for r in free:
        for mid in set(x for x in r["eMoves"].split(",") if x):
            if power.get(mid) == "0":
                chances[mid] += 1
        if r["power"] == "0":
            uses[r["chosen"]] += 1
    m["_chances"], m["_uses"] = chances, uses

    def group(moves, healthy=True):
        av = [r for r in free if any(x in moves for x in r["eMoves"].split(",")) and not (healthy and r["pStatus"])]
        return len(av), sum(1 for r in av if r["chosen"] in moves)
    m["_sleep"], m["_para"] = group(SLEEP), group(PARALYSIS)
    m["sleep used % (healthy target)"] = pct(m["_sleep"][1], m["_sleep"][0])
    m["paralysis used % (healthy target)"] = pct(m["_para"][1], m["_para"][0])
    m["status move on a target that has one"] = sum(
        1 for r in M if r["pStatus"] and r["chosen"] in SLEEP | PARALYSIS | POISON)
    m["self-heal moves above 75% HP"] = sum(1 for r in M if r["chosen"] in SELF_HEAL and int(r["eHp"]) > 75)
    sac = [r for r in M if r["chosen"] in SACRIFICES]
    m["Self-Destruct / Explosion"] = len(sac)
    m["  at more than half HP"] = sum(1 for r in sac if int(r["eHp"]) > 50)
    low = [r for r in free if int(r["eHp"]) <= 25]
    m["status moves at a quarter HP or less"] = sum(1 for r in low if r["power"] == "0")
    heals = [r for r in D if r["act"] == "item" and r["chosen"] in HEAL_ITEMS]
    m["heal items"] = len(heals)
    m["  with a KO in hand"] = sum(1 for r in heals if r["koMoves"])
    m["  above half HP"] = sum(1 for r in heals if int(r["eHp"]) > 50)
    sw = [r for r in D if r["act"] == "switch"]
    m["switches with a KO in hand"] = sum(1 for r in sw if r["koMoves"])
    b2b, per, prev = 0, C.Counter(), None
    for r in R:
        if r["act"] == "switch":
            per[(r["class"], r["member"], r["pSpecies"])] += 1
            if (prev is not None and prev["act"] == "switch" and prev["class"] == r["class"]
                    and prev["member"] == r["member"] and int(r["turn"]) == int(prev["turn"]) + 1):
                b2b += 1
        prev = r
    m["switches the turn after a switch"] = b2b
    # A Pokemon switched in that fell before it acted: the next decision of
    # that battle is a replacement's first turn.
    fell, nxt = 0, {}
    for r in reversed(R):
        key = (r["class"], r["member"])
        if r["act"] == "switch" and nxt.get(key) is not None and nxt[key].get("fresh") == "1":
            fell += 1
        if r["act"] in ("move", "switch", "item"):
            nxt[key] = r
    m["  switched in and fell before acting"] = fell
    m["3+ switches against one player Pokemon"] = sum(1 for v in per.values() if v >= 3)
    runs, k, prev = 0, 0, None
    for r in D:
        key = (r["class"], r["member"], r["eSpecies"], r["chosen"])
        status = r["act"] == "move" and r["power"] == "0"
        if status and key == prev:
            k += 1
            if k == 3:
                runs += 1
        else:
            k = 1 if status else 0
        prev = key if status else None
    m["same status move 3 turns running"] = runs

    # The set-up race (--policy setup): enemy decisions while the player's
    # Pokemon is at +1 or more in Attack, Sp. Atk or Speed.
    def boost(r):
        top = 0
        for part in r["pStages"].split(","):
            if "=" in part:
                k, v = part.split("=")
                if k in RACE_STATS:
                    top = max(top, int(v))
        return top
    # The human player (--policy human, PR 5): what it did, and the rules
    # only it can provoke.
    if any(r.get("pAct") in ("switch", "item") for r in D):
        pacts = C.Counter(r.get("pAct") for r in D)
        m["player switches / potions"] = "%d / %d" % (pacts["switch"], pacts["item"])
        m["sleep moves while a benched player Pokemon sleeps"] = sum(
            1 for r in M if r["chosen"] in SLEEP and int(r.get("pBenchAsleep") or 0) > 0)
        m["sleep moves into a Pokemon that slept before"] = sum(
            1 for r in M if r["chosen"] in SLEEP and r.get("pSleptBefore") == "1")
    # The replacement after a faint: its first turn.
    fresh = [r for r in D if r.get("fresh") == "1"]
    if fresh:
        m["replacements (first turn)"] = len(fresh)
        m["  fell on their first turn"] = sum(1 for r in fresh if "fell" in r["result"])
        m["  with a KO in hand on their first turn"] = sum(1 for r in fresh if r["koMoves"])
    # Sucker Punch (Gleaming Moveset): failures, and uses against a Pokemon
    # that made it fail before.
    sp = [r for r in M if r["chosen"] == "SUCKER_PUNCH"]
    if sp:
        m["Sucker Punch used / failed"] = "%d / %d" % (len(sp), sum(1 for r in sp if "failed" in r["result"]))
        m["  again after it failed on that Pokemon"] = sum(1 for r in sp if r.get("baited") == "1")
    # Gleaming Abilities (abilities PR 11): moves the player's ability
    # stopped or drank, and the enemy's Pokemon sent in with Intimidate.
    if any(r.get("pAbility") for r in D):
        stopped = [r for r in M if r.get("stoppedBy")]
        m["moves the player's ability stopped"] = len(stopped)
        m["  after the ability was shown"] = sum(1 for r in stopped if r.get("pAbilitySeen") == "1")
        m["_stopped"] = C.Counter(r["stoppedBy"] for r in stopped)
        came = [r for r in D if r.get("fresh") == "1"]
        m["replacements with Intimidate"] = sum(1 for r in came if r.get("eAbility") == "INTIMIDATE")
    facing = [r for r in D if boost(r) >= 1]
    if facing:
        m["decisions facing a boosted player"] = len(facing)
        m["  answered (switch, status, Haze, Roar, stat-down)"] = sum(
            1 for r in facing if r["act"] == "switch" or (r["act"] == "move" and r["chosen"] in ANSWERS))
        m["  facing +6"] = sum(1 for r in facing if boost(r) >= 6)
    return m


def fmt(a, b):
    if b is None:
        return str(a)
    return "%s -> %s" % (b, a) if a != b else str(a)


def table(title, now, before, keys):
    print("  " + title)
    for k in keys:
        print("    %-30s %s" % (k, fmt(now(k), before(k) if before else None)))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tsv")
    ap.add_argument("--base")
    ap.add_argument("--top", type=int, default=20)
    o = ap.parse_args()
    rows = load(o.tsv)
    base = load(o.base) if o.base else None
    for level in [x for x in LEVELS if any(r["ai"] == x for r in rows)]:
        m = measure(rows, level)
        bm = measure(base, level) if base else None
        if bm is None and base:
            # an AI level against Crystal's: the base's crystal rows
            bm = measure(base, "crystal")
        print("=" * 70)
        print("TRAINER AI %s%s" % (level.upper(), "  (before -> after)" if bm else ""))
        for k, v in m.items():
            if not k.startswith("_"):
                print("  %-44s %s" % (k, fmt(v, bm.get(k) if bm else None)))

        def top(counter, other):
            keys = set(x for x, _ in counter.most_common(o.top))
            if other:
                keys |= set(x for x, _ in other.most_common(o.top))
            return sorted(keys, key=lambda x: (-max(counter[x], other[x] if other else 0), x))
        table("chosen instead of a knock-out:", lambda x: m["_instead"][x],
              bm and (lambda x: bm["_instead"][x]), top(m["_instead"], bm and bm["_instead"]))
        table("moves that did nothing (failed or immune / used):",
              lambda x: "%d/%d" % (m["_fail"][x], m["_used"][x]),
              bm and (lambda x: "%d/%d" % (bm["_fail"][x], bm["_used"][x])), top(m["_fail"], bm and bm["_fail"]))
        table("status moves (used / in the set on a free choice):",
              lambda x: "%d/%d" % (m["_uses"][x], m["_chances"][x]),
              bm and (lambda x: "%d/%d" % (bm["_uses"][x], bm["_chances"][x])), top(m["_uses"], bm and bm["_uses"]))
        if "_stopped" in m:
            empty = C.Counter()
            table("moves the player's ability stopped, by ability:", lambda x: m["_stopped"][x],
                  bm and (lambda x: bm.get("_stopped", empty)[x]),
                  top(m["_stopped"], bm and bm.get("_stopped", empty)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
