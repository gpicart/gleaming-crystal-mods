#!/usr/bin/env python3
"""Writes mods/gleaming_wild/src/Tables.lua: Gold's and Silver's grass and
water tables (docs/dev/wild-plan.md, PR 1).

The player only has a Crystal ROM, so Gold's and Silver's wild Pokemon come
from the public disassembly (pret/pokegold, data/wild/*.asm, both versions
behind `IF DEF(_GOLD)` / `ELIF DEF(_SILVER)`), written once as data and
committed.  Rates are the ROM's bytes (`n percent` = n * 255 / 100, as
RGBDS's `percent` macro writes them), levels and species as the files give
them.

    python3 tools/wild_tables.py [<pokegold data/wild dir>]

With no directory the four files are fetched from raw.githubusercontent.com
at the pinned commit below.
"""
import os
import re
import sys
import urllib.request

POKEGOLD_COMMIT = "5141f8d2348550609e7a9d181fb4c82007254805"
FILES = ("johto_grass", "kanto_grass", "johto_water", "kanto_water")
OUT = os.path.join(os.path.dirname(__file__), "..", "mods", "gleaming_wild", "src", "Tables.lua")
TIMES = ("MORN", "DAY", "NITE")


def read(source, name):
    if source:
        with open(os.path.join(source, name + ".asm"), encoding="utf-8") as f:
            return f.read()
    url = "https://raw.githubusercontent.com/pret/pokegold/%s/data/wild/%s.asm" % (POKEGOLD_COMMIT, name)
    with urllib.request.urlopen(url) as r:
        return r.read().decode("utf-8")


def parse(text, version):
    """{ map: { "rates": [..], "slots": [(level, species), ..] } } for one version."""
    rows, cur, skip, stack = {}, None, False, []
    for line in text.splitlines():
        s = line.split(";")[0].strip()
        if not s:
            continue
        m = re.match(r"IF DEF\(_(\w+)\)", s)
        if m:
            stack.append(m.group(1))
            skip = m.group(1) != version
            continue
        m = re.match(r"ELIF DEF\(_(\w+)\)", s)
        if m:
            skip = m.group(1) != version
            continue
        if s == "ELSE":
            skip = stack[-1] == version
            continue
        if s == "ENDC":
            stack.pop()
            skip = False
            continue
        if skip:
            continue
        m = re.match(r"def_(grass|water)_wildmons (\w+)", s)
        if m:
            cur = {"rates": [], "slots": []}
            rows[m.group(2)] = cur
            continue
        if s.startswith("end_"):
            cur = None
            continue
        if cur is None or s.endswith(":"):
            continue
        m = re.match(r"db (\d+) percent(?:, (\d+) percent, (\d+) percent)?$", s)
        if m:
            cur["rates"] = [int(x) * 255 // 100 for x in m.groups() if x]
            continue
        m = re.match(r"db (\d+), (\w+)$", s)
        if m:
            cur["slots"].append((int(m.group(1)), m.group(2)))
            continue
        raise SystemExit("unknown line: %r" % s)
    return rows


def slots_text(slots):
    return " ".join("%d %s" % slot for slot in slots)


def lua(tables):
    out = [
        "-- Gold's and Silver's grass and water tables, written by tools/wild_tables.py",
        "-- from pret/pokegold data/wild/*.asm (docs/dev/wild-plan.md).  Do not edit",
        "-- by hand: run the tool again.",
        "--",
        "-- grass[map] = { rates = { MORN, DAY, NITE }, MORN/DAY/NITE = \"level SPECIES ...\" }",
        "--   (seven slots each, Crystal's 30/30/20/10/5/4/1 percent order)",
        "-- water[map] = { rate, \"level SPECIES ...\" } (three slots, 60/30/10)",
        "-- Rates are the ROM's bytes out of 256.",
        "return {",
    ]
    for version in ("GOLD", "SILVER"):
        grass, water = tables[version]
        out.append("  %s = {" % version)
        out.append("    grass = {")
        for name in sorted(grass):
            row = grass[name]
            if len(row["slots"]) != 21 or len(row["rates"]) != 3:
                raise SystemExit("%s %s: bad grass row" % (version, name))
            out.append("      %s = { rates = { %d, %d, %d }," % ((name,) + tuple(row["rates"])))
            for i, time in enumerate(TIMES):
                out.append("        %s = \"%s\"," % (time, slots_text(row["slots"][i * 7:(i + 1) * 7])))
            out.append("      },")
        out.append("    },")
        out.append("    water = {")
        for name in sorted(water):
            row = water[name]
            if len(row["slots"]) != 3 or len(row["rates"]) != 1:
                raise SystemExit("%s %s: bad water row" % (version, name))
            out.append("      %s = { %d, \"%s\" }," % (name, row["rates"][0], slots_text(row["slots"])))
        out.append("    },")
        out.append("  },")
    out.append("}")
    return "\n".join(out) + "\n"


def main():
    source = sys.argv[1] if len(sys.argv) > 1 else None
    texts = {name: read(source, name) for name in FILES}
    tables = {}
    for version in ("GOLD", "SILVER"):
        grass, water = {}, {}
        for name in FILES:
            (grass if name.endswith("grass") else water).update(parse(texts[name], version))
        tables[version] = (grass, water)
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(lua(tables))
    print("wrote %s: %s" % (os.path.normpath(OUT), ", ".join(
        "%s %d grass + %d water" % (v, len(tables[v][0]), len(tables[v][1])) for v in tables)))


if __name__ == "__main__":
    main()
