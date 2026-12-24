#!/usr/bin/env bash
# Builds the Release files for every mod in mods/, from the committed tree,
# the same way every time:
#   <out>/<id>-<version>.zip          the mod's folder at the zip's root
#                                     (its tests/ left out, LICENSE.md added)
#   <out>/index-listing/mods/gpicart@<id>/   (--github) the mod index entry:
#                                     docs/dev/index-listing/<id>/ plus this
#                                     release's manifest values (the
#                                     listing's games must match the
#                                     manifest's and be among its tags;
#                                     its hard dependencies as strings,
#                                     its conflicts; summary and categories
#                                     checked against the index's schema)
#   <out>/<cart>-<version>.g1rcart    each cartridge in carts/ (carts/README.md):
#                                     its template with this repository's pins
#                                     filled in (version, zip sha256), packed by
#                                     the engine's tools/cartkit.py
#   <out>/cart-<cart>.zip             (--github) the cartridge as a Lua-free cart
#                                     bundle (cart.json and label.png) for the
#                                     mod index's cart listing
#   <out>/index-listing/carts/gpicart@<cart>/   (--github) its index entry
#   <out>/sha256sums.txt              the sha256 of every zip and cartridge
#                                     above, as sha256sum writes them
#
#   tools/release.sh [--github] [<out dir>]     (default: dist/)
#   tools/release.sh --dev [<out dir>]          the development-only mods
#
# Development-only mods (DEV_ONLY below: gleaming_debug, the debug menu)
# are never part of a Release and have no index entry: the plain build
# skips them, and --dev builds their zips alone, the same way, for testing
# by hand.
#
# All the mods here share one version (the launcher reads it from the
# Release tag): every manifest must carry the same one, or nothing is built.
# The zips are built from HEAD (git archive with core.autocrlf off, so a
# Windows checkout packs the same bytes), with sorted entries, the commit's
# time on every file and fixed permissions: the same commit gives the same
# content.  Each is named <id>-<version>.zip, the name the launcher looks
# for first in a Release (ModUpdate.pickZipAsset).
#
# The cartridges pin the zips just built, so they need the engine's cartkit:
# .upstream/ at the pinned commit (tools/upstream.sh).  --dev builds none.
#
# Nothing is tagged, uploaded or published: the Release is created as a
# draft and the owner publishes it (docs/dev/releasing.md).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GITHUB=0
DEV=0
DEV_ONLY="gleaming_debug"
if [ "${1:-}" = "--github" ]; then GITHUB=1; shift
elif [ "${1:-}" = "--dev" ]; then DEV=1; shift; fi
OUT="${1:-$ROOT/dist}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
cd "$ROOT"
if [ -n "$(git status --porcelain -- mods carts LICENSE.md)" ]; then
  echo "warning: mods/, carts/ or LICENSE.md have uncommitted changes; the zips are built from HEAD without them" >&2
fi
ENGINE="$ROOT/.upstream"
if [ "$DEV" = 0 ]; then
  pinned="$(sed -n 's/^UPSTREAM_COMMIT="\([0-9a-f]*\)"$/\1/p' tools/upstream.sh)"
  head="$(git -C "$ENGINE" rev-parse HEAD 2>/dev/null || true)"
  if [ -z "$head" ] || [ "$head" != "$pinned" ]; then
    echo "error: .upstream is not at the pinned commit $pinned (the cartridges need its cartkit): run tools/upstream.sh" >&2
    exit 1
  fi
fi
COMMIT="$(git rev-parse HEAD)"
STAMP="$(git log -1 --format=%ct HEAD)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
PARTS=(mods LICENSE.md)
if git cat-file -e HEAD:docs/dev/index-listing 2>/dev/null; then PARTS+=(docs/dev/index-listing); fi
if git cat-file -e HEAD:carts 2>/dev/null; then PARTS+=(carts); fi
git -c core.autocrlf=false archive --format=tar HEAD "${PARTS[@]}" | tar -x -C "$WORK"

python3 -I - "$WORK" "$OUT" "$STAMP" "$GITHUB" "$DEV" "$DEV_ONLY" "$ENGINE" <<'PY'
import hashlib, json, os, shutil, subprocess, sys, time, zipfile

# The mod index's categories (gen1recomp-mod-index schema/mod.schema.json).
INDEX_CATEGORIES = {"GAMEPLAY", "CONTENT", "BALANCE", "ART", "AUDIO", "UI", "QOL", "TRANSLATION",
                    "TOTAL_CONVERSION", "LIBRARY", "TOOL", "OTHER"}
work, out, stamp, github = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4] == "1"
dev, dev_only, engine = sys.argv[5] == "1", set(sys.argv[6].split()), sys.argv[7]
when = time.gmtime(max(stamp, 315532800))[:6]   # zip dates start in 1980
mods_dir = os.path.join(work, "mods")
ids = sorted(d for d in os.listdir(mods_dir) if os.path.isfile(os.path.join(mods_dir, d, "manifest.json")))
for i in sorted(set(ids) - dev_only if dev else set(ids) & dev_only):
    print(f"  skipped {i} ({'released' if dev else 'development only'})")
ids = [i for i in ids if (i in dev_only) == dev]
if not ids:
    sys.exit("error: no mod in mods/" + (" is development only" if dev else ""))
manifests = {i: json.load(open(os.path.join(mods_dir, i, "manifest.json"), encoding="utf-8")) for i in ids}
versions = {m["version"] for m in manifests.values()}
if len(versions) != 1:
    sys.exit("error: the mods carry different versions: " + ", ".join(f"{i} {m['version']}" for i, m in manifests.items()))
version = versions.pop()
for i, m in manifests.items():
    if m.get("id") != i:
        sys.exit(f"error: mods/{i}/manifest.json names id {m.get('id')}")
shas = {}
for i in ids:
    folder = os.path.join(mods_dir, i)
    shutil.rmtree(os.path.join(folder, "tests"), ignore_errors=True)
    shutil.copyfile(os.path.join(work, "LICENSE.md"), os.path.join(folder, "LICENSE.md"))
    paths = []
    for d, dirs, files in os.walk(folder):
        dirs.sort()
        rel = os.path.relpath(d, mods_dir).replace(os.sep, "/")
        paths.append((rel + "/", None))
        for f in sorted(files):
            paths.append((rel + "/" + f, os.path.join(d, f)))
    paths.sort()
    zpath = os.path.join(out, f"{i}-{version}.zip")
    with zipfile.ZipFile(zpath, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for name, src in paths:
            info = zipfile.ZipInfo(name, when)
            info.create_system = 3
            if src is None:
                info.external_attr = (0o40755 << 16) | 0x10
                z.writestr(info, b"")
            else:
                info.external_attr = 0o100644 << 16
                info.compress_type = zipfile.ZIP_DEFLATED
                with open(src, "rb") as fh:
                    z.writestr(info, fh.read())
    sha = hashlib.sha256(open(zpath, "rb").read()).hexdigest()
    shas[i] = sha
    print(f"  {zpath}\n  sha256 {sha}")
    if github:
        tpl = os.path.join(work, "docs", "dev", "index-listing", i)
        if not os.path.isfile(os.path.join(tpl, "meta.json")):
            sys.exit(f"error: no docs/dev/index-listing/{i}/meta.json")
        meta = json.load(open(os.path.join(tpl, "meta.json"), encoding="utf-8"))
        m = manifests[i]
        if meta.get("games") != m["games"]:
            sys.exit(f"error: docs/dev/index-listing/{i}/meta.json games {meta.get('games')} "
                     f"differ from the manifest's {m['games']}")
        missing = [g for g in m["games"] if g not in meta.get("tags", [])]
        if missing:
            sys.exit(f"error: docs/dev/index-listing/{i}/meta.json tags lack the games {missing}")
        meta.update(version=version, api=m["api"], game_version=m["game_version"],
                    profile=m["profile"], permissions=m["permissions"], games=m["games"])
        # The index's dependencies are strings ("id@range"); a manifest's
        # entry limited to some games (a table) goes as "id@range#owner/repo",
        # its games left out: the index warns before an install, the
        # launcher decides per game.
        deps = [d if isinstance(d, str) else f"{d['id']}@{d['range']}#{d['github']}"
                for d in m.get("dependencies", [])]
        if deps:
            meta["dependencies"] = deps
        conflicts = [c if isinstance(c, str) else c["id"] for c in m.get("conflicts", [])]
        if conflicts:
            meta["conflicts"] = conflicts
        # The mod index's schema refuses these; fail here, not on its pull request.
        if len(meta.get("summary", "")) > 200:
            sys.exit(f"error: docs/dev/index-listing/{i}/meta.json summary is over 200 characters")
        bad = [c for c in meta.get("categories", []) if c not in INDEX_CATEGORIES]
        if bad:
            sys.exit(f"error: docs/dev/index-listing/{i}/meta.json categories {bad} are not the index's")
        dest = os.path.join(out, "index-listing", "mods", f"{meta['author']}@{i}")
        os.makedirs(dest, exist_ok=True)
        with open(os.path.join(dest, "meta.json"), "w", encoding="utf-8", newline="\n") as fh:
            json.dump(meta, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        shutil.copyfile(os.path.join(tpl, "description.md"), os.path.join(dest, "description.md"))
        print(f"  {dest}/")

# The cartridges (carts/README.md): each template's pins of this repository
# get this release's version and zip sha256; a pin of another repository
# stays as written.  The load order is the one the
# engine's loader keeps (Loader:_order): dependencies, optional ones too,
# before the mods that name them, then priority, then id; a pin with no
# manifest here comes first.
def dep_id(spec):
    return (spec if isinstance(spec, str) else spec["id"]).split("@")[0].split("#")[0]

def load_order(pins):
    pending = [p["id"] for p in pins]
    before = {}
    for pid in pending:
        m = manifests.get(pid, {})
        deps = [dep_id(d) for d in m.get("dependencies", []) + m.get("optional_dependencies", [])]
        before[pid] = {d for d in deps if d in pending and d != pid}
    done, order = set(), []
    while pending:
        ready = [p for p in pending if before[p] <= done]
        if not ready:
            sys.exit("error: the cartridge's pins depend on each other in a loop: " + ", ".join(pending))
        best = min(ready, key=lambda p: (p in manifests, manifests.get(p, {}).get("priority", 0), p))
        order.append(best)
        done.add(best)
        pending.remove(best)
    return order

carts_dir = os.path.join(work, "carts")
cart_ids = [] if dev or not os.path.isdir(carts_dir) else sorted(
    d for d in os.listdir(carts_dir) if os.path.isfile(os.path.join(carts_dir, d, "cart-template.json")))
cartkit = [sys.executable, "-I", os.path.join(engine, "tools", "cartkit.py"), "--quiet", "--repo", engine]
for cid in cart_ids:
    src = os.path.join(carts_dir, cid)
    cart = json.load(open(os.path.join(src, "cart-template.json"), encoding="utf-8"))
    if cart.get("id") != cid:
        sys.exit(f"error: carts/{cid}/cart-template.json names id {cart.get('id')}")
    if cart.get("base") != "crystal":
        sys.exit(f"error: carts/{cid} must play Crystal (every pinned mod runs there)")
    engines = set()
    for pin in cart["mods"]:
        pid = pin["id"]
        if pid in manifests:
            if set(pin) - {"id", "enabled", "options"}:
                sys.exit(f"error: carts/{cid} pins {pid} with fields release.sh writes itself")
            m = manifests[pid]
            pin.update(source="github", repo=m["github"], version=version, sha256=shas[pid])
            engines.add(m["game_version"])
            # the pin's fields in cartkit's order (MOD_KEYS)
            order = ["id", "source", "repo", "version", "sha256", "enabled", "options"]
            pin_items = sorted(pin.items(), key=lambda kv: order.index(kv[0]))
            pin.clear()
            pin.update(pin_items)
        elif pid.startswith("gleaming_"):
            sys.exit(f"error: carts/{cid} pins {pid}, which is not a released mod of this repository")
    if len(engines) != 1:
        sys.exit(f"error: carts/{cid}'s mods ask for different engines: {sorted(engines)}")
    cart["version"] = version
    cart["engine"] = engines.pop()
    cart["load_order"] = load_order(cart["mods"])
    keys = ["schema", "id", "title", "version", "author", "repo", "summary", "shell", "finish",
            "label", "base", "engine", "seal", "speeds", "mods", "load_order"]
    cart = {"schema": 1, **cart}
    cart = {k: cart[k] for k in keys if k in cart}
    bundle = os.path.join(work, "cart-bundles", cid)
    os.makedirs(bundle)
    with open(os.path.join(bundle, "cart.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(cart, fh, indent=2, ensure_ascii=False)
        fh.write("\n")
    shutil.copyfile(os.path.join(src, cart["label"]), os.path.join(bundle, cart["label"]))
    gpath = os.path.join(out, f"{cid}-{version}.g1rcart")
    for step in (["validate", bundle, "--strict"], ["pack", bundle, "-o", gpath]):
        run = subprocess.run(cartkit + step, capture_output=True, text=True)
        if run.returncode != 0:
            sys.exit(f"error: cartkit {step[0]} refused carts/{cid}:\n{run.stdout}{run.stderr}")
    print(f"  {gpath} ({cart['seal']}, {len(cart['mods'])} pins)")
    if github:
        # The cart bundle: cart.json and the label at the zip's root, nothing
        # else.  The index's Lua scan opens the zip a cart listing resolves
        # to and fails on any .lua; this Release's other zips are mods, so
        # the listing names this one with downloadURL.
        bpath = os.path.join(out, f"cart-{cid}.zip")
        with zipfile.ZipFile(bpath, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
            for name in ("cart.json", cart["label"]):
                info = zipfile.ZipInfo(name, when)
                info.create_system = 3
                info.external_attr = 0o100644 << 16
                info.compress_type = zipfile.ZIP_DEFLATED
                with open(os.path.join(bundle, name), "rb") as fh:
                    z.writestr(info, fh.read())
        meta = json.load(open(os.path.join(src, "meta.json"), encoding="utf-8"))
        for key in ("summary", "version", "base", "seal", "shell", "mods", "load_order"):
            meta[key] = cart[key]
        meta["game_version"] = cart["engine"]
        dest = os.path.join(out, "index-listing", "carts", f"{meta['author']}@{cid}")
        os.makedirs(dest, exist_ok=True)
        with open(os.path.join(dest, "meta.json"), "w", encoding="utf-8", newline="\n") as fh:
            json.dump(meta, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        shutil.copyfile(os.path.join(src, "description.md"), os.path.join(dest, "description.md"))
        print(f"  {bpath}\n  {dest}/")
# One sha256sums.txt for every file of the Release (sha256sum -c reads
# it); the launcher checks no sum file, a cartridge carries its pins' own.
sums = []
for f in sorted(os.listdir(out)):
    if f.endswith(".zip") or f.endswith(".g1rcart"):
        sums.append(f"{hashlib.sha256(open(os.path.join(out, f), 'rb').read()).hexdigest()}  {f}\n")
with open(os.path.join(out, "sha256sums.txt"), "w", newline="\n") as fh:
    fh.writelines(sums)
print(f"  {os.path.join(out, 'sha256sums.txt')} ({len(sums)} files)")
print(f"{'development build' if dev else 'release'} {version}: {len(ids)} mod(s), {len(cart_ids)} cartridge(s)")
PY
echo "from $COMMIT"
