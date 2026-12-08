#!/usr/bin/env bash
# Checks out unmodified gen1recomp at the commit the mods are pinned to, in
# .upstream/ (ignored by git: it is never committed, launcher included).  The
# tests take the engine's modules from there; nothing of the engine is in
# this repository.
#
#   tools/upstream.sh            clone or update to the pinned commit
#
# Moving the pin is a pull request of its own that reruns every test.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/bryanthaboi/gen1recomp.git}"
# A release tag and the commit it names; the commit is what is checked out,
# the tag says which release that is.
UPSTREAM_REF="v0.4.7"
UPSTREAM_COMMIT="b4bb2876c2579dc1f659584d251406cc7e8fb2f4"
DIR="$ROOT/.upstream"

if [ ! -d "$DIR/.git" ]; then
  git clone --no-tags --filter=blob:none "$UPSTREAM_URL" "$DIR"
fi
if ! git -C "$DIR" cat-file -e "$UPSTREAM_COMMIT^{commit}" 2>/dev/null; then
  git -C "$DIR" fetch --no-tags origin "refs/tags/$UPSTREAM_REF:refs/tags/$UPSTREAM_REF"
fi
git -C "$DIR" checkout -q --detach "$UPSTREAM_COMMIT"

# Untracked files are expected (LOVE's own, a mod installed by hand); edits
# to upstream's tracked files are not: the mods must run on gen1recomp as it is.
if [ -n "$(git -C "$DIR" status --porcelain --untracked-files=no)" ]; then
  echo "error: .upstream has local changes to gen1recomp's own files:" >&2
  git -C "$DIR" status --short --untracked-files=no >&2
  exit 1
fi
echo "gen1recomp $UPSTREAM_REF ($UPSTREAM_COMMIT) in $DIR"
