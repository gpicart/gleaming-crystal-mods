# Releasing

Every mod in this repository shares one version number: the launcher reads
a mod's version from the Release tag (`ModUpdate`), and every Release
carries every mod's zip, named `<id>-<version>.zip`.

1. A pull request sets the new version in every `mods/*/manifest.json` and
   turns the CHANGELOG's "Unreleased" heading into the version with the
   publishing day's date. `tools/release.sh` refuses to build when two
   manifests disagree.
2. Before it merges: the tests and checks (CONTRIBUTING.md), and the
   drivers of the mods that changed (`mods/<id>/tests/drivers/*.lua`), on a
   computer with LOVE and the player's own Crystal ROM:

       CRYSTAL_ROM=<rom> tools/driver.sh mods/<id>/tests/drivers/<x>.lua [<other mod folder>]

   `tools/driver.sh` copies every `mods/<id>/` into `.upstream/mods/` for
   the run and takes them out after; another author's mod (Gmarc's Voxel
   Mod) is unpacked from its own Release and passed as an extra folder.
   A mod that also claims Gold or Silver runs its drivers there too, with
   that game's ROM (`VERSION=gold GOLD_ROM=<rom>`, `VERSION=silver
   SILVER_ROM=<rom>`); `tools/drivers/boot.lua` checks the harness itself
   on any of the three. Each cartridge (`carts/README.md`) is played
   once, from a build of the branch:

       tools/release.sh dist/
       CART=dist/<cart>-<version>.g1rcart DRIVER_MODS="<its pinned ids>" \
         CRYSTAL_ROM=<rom> tools/driver.sh tools/drivers/carts.lua
3. After the merge, from a fresh clone of `main`:

       tools/release.sh --github dist/

   It writes each `<id>-<version>.zip` and
   `dist/index-listing/mods/gpicart@<id>/` for the mod index; then each
   cartridge, `<cart>-<version>.g1rcart` (pinning the zips just built, by
   sha256), its Lua-free bundle `cart-<cart>.zip` and
   `dist/index-listing/carts/gpicart@<cart>/`; last, one `sha256sums.txt`
   with the sha256 of every zip and cartridge (`sha256sum -c` reads it;
   the launcher reads no sum file). It needs `.upstream/` at the
   pinned commit (`tools/upstream.sh`) for the engine's cartkit. The zips are
   built from the commit with `core.autocrlf` off, and `sha256sums.txt`,
   `cart.json` and `meta.json` files are written with LF line ends, so a
   Windows clone gives the same mod zips' content. The zips' bytes still
   differ between computers (each Python's zlib), and so do the sha256 a
   cartridge pins: every file of a Release comes from one build.
4. A Release is created as a **draft**: tag `v<version>` on the merge
   commit, not a pre-release, every zip, each `<cart>-<version>.g1rcart`,
   each `cart-<cart>.zip` and `sha256sums.txt` as assets (49 for 1.0.0).
   A picture for the root README is one more asset, never a file in the
   repository. The README links it at a fixed tag
   (`releases/download/v1.0.2/gleaming-mods-showcase.png`), so it shows once
   that Release is published and later Releases need not carry it.
   The notes are short: what the release is, and links to the README and
   the CHANGELOG at the tag (GitHub cuts a Release's notes at 125,000
   characters; 1.0.0's CHANGELOG section is longer). The owner publishes
   it.

The debug menu (`gleaming_debug`) is a development tool and is never part
of a Release: `tools/release.sh` skips it and it has no index entry.
`tools/release.sh --dev dist-dev/` builds its zip alone, the same way, to
install by hand.
5. For a mod new to the index, or when its entry changes, a pull request to
   the mod index sends `index-listing/mods/gpicart@<id>/`. The fixed fields
   and description live in `docs/dev/index-listing/<id>/`. A cartridge's
   entry is `index-listing/carts/gpicart@<cart>/`, from `carts/<cart>/`.

## Packs

The seven `mods/gleaming_pack_*/` folders ([packs-plan.md](packs-plan.md)) are
released like any other mod: same version, their own zip and sum,
their own index entry. `tools/release.sh` writes each listing's
`dependencies` from the manifest, so a pack's entry in the index shows
which members are missing.

- **A new mod** goes into exactly one pack (or into `NO_PACK` in
  `tests/packs_test.lua`, as Gleaming Unlocks is): add it to the pack's
  manifest with its own hard dependencies, flat, to the pack's README and
  index description, to `MEMBERS` in the test, and tag its listing
  `pack-<name>`. `tests/packs_test.lua` fails until all of that agrees.
- **A mod that gains or loses a game** can change a pack's games: a pack
  runs on the games all its dependencies run on. Change the pack's
  manifest, listing (`games` and the game tags), README and the Games
  column of the Packs tables in the root README and docs/mods.md together.
- **After the first public Release**, the owner installs one pack in the
  real launcher on Windows, from the index and from a dropped zip, and
  checks that Pull All Available brings every member. That is the only
  check that needs the published repository.
