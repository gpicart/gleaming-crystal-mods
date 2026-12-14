# Gleaming Runs

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's run rules for the original Pokemon Gold, Silver and Crystal: a Nuzlocke, a challenge, a randomizer and ANY STARTER, picked once at NEW GAME and kept with that save.

In progress. The plan is [docs/dev/runs-plan.md](../../docs/dev/runs-plan.md). This first part brings the screen and keeps the rules; the rules themselves come in the next pull requests.

## What changes, said plainly

- **NEW GAME asks first.** After NEW GAME, a "Run rules" screen comes before Prof. Oak: NUZLOCKE, CHALLENGE, RANDOMIZER and STARTER, all off (STARTER Classic). TYPE shows under Monotype, SEED with the randomizer on. START GAME (or START) begins the game; B goes back to the title menu. CONTINUE never shows it.
- **The screen looks like OPTIONS.** It is the game's own OPTION screen; with Gleaming Menus (OPTIONS GLEAMING) it is drawn as Gleaming's pages, with a line about each row.
- **Some rows hold others.** HARDCORE holds NUZLOCKE on; RANDOMIZER ALL picks the starters too, so STARTER stays Classic.
- **SEED**: left and right roll a new one; A edits it digit by digit (left and right pick the digit, up and down change it, A ends). The same seed gives the same mix on every machine.
- **The rules stay with the save.** Another save, or another new game, has its own. A save from before this mod has none: every rule off, and nothing is asked.
- **OPTIONS shows them, read-only**: this mod's page under START > MODS, and the Rules page with Gleaming Menus, each row locked and "Set at New Game".
- **With another mod that does the same job**, its rows stay off: with Stone696's Nuzlocke installed, NUZLOCKE, CHALLENGE and RANDOMIZER; with inmento's Starter Picker, STARTER.

## The rows

| Row | Values |
| --- | --- |
| NUZLOCKE | OFF (default), ON |
| CHALLENGE | OFF (default), MONOTYPE, SOLO, NO ITEMS, HARDCORE, INVERSE |
| TYPE | the 17 types (Monotype only) |
| RANDOMIZER | OFF (default), WILD, ALL |
| SEED | 00000 to 99999 (randomizer only) |
| STARTER | CLASSIC (default), ANY |

## For other mods

`mod.find("gleaming_runs").exports`: `rules()` (a copy of this save's rules, nil when it has none), `on(kind)` ("nuzlocke", "monotype", "solo", "noItems", "hardcore", "inverse", "randomizer", "anyStarter"), `seed()`, `completed()`, `fallen()`.
