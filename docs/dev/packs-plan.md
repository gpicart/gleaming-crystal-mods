# Plan: packs and cartridges

Thirty mods are a lot to pick from one by one. This plan groups them into
six **packs**, each one an experience a player can ask for ("I want modern
battles", "I want the Gleaming look"), plus two **cartridges** that set up a
whole game in one click. The mods stay as they are: every one still
installs, switches on and off and updates on its own.

Status: plan, agreed with the owner on 2026-12-14 (stackable packs plus two
cartridges, and the README grouped by pack). PR 1 (the packs) and PR 3
(README and index) are coded; see "Changes while coding" at the end.

## The packs

| Pack (id) | Members | Games |
| --- | --- | --- |
| Gleaming Pack: Look (`gleaming_pack_look`) | ui, menus, party, box, dex, dexnav, pokegear, battle, card | Crystal |
| Gleaming Pack: Modern Battles (`gleaming_pack_modern`) | split, moveset, abilities, natures, evs, ivs, items (added with the items plan) | Crystal (see "Changes while coding") |
| Gleaming Pack: Challenge (`gleaming_pack_challenge`) | ai, difficulty, scaling (+ evs, which difficulty needs) | Crystal |
| Gleaming Pack: Comforts (`gleaming_pack_comforts`) | comforts, exp, shiny | Gold, Silver, Crystal |
| Gleaming Pack: Living Johto (`gleaming_pack_world`) | clock, agenda, daily, rockets, rivals, house, celebi (+ ui, which agenda needs) | Crystal |
| Gleaming Pack: Postgame (`gleaming_pack_postgame`) | frontier, rematch, records | Crystal |
| Gleaming Pack: Collector (`gleaming_pack_collector`) | dexnav, shiny, wild, celebi (+ ui, which dexnav needs); added 2026-12-15, taking dexnav from Look, shiny from Comforts, wild and celebi from Living Johto | Crystal |

Left out of every pack, on purpose:

- `gleaming_unlocks`: it hides information the other mods show. A pack
  would hide it from players who never asked for that.
- `gleaming_debug`: a development tool, never in a Release.

Every other released mod is in exactly one pack. A mod a pack needs only
because a member needs it (evs for Challenge, ui for Living Johto) is
listed as a dependency of that pack too. It is not counted as a member.

## What was checked

All of this is from gen1recomp v0.4.7 (`.upstream`).

- **The launcher installs missing dependencies.** After a mod is
  installed, `LauncherMods.checkDependencies` lists its missing hard
  dependencies. The launcher then shows a dialog with one button for each
  and one for all of them (`src/import/LauncherView.lua` ~6150/6192,
  `RomImporter:_startDepPull`). Each one is fetched from the GitHub repo
  named after `#` in the dependency (`resolveDependencyRepo`), and its
  zip comes from the latest Release by name `<id>-<version>.zip`
  (`ModUpdate.pickZipAsset`). That is the shape every Release of this
  repository already has.
- **The dialog does not look past the first level.** After each install
  it checks the pack again, not the mod it just installed. So a pack lists
  every member and every member's own hard dependencies, flat.
- **Dependencies can be limited to some games**
  (`src/mods/Manifest.lua`: the table form `{ id, range, github, games }`;
  `ModTargets.specApplies`). That lets Modern Battles on Gold and Silver ask
  only for natures, evs, ivs and abilities (`gold-silver-plan.md`).
  (Wrong within one generation: see "Changes while coding".)
- **A disabled dependency blocks the mod that needs it**
  (`Loader:_enforceDependencies`). If the player switches off a member,
  the pack is reported as blocked. That is harmless, since the pack runs
  nothing, but the launcher shows it as a warning.
- **Cartridges** (`src/carts/CartManifest.lua`, a `.g1rcart` file) pin up
  to 64 mods by repo, version and sha256 of the Release zip. They carry
  options per mod and play one base game. The seal is `sealed`, `sealed+`
  (a fixed set where the player may switch pins on and off) or `open`. The
  mod index lists carts beside mods (`doc.carts`). A cart keeps its saves
  apart (`saves/cart_<id>/`), and only one cart is played at a time.
- gleaming-crystal already builds a `sealed+` cart with a Lua-free cart
  bundle for the index (`tools/release.sh`, `cart/export_g1rcart.lua`,
  `.upstream/tools/cartkit.py`). This plan copies that recipe.

**Not checked, and proved first in PR 1:**

- **The index's rules for a mod that only has dependencies.** Its CI could
  reject a zip whose `main.lua` does nothing.
- **The whole path through the real launcher:** install a pack and let
  the dialog pull all its members. This needs a public Release. While the
  repository is private, the launcher cannot download from it.

## How a pack is made

- It is a mod folder, `mods/gleaming_pack_<name>/`, with a manifest, a
  `main.lua` that only logs that the pack is present, a README and an
  index listing. Category `PACK` if the index accepts a new category;
  otherwise the category of most of its members.
- `dependencies` names every member, written
  `<id>@>=<version>#gpicart/gleaming-crystal-mods`.
- It has no options and no save data, and it changes nothing in the game.
  Removing a pack leaves its members installed, and the README says so.
- It shares the repository's version, like every other mod.
- Description: one line on the experience, then the members by name.

## The two cartridges

| Cartridge (id) | Pins | Preset |
| --- | --- | --- |
| Gleaming Complete (`gleaming_complete`) | every released mod; Gmarc's Gen 2 Voxel Mod 1.0.19, on | none: each mod's defaults |
| Gleaming Hard (`gleaming_hard`) | Modern Battles + Challenge + Look | DIFFICULTY HARD |

- Both are `sealed+`, as the gleaming-crystal cartridge is: a fixed set,
  and any pin can be switched off. Base game: Crystal.
- They pin mods, never packs. A pack only matters for installing, and a
  cart already pins everything.
- `tools/release.sh` builds them after the zips, since each pin needs its
  zip's sha256. It writes `<id>.g1rcart` and the Lua-free
  `cart-<id>.zip` for the index, with a label made with the same tool as
  the gleaming-crystal label. The labels are shown to the owner before
  they are committed.
- Saves: a cart keeps its own saves. The README warns that a game started
  with the mods one by one does not carry over to a cart.

## Pull requests

1. **Packs.** Add the six pack folders. A unit test (`tests/packs_test.lua`)
   checks four things:
   - every released mod except unlocks is in exactly one pack;
   - each pack's dependencies include its members' own hard dependencies;
   - every dependency exists in `mods/`;
   - every pack has the repository's version.

   An engine test feeds a made-up Release listing to the launcher's
   `checkDependencies` and `pickZipAsset`, and checks the dialog would pull
   every member from this repository. The PR also checks the index's rules for a mod with no code
   (repository and CI), and changes the plan if they say no.
2. **Cartridges.** `tools/release.sh` builds the two carts and their
   bundles. `cartkit.py validate --strict` checks each bundle offline. A
   driver loads each cart the way `Loader.planCart` does (Crystal ROM,
   cloud) and checks every pin loads and HARD is set. The labels go to
   the owner as a picture first.
3. **README and index.** The root README gets a "Packs" section at the
   top, before the list of mods: one line per pack, and a line per
   cartridge. Each mod's index tags get `pack-<name>`. CHANGELOG and
   `releasing.md` are brought up to date.

After the first public Release, the owner tries one pack and one cart in
the real launcher on Windows. That is the only check that needs the
published repository.

## Left out

- Packs that overlap, with the same mod in two packs. That is possible,
  but "which pack has X" would stop having one answer.
- An ON/OFF option for natures, evs and ivs, so that a pack can be
  switched off in the game. Turning EVs off mid-game changes every stat
  of the team. Removing the mod is the honest way to do that.
- A cart per pack. Carts don't stack, so packs are better as mods.
- Gold and Silver cartridges. They can come later, once the Gold and
  Silver plan is done.

## Changes while coding

PR 1, 2026-12-14, against gen1recomp v0.4.7 (and the same code on its
`dev` branch that day):

- **The index takes a mod with no code.** Its schema
  (`schema/mod.schema.json`) and CONTRIBUTING ask nothing of `main.lua`
  beyond the sandbox scan, which a one-line log passes; one listing is
  already a "modpack" (a code bundle, though). Its categories are a fixed
  list with no `PACK`, so a pack takes its members' category (UI for Look,
  GAMEPLAY for the rest) and the tag `pack`. Each pack passes
  `modkit.py validate --strict` and `lint`, and its listing passes the
  index's `validate.mjs`, `check-duplicates.mjs` and `check-blocklist.mjs`.
- **`tools/release.sh` now writes `dependencies` into each listing**, as the
  index's CONTRIBUTING asks (`meta.json` matches the manifest). The index
  shows "Needs ... (not installed)" before an install from it.
- **The resolver does not open by itself after an install from the index.**
  After an index install, an update, and each pulled dependency, the
  launcher checks a stub `{ id = ... }` with no dependencies
  (`RomImporter` ~8389, ~8673). It opens for a zip dropped on the launcher
  (`_installMod` passes the real manifest) and from the mod's **Check
  dependencies** button. Each pack's README says so. "Pull All Available"
  starts every download at once; they go on while the window is open, and
  the list may empty after the first one finishes.
- **Modern Battles is for Crystal only.** The loader asks
  `ModTargets.specApplies(spec, version, generation)`, and a dependency
  with `games: ["crystal"]` matches Gold by generation. So on Gold the pack
  would still need split and moveset: left out if they are installed, a
  "missing dependency" error if not. Every pack now runs on the games all
  its dependencies run on, and Gold and Silver players install the four
  mods that run there one by one (the pack's README says so). If the engine
  ever tells games apart within a generation, this can come back.
- The tests live in `tests/` at the root (`packs_test.lua`,
  `packs_launcher_test.lua`), and `scripts/test.sh` runs them when any mod,
  listing or test changes.

PR 3, 2026-12-14:

- **Look, Modern Battles and Challenge run on Gold and Silver.** Once
  Split and Moveset (#274), Difficulty (#275) and the nine look mods (#277)
  ran there, every dependency of those three packs did, so their games
  follow (the rule above). The other three packs stay on Crystal.
- **The tag is `pack-<name>`, the id's last word** (`pack-look`,
  `pack-world`), on the pack and on each member, never on a dependency a
  pack only carries (UI is `pack-look`, not `pack-world`). The index takes
  at most eight tags of 24 characters; `tests/packs_test.lua` checks both.
- The cartridges' lines in the README and `releasing.md` come with PR 2.

PR 2, 2026-12-14:

- **Both cartridges are `open`, and pin no 3D.** gen1recomp 0.4.7 gives the
  pinned mods of a `sealed` or `sealed+` cartridge only the cartridge's
  options at every boot (`Loader:_applyCart`; its own test
  `tests/engine/cart_seal.lua`), so an option changed in OPTIONS would be
  back at the cartridge's value the next time. The owner chose `open`: the
  player's options win and are kept, a mod the cartridge does not pin may
  run beside it, and a pinned mod cannot be switched off in the cartridge
  (each Look mod has its own GLEAMING/CRYSTAL row instead). Gmarc's Voxel
  Mod is not pinned (the owner's call): Gleaming Complete pins only this
  repository's mods.
- Gleaming Complete pins Gleaming Unlocks too: it is a released mod, and
  "every released mod" is the cartridge.
- `carts/<id>/` holds a `cart-template.json`, the label, and the index
  entry's fixed fields and description (`carts/README.md`).
  `tools/release.sh` fills the pins, writes `<id>-<version>.g1rcart` (the
  name the index's `build-index.mjs` and the launcher prefer for a cart in
  a Release that also holds other carts), checks and packs it with the
  engine's cartkit, and with `--github` writes the Lua-free bundle and the
  index entry, whose `downloadURL` names the bundle: the index's Lua scan
  would otherwise open a mod's zip from the same Release.
- `tests/carts_test.lua` checks the templates; `tools/driver.sh` takes
  `CART=<file.g1rcart>` and boots the game with it, and
  `tools/drivers/carts.lua` checks the loader plays it: every pin at its
  version, on and loaded, in the cartridge's order, HARD on Gleaming Hard.
  Both pass on Crystal.
- The README's Packs section ends with the two cartridges.
