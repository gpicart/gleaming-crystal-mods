# Plan: packs and cartridges

Thirty mods are a lot to pick from one by one. This plan groups them into
six **packs**, each one an experience a player can ask for ("I want modern
battles", "I want the Gleaming look"), plus two **cartridges** that set up a
whole game in one click. The mods stay as they are: every one still
installs, switches on and off and updates on its own.

Status: plan, agreed with the owner on 2026-12-14 (stackable packs plus two
cartridges, and the README grouped by pack). Nothing coded yet.

## The packs

| Pack (id) | Members | Games |
| --- | --- | --- |
| Gleaming Pack: Look (`gleaming_pack_look`) | ui, menus, party, box, dex, dexnav, pokegear, battle, card | Crystal |
| Gleaming Pack: Modern Battles (`gleaming_pack_modern`) | split, moveset, abilities, natures, evs, ivs | Crystal; Gold and Silver get the four that run there |
| Gleaming Pack: Challenge (`gleaming_pack_challenge`) | ai, difficulty, scaling (+ evs, which difficulty needs) | Crystal |
| Gleaming Pack: Comforts (`gleaming_pack_comforts`) | comforts, exp, shiny | Crystal |
| Gleaming Pack: Living Johto (`gleaming_pack_world`) | clock, agenda, daily, rockets, rivals, house (+ ui, which agenda needs) | Crystal |
| Gleaming Pack: Postgame (`gleaming_pack_postgame`) | frontier, rematch, records | Crystal |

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
  `<id>@>=<version>#gpicart/gleaming-crystal-mods`. In Modern Battles,
  split and moveset carry `games: ["crystal"]`.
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
   every member from this repository. It checks Gold for Modern Battles
   too. The PR also checks the index's rules for a mod with no code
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
