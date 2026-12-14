#!/usr/bin/env bash
# Builds the Release files for every mod in mods/, from the committed tree,
# the same way every time:
#   <out>/<id>-<version>.zip          the mod's folder at the zip's root
#                                     (its tests/ left out, LICENSE.md added)
#   <out>/<id>-<version>.zip.sha256
#   <out>/index-listing/mods/gpicart@<id>/   (--github) the mod index entry:
#                                     docs/dev/index-listing/<id>/ plus this
#                                     release's manifest values (the
#                                     listing's games must match the
#                                     manifest's and be among its tags;
#                                     its hard dependencies as strings)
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
if [ -n "$(git status --porcelain -- mods LICENSE.md)" ]; then
  echo "warning: mods/ or LICENSE.md have uncommitted changes; the zips are built from HEAD without them" >&2
fi
COMMIT="$(git rev-parse HEAD)"
STAMP="$(git log -1 --format=%ct HEAD)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
PARTS=(mods LICENSE.md)
if git cat-file -e HEAD:docs/dev/index-listing 2>/dev/null; then PARTS+=(docs/dev/index-listing); fi
git -c core.autocrlf=false archive --format=tar HEAD "${PARTS[@]}" | tar -x -C "$WORK"

python3 -I - "$WORK" "$OUT" "$STAMP" "$GITHUB" "$DEV" "$DEV_ONLY" <<'PY'
import hashlib, json, os, shutil, sys, time, zipfile
work, out, stamp, github = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4] == "1"
dev, dev_only = sys.argv[5] == "1", set(sys.argv[6].split())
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
    with open(zpath + ".sha256", "w") as fh:
        fh.write(f"{sha}  {os.path.basename(zpath)}\n")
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
        dest = os.path.join(out, "index-listing", "mods", f"{meta['author']}@{i}")
        os.makedirs(dest, exist_ok=True)
        with open(os.path.join(dest, "meta.json"), "w", encoding="utf-8") as fh:
            json.dump(meta, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        shutil.copyfile(os.path.join(tpl, "description.md"), os.path.join(dest, "description.md"))
        print(f"  {dest}/")
print(f"{'development build' if dev else 'release'} {version}: {len(ids)} mod(s)")
PY
echo "from $COMMIT"
