# gleaming_runs: plan

Gleaming Crystal's run rules for the ORIGINAL Pokemon Gold, Silver and
Crystal on gen1recomp, as one mod: a Nuzlocke, five challenges (Monotype,
Solo, No Items, Hardcore, Inverse), a randomizer and ANY STARTER. The
player picks them once, at NEW GAME, and they stay with that save.

Status: done (2026-12-14), version 1.0.0. PR 1 (skeleton and the New Game screen) #294, PR 4 (randomizer) #296, PR 3 (the challenges) #297, PR 2 (Nuzlocke) #299, PR 5 (Any Starter) #300 and PR 6 (Hardcore and closing) merged.

Decided while coding PR 6 (owner's pick, 2026-12-14): a HARDCORE run that reaches the Hall of Fame counts as both runs, `hardcore` and `nuzlocke`, with one line, "Your HARDCORE run is complete!". Unlike Gleaming Crystal, a HARDCORE run whose Nuzlocke has ended is not marked complete. LEVEL CAP is held on until the Nuzlocke ends (as in Gleaming); BATTLE STYLE stays at SET and No Items stays on after that. The BATTLE STYLE is held through the `battle.style` hook, not by writing OPTIONS (the engine's options are the machine's, not the save's). The card's seed is a line on the licence ("Seed 04242"), as in Gleaming; the card has no back.

## What changes for the player, said plainly

- **NEW GAME asks first.** After NEW GAME is picked, a "Run rules" screen
  lists five rows: Nuzlocke, Challenge, Type (only for Monotype),
  Randomizer, Seed (only when Randomizer is not Off) and Starter. Every row
  is Off (or Classic) by default; START GAME or START starts the game, B
  goes back to the title menu (owner's OK on the mock-up, 2026-12-14). A Continue
  never shows it.
- **The rules stay with the save.** Another save, or a new game, has its
  own. OPTIONS shows them on the Rules page, locked, with "Set at New
  Game".
- **Nuzlocke**: one catch per map (the first wild Pokemon met there), the
  dupes and shiny clauses, a nickname for every Pokemon, a fainted Pokemon
  is released at the end of the battle. The run ends when no healthy
  Pokemon is left in the party or the boxes, and is complete at the Hall of
  Fame.
- **Challenge**: Monotype (one type, chosen on the Type row), Solo (only
  the first battle's lead fights), No Items (no bag items in trainer
  battles), Hardcore (Nuzlocke + No Items, plus LEVEL CAP and BATTLE STYLE
  SET, all locked), Inverse (every battle on the inverse type chart).
- **Randomizer**: Wild (the wild Pokemon) or All (also the starters and
  every trainer's Pokemon), each species swapped for one of similar
  strength, the same swap for one seed on every machine.
- **Starter**: Classic, or Any: the three balls in Elm's lab hold the
  Pokemon picked from a list (first stages of lines that evolve, no
  legendaries, no babies). The rival takes the starter that beats it.

## Decisions taken in the brainstorm

- **One mod**, `mods/gleaming_runs/`, id `gleaming_runs`, for Gold,
  Silver and Crystal (owner's pick, 2026-12-14: one mod, with the
  starter). Hardcore needs the Nuzlocke, and all four share the New Game
  screen and the per-save storage, so they are not split.
- **Per save, not per game.** The engine's mod options are global (the
  options file, `Loader.modOptions`), so a Nuzlocke row there would be on
  for every save. The rules live in `mod.save` and are chosen on the mod's
  own screen at New Game; the OPTIONS rows are only a read-only view.
- **Gleaming's rules, as they are** (`cart/runtime/Nuzlocke.lua`,
  `challenge/Runs.lua`, `Randomizer.lua`, `Starter.lua`), with the
  differences below for the original games.
- **Other mods of the index**: with Stone696's `nuzlocke` installed, the
  Nuzlocke, Challenge and Randomizer rows lock at Off ("Off: other mod");
  with inmento's `starter_picker`, the Starter row locks at Classic. The
  same lock as `gleaming_comforts`' RUN row. Nothing is declared as a
  conflict, so both can be installed.
- **Hardcore and LEVEL CAP**: LEVEL CAP lives in `gleaming_exp`. With it
  installed, Hardcore turns it on and locks it; without it, Hardcore is
  Nuzlocke + No Items + SET only, and the row's description says so. No
  hard dependency.
- **The Challenge pack** (`gleaming_pack_challenge`) lists it: every rule
  is Off by default, so installing it changes nothing until a new game
  asks for one.
- **ANY STARTER and RANDOMIZER All** do not mix: All picks the starters
  too, so Starter is forced to Classic, as in Gleaming.

## Differences from Gleaming

- **Types**: the original games' 17 (no Fairy) for Monotype; the inverse
  chart is built from the engine's own chart (`src/battle/TypeChart.lua`
  rows, every x2 to x0.5 and every x0.5 or x0 to x2), not Polished's file.
- **Species**: the 251 of the ROM; no regional forms to drop.
- **Facilities**: the Nuzlocke spares the Battle Tower and, with
  `gleaming_frontier`, the Trial Isle maps (its exports name them).
- **Lines**: Gleaming's come from Polished's text; these are written new,
  in Crystal's text box (or Gleaming's, with `gleaming_ui`).
- **The New Game screen**: Gleaming shows its rows on Polished's play
  style screen. Crystal has none, so the mod draws one: Crystal's look by
  default, and the Gleaming look of the OPTIONS pages when `gleaming_menus`
  is installed. A mock-up is shown before coding.

## How it is stored

`mod.save` (the save's own bucket of the mod):

| Key | What |
| --- | --- |
| `rules` | `{ nuzlocke = bool, challenge = "off"/..., type = "FIRE", randomizer = "off"/"wild"/"all", seed = 0-99999, starter = "classic"/"any", species = "PIKACHU" }`, written once at New Game. |
| `nuzlocke` | `{ met = { [map] = species }, fallen = { { name, species, level, time } }, ended = time, completed = time }`. |
| `solo` | the solo's identity (its OT ID and DVs, as the engine compares Pokemon). |
| `monotype` | `{ starter = identity }`: the first Pokemon of the party, free of the type. |
| `completed` | `{ [kind] = true }`, written at the Hall of Fame. |

A save made before the mod was installed has no `rules`: every rule is off
for it, and the screen is never shown for it. Removing the mod: the save
plays as a normal game; the wild tables are the ROM's again.

## Engine seams

Public hooks first; where there is none, a `Patch.wrap` (permission
`engine_internals`), each in one file with its reason. To confirm in each
pull request against gen1recomp v0.4.7.

| Seam | For |
| --- | --- |
| `MainMenu` / `Game2:newGame` (`onNewGame`) | Opens the Run rules screen before the intro; its choices go into the new save through `save.new_game`. |
| `battle.started`, `battle.ended`, `pokemon.caught`, `map.entered` | Nuzlocke encounters, releases, end and completion. |
| `item.use` | The refused balls (Nuzlocke, Monotype) and bag items (No Items). |
| `Battle.firstHealthy`, `BattleState.openParty`, `Battle:giveExperiencePass`, the Baton Pass and force-switch effect records | Solo. |
| `input.step` (the map free), `Boxes.deposit`, `Boxes.canWithdraw` | Monotype's boxing of other types, after a gift, a trade or a hatch. |
| the battle's `data.type_chart` (a view set at `battle.started`) | Inverse: every reader of the chart (damage, the AI, Foresight, the effectiveness marks) gets the inverse rows. |
| `data.gen2Encounters`, `trainer.party`, Elm's lab scripts | Randomizer and Starter (Gleaming rewrites the same tables). |
| `battle.style` | BATTLE STYLE SET in every battle (Hardcore). |
| `ui.options.rows` | BATTLE STYLE shown locked at SET (Hardcore). |

## For the other mods

`mod.find("gleaming_runs").exports`:

| Call | What it does |
| --- | --- |
| `rules()` | The current save's rules (a copy), nil when it has none. |
| `on(kind)` | Whether a rule is on: "nuzlocke", "monotype", "solo", "noItems", "hardcore", "inverse", "randomizer", "anyStarter". |
| `seed()` | The randomizer's seed, or nil. |
| `completed()` | The runs completed. |
| `fallen()` | The Nuzlocke's memorial list. |

Each used only when that mod is installed:

- `gleaming_exp`: LEVEL CAP on and locked under Hardcore (its export
  `holdCap(fn)`, new in PR 6).
- `gleaming_menus`: the Rules page's read-only rows; the New Game screen's
  Gleaming look.
- `gleaming_records`: a mark per completed run (RECORDS 2).
- `gleaming_card`: the seed on the licence, a Seed line.
- `gleaming_dex` / `gleaming_dexnav`: the area pages follow the randomized
  tables (they read the same tables, to check).
- `gleaming_debug`: a Runs tab (see and set the rules, end a Nuzlocke,
  fake a completion).

## Pull requests

1. **Skeleton and the New Game screen.** Manifest (G/S/C), README,
   `src/Rules.lua` (rows, defaults, forced values, locks against the two
   index mods), the screen, `mod.save` storage, the read-only rows in
   OPTIONS, exports. Mock-up first. Driver: New Game with Nuzlocke on,
   save, load, rules still on; Continue on an old save shows nothing.
   The Challenge pack and both cartridges list the mod from here on (the
   repository's tests want every released mod in a pack; every rule is
   off by default).
2. **Nuzlocke.** Driver: a refused second catch on Route 29, a faint
   released, the run's end with an empty box.
3. **Challenges.** Monotype + Type, Solo, No Items, Inverse. Driver per
   rule (a refused ball, a refused switch, a refused Potion, a x2 that
   hits x0.5).
4. **Randomizer.** Wild and All, the seed, BST bands. Unit test: one seed
   gives one mapping; driver: Route 29's grass and Falkner's team change.
5. **Any Starter.** The list, Elm's three balls, the rival's counter;
   forced Classic under All. Driver on Crystal and Gold (their lab
   scripts differ).
6. **Hardcore and closing.** Hardcore (needs 2 and 3), LEVEL CAP with
   `gleaming_exp`, the records mark, the card's seed, debug tab, README/CHANGELOG/index listing, test zip.

Pull request 1 comes first. Pull requests 2, 3, 4 and 5 are independent
after it and can be coded in parallel; 6 last.

## Rules

The repository's own (CONTRIBUTING.md): English, public hooks first and
`Patch.wrap` only where no hook exists, no ROM data, no screenshots in the
tree, one squashed commit per pull request, CHANGELOG and README in every
pull request the player can notice.
