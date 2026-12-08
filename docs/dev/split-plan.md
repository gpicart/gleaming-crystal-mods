# gleaming_split: plan

A standalone mod for the ORIGINAL Pokemon Crystal on gen1recomp: every move is
physical or special by itself (the Gen 4 rule), not by its type. First of a
family of small mods that bring Gleaming Crystal's features to vanilla Crystal.

Status: approved; PRs 1 to 5 merged, PR 6 (release) coded.

## Why another split mod

Modern Johto (MadeinTaly, MIT) already ships a split for Gen 2. It changes the
damage formula and the screens, and its README says Counter and Mirror Coat
still follow the type. This mod exists only if it is complete:

| Where Crystal decides by type (gen1recomp v0.4.7) | Modern Johto | gleaming_split |
| --- | --- | --- |
| Damage formula: which Attack/Defense, stages (`gen2/Damage.calc`) | yes | yes |
| Reflect / Light Screen (`Battle.lua`, `screen`) | yes | yes |
| Thick Club / Light Ball doubling (`attackDoubled`) | no | yes |
| Counter / Mirror Coat (`dealDamage` `kind`, `MoveRules.lua`) | no | yes |
| What the trainer AI reads (special/physical counts, last move) | no | yes |
| The player sees the category (battle move box, summary) | no | yes |
| Default | off | on |

It declares a conflict with `modern_johto` so the two never both rewrite the
same damage call.

## What comes from Gleaming and what is new

Gleaming's own split is 68 lines (`cart/runtime/MoveSplit.lua`): a
`battle.damage` hook that hands the formula a copy of `types` where the move's
type carries the move's category, and asks the screen again. That idea is
reused. Everything else in Gleaming (Counter, AI, icons) lives in layers tied
to Polished Crystal's data and is rewritten here for Crystal's own engine
paths. Gleaming's categories come from the Polished ROM; here they are a table
written by hand.

## Rules

- Never touch the engine. Public hooks first; `Patch.wrap` (permission
  `engine_internals`) only where no hook exists.
- Clean room: no ROM data, no Polished code or tables, nothing from Modern
  Johto. The category of a move is a fact about the later games; the table is
  typed by hand and lists only the moves whose category differs from what
  their type implies. A test fails on any entry that agrees with the type.
- License: GPLv3 with gen1recomp's Section 7 terms, as Gleaming Crystal.
- This repository follows the public rules of `gpicart/gleaming-crystal`
  from its first commit, because it goes public soon:
  - English everywhere: code, comments, docs, commits, pull requests.
  - The public name is gpicart. Commits carry the GitHub no-reply address as
    author and committer; no private name or address anywhere in the tree.
  - No ROM and nothing extracted from one: no ROM, save, state, cartridge,
    cache or game data. The player supplies their own Crystal ROM.
  - No file over 1 MiB, and no screenshots or mock-ups in the repository
    (mocks are shown to gpicart outside it).
  - `main` takes squash merges only, one commit per pull request.
  - A feature starts with a plan in `docs/dev/`; what the player sees goes
    in `CHANGELOG.md` and the mod's README in the same pull request.
  - README: gen1recomp's required credit sentence verbatim, what the license
    does not cover (Pokemon Crystal is its owner's), and the "Use of AI"
    section.
  - Releases are created as drafts; gpicart publishes them.

## The mod

- Repository: `gpicart/gleaming-crystal-mods`, one repository for the whole
  family, one folder per mod (`mods/gleaming_split/`). Each mod is its own
  entry in the mod index and its own zip in the Release
  (`gleaming_split-<version>.zip`), so a player installs only the ones they
  want. The launcher takes the version from the Release tag, so every mod in
  the repository carries the same version number and every Release ships
  every mod's zip (same layout as `ElvieBlooms/recomp_achievements`, which
  lists two mods from one repository).
- `manifest.json`: id `gleaming_split`, name "Gleaming Split", `api` 2,
  `games: ["crystal"]`, `game_version: ">=0.4.7"` (no upper bound),
  `profile: "content"`, category `MECHANIC`, `permissions:
  ["engine_internals"]`, `conflicts: ["modern_johto"]`, no dependencies.
- Option `SPLIT` on/off (default on), read per battle, so turning it off gives
  Crystal's own numbers back without a restart.
- Public API for later mods of the family (AI, move info):
  `require("gleaming_split").categoryOf(moveId)` returns `"physical"`,
  `"special"` or `"status"`, and `.enabled()`.
- Layout: `mods/gleaming_split/` holds `manifest.json`, `main.lua`,
  `src/Categories.lua` (the table), `src/Damage.lua`, `src/Counter.lua`,
  `src/Ai.lua`, `src/Ui.lua`, `README.md`, `mod.card` and `tests/`. Shared at
  the repository root: `tools/`, `docs/`, `README.md`, `CHANGELOG.md`,
  `LICENSE.md`, CI.

Gold and Silver are left out on purpose for now: the family targets Crystal
and every extra game doubles the driver runs. Opening it later is a manifest
change plus tests.

## PRs

1. **Skeleton and the table.** Repository files (shared root + the mod's
   folder), manifest, license, README stub, `tools/upstream.sh` (pinned engine checkout, as in Gleaming), test
   runner on LuaJIT, CI. `CONTRIBUTING.md` and the two checks carried over
   from Gleaming Crystal and run on every pull request:
   `tools/public_check.sh` (English scan, nickname, ROM or extracted data by
   path, files over 1 MiB) and `tools/identity_check.sh` (commit author and
   committer, pull request text). `Categories.lua` with all 251 moves resolved
   (differences listed, the rest by type, status moves marked). Tests: every
   id exists in Crystal's move data, no redundant entry, every move resolves.
   No gameplay change yet.
2. **Damage.** `battle.damage` hook: category, Reflect/Light Screen, Thick
   Club and Light Ball recomputed from the move's category. Tests drive the
   real hook chain with lopsided attackers (Attack 200 / Sp. Atk 20) and check
   which stat, which stage, which screen and which item answered. Option
   on/off.
3. **Counter and Mirror Coat.** The recorded hit kind and the "was the last
   move physical" test follow the move's category. Starts with a short spike:
   `Battle.dealDamage` is wrappable (Gleaming does it); the check in
   `MoveRules.lua` calls `Damage.isPhysical` with the type only, so it needs a
   scoped wrap. If no clean seam exists, the PR says so and stops there.
   Tests: Counter answers Crunch-like physical Dark moves, Mirror Coat answers
   special Ghost moves, both fail on the other side.
4. **AI awareness.** The context the trainer AI reads (how many special or
   physical attacks the player showed, whether the last one was special) is
   rebuilt from the move's category. Only the facts change, no new tactics:
   Crystal's AI stays Crystal's. Tests on the AI context, plus Counter/Mirror
   Coat scoring.
5. **The player sees it.** A mock goes to gpicart first. Then: category mark
   in the battle move box (drawn over `MoveInfoBox` through `battle.overlay`)
   and on the summary's move page. Checked in 2D and with Gmarc's Voxel Gen 2
   mod on.
6. **Release.** README (what changes, install, compatibility, credits,
   license, use of AI), CHANGELOG 1.0.0, `tools/release.sh` (packs the
   committed bytes, so a Windows checkout gives the same zip hash), drivers on the
   PC with a real Crystal ROM (battle with a moved move, Counter, a screen,
   the icon; alone, with Voxel, and with Modern Johto to see the conflict
   message; and the launcher's update button on a repository with more than
   one mod, read in code only so far), draft Release, mod index listing
   files.

PRs 2 to 4 are independent after PR 1 and can be coded in parallel.

## Compatibility

- Other mods that wrap `battle.damage`: this mod only swaps the `types` copy
  and three opts fields, then calls the next hook, with an explicit priority.
- Mods that add moves: unknown ids fall back to the type rule; a mod can
  register a category through the API.
- Gmarc's Voxel Gen 2: nothing in battle logic; only PR 5's drawing needs a
  look in 3D.
- Gleaming Crystal itself: not meant to load together (Gleaming has its own
  split); `games`/cart sealing already keeps them apart.

## Known balance note

Vanilla Crystal's learnsets were built for the type rule: Gengar has no
special Ghost attack, Sneasel gains real STAB, Gyarados loses its physical
Water. That is the split working, not a bug. Learnsets are a later mod.

## Tests

- Unit (LuaJIT, in CI): table, hook chain, Counter, AI context, option off
  gives byte-identical vanilla results.
- Drivers on the PC with the real ROM for PRs 5 and 6.

## Changes while coding

- PR 1: the manifest's category is `GAMEPLAY` (the value gen1recomp's docs
  show) instead of `MECHANIC`. Version `0.1.0` until the release PR sets
  `1.0.0`. `mod.card` is left for the release PR, which packs the zip.
- PR 1: the table lists 35 moves that change category, each with its
  Crystal type written by hand (so CI can prove no entry is redundant
  without a ROM), and 93 status moves. The test reads gen1recomp's own
  Crystal manifest (`moveOrder`, type ids) from `.upstream/`. With
  `CRYSTAL_DATA` pointing at the player's imported `moves.lua`, it also
  checks the hand-written types and that status moves have power 0; that
  part never runs in CI.
- PR 1: lint is plain `luacheck .` (no ceiling file: the tree starts at zero
  warnings).
- PR 2: the public API is `mod.find("gleaming_split").exports`
  (gen1recomp's way to reach another mod), not `require`:
  `categoryOf(moveId, moveType, types)`, `enabled()`, `register`. The
  move's type is passed in because the table only knows the moves that
  differ; PR 4 may add a lookup by id alone once it reads the move data.
- PR 2: Thick Club and Light Ball keep Crystal's rule (Attack / Special
  Attack), applied by the move's category, not the later games' (where
  Light Ball doubles both). The hook sits at priority 1000 (outermost).
- PR 2: tests drive gen1recomp's own `Hooks` and gen2 `Damage.calc` with a
  stand-in battle (`tests/FakeMod.lua`); the in-game check is PR 6's driver.
- PR 3: the seam exists. `Battle.dealDamage` is wrapped to record the
  hit's `kind` by category. Crystal's Counter rule (`MoveRules.lua`, which
  wraps `Battle.useMove` when the engine loads) asks `Damage.isPhysical`
  with the last move's type only; an outer `Battle.useMove` wrapper swaps
  `Damage.isPhysical` for one call (the first that asks about that type),
  only for Counter/Mirror Coat after a move whose category differs, and
  always puts it back (also on error). A small `src/Patch.lua` checks each
  target and refuses a second identical wrapper. The test runs on the
  engine's real gen2 `Battle` in the fixture shape of the engine's own
  `gen2_crystal_move_rules_test.lua`.
- PR 4: `Battle:smartAiState` is wrapped; `playerPhysicalMoves`,
  `playerSpecialMoves` and `playerLastMoveSpecial` are counted again by
  category. `playerSpecialType` (asks about the player's TYPES, for Curse
  and Special Defense boosts) is left as Crystal's. The test runs the
  engine's real `smartAiState` and its `AI_Smart` Counter / Mirror Coat
  handlers.
- PR 5: gpicart picked mock B (own 16x8 marks) over a text label. The marks
  are pixel rows in `src/Ui.lua`, drawn through `battle.overlay` at tile
  (1, 11), the cell MoveInfoBox leaves free left of the PP; not on a
  disabled move, a capture screen, or with SPLIT off. The summary / move
  screen mark is left out: Crystal's stats screen shows no move type box,
  and the party MOVE screen would need a patch of its own; a later PR if
  wanted. The in-game look (2D and with Voxel) is checked in PR 6's driver
  run on the PC.
- PR 6: `tools/release.sh` builds every mod's zip (folder at the root,
  tests out, LICENSE in) and, with `--github`, the index entry from
  `docs/dev/index-listing/<id>/`; it refuses mods with different versions.
  `public_check.sh` runs it again. `docs/dev/releasing.md` lists the steps.
  `mod.card` dropped: no such file in gen1recomp's mod format (the label
  belongs to carts). The index entry validates against the index's
  `schema/mod.schema.json` (2026-12-08).
- PR 6 drivers (2026-12-08, cloud, LOVE + xvfb, Crystal 1.1 ROM):
  `mods/gleaming_split/tests/drivers/split.lua` passes alone and with
  Gmarc's Voxel Mod 1.0.19 loaded: the mod loads, the battle's own
  `hitOnce` uses Attack for Crunch and Sp. Atk for Shadow Ball, Counter
  returns a Crunch, the AI counts Crunch as physical, and the move box shows
  the three marks. With Voxel the battle screen is drawn as in 2D, so the
  mark sits the same. Not run: Modern Johto beside it (the conflict is
  declared in the manifest; the launcher's message was not seen), and the
  update button on a repository with two mods (code read only).
