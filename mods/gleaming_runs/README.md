# Gleaming Runs

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's run rules for the original Pokemon Gold, Silver and Crystal: a Nuzlocke, a challenge, a randomizer and ANY STARTER, picked once at NEW GAME and kept with that save.

In progress. The plan is [docs/dev/runs-plan.md](../../docs/dev/runs-plan.md). The screen and the challenges Monotype, Solo, No Items and Inverse work; the Nuzlocke, Hardcore, the randomizer and ANY STARTER come in the next pull requests.

## What changes, said plainly

- **NEW GAME asks first.** After NEW GAME, a "Run rules" screen comes before Prof. Oak: NUZLOCKE, CHALLENGE, RANDOMIZER and STARTER, all off (STARTER Classic). TYPE shows under Monotype, SEED with the randomizer on. START GAME (or START) begins the game; B goes back to the title menu. CONTINUE never shows it.
- **The screen looks like OPTIONS.** It is the game's own OPTION screen; with Gleaming Menus (OPTIONS GLEAMING) it is drawn as Gleaming's pages, with a line about each row.
- **Some rows hold others.** HARDCORE holds NUZLOCKE on; RANDOMIZER ALL picks the starters too, so STARTER stays Classic.
- **SEED**: left and right roll a new one; A edits it digit by digit (left and right pick the digit, up and down change it, A ends). The same seed gives the same mix on every machine.
- **The rules stay with the save.** Another save, or another new game, has its own. A save from before this mod has none: every rule off, and nothing is asked.
- **OPTIONS shows them, read-only**: this mod's page under START > MODS, and the Rules page with Gleaming Menus, each row locked and "Set at New Game".
- **With another mod that does the same job**, its rows stay off: with Stone696's Nuzlocke installed, NUZLOCKE, CHALLENGE and RANDOMIZER; with inmento's Starter Picker, STARTER.

## The challenges

- **MONOTYPE** (with its TYPE). The starter is free. After it, a wild Pokemon can be caught only when its evolution line has the type at some stage (Azurill counts as Water, Eevee as Water, Fire, Electric, Psychic and Dark): a ball thrown at another is refused, not spent, and the turn is not lost. A gift, a trade or a hatched Pokemon of another line goes to the PC as soon as the map is free ("SENTRET went to the PC. MONOTYPE!"), never the last Pokemon of the party, and Bill's PC refuses to WITHDRAW it. Eggs are free until they hatch.
- **SOLO**. The party's lead at your first battle is the solo. In battle only the solo fights: the party list refuses the others, Baton Pass, Whirlwind and Roar find nobody to bring in, and the battle is lost when the solo faints, whoever else stands. Only the solo earns experience (an EXP.SHARE on another Pokemon pays nothing). Outside battle the party is free. A solo released, or left out of the party, makes the next battle's lead the new solo.
- **NO ITEMS**. In a trainer battle the bag's items are refused ("No items in trainer battles!"); held items work, and so does the bag against wild Pokemon. HARDCORE counts as No Items too.
- **INVERSE**. Every battle but a link battle is fought on the inverse type chart: what was super effective is not very effective, and what was not very effective or had no effect is super effective (Normal hits Ghost, Ground hits Flying).
- **The Hall of Fame** marks the run complete ("Your INVERSE run is complete!"); `completed()` lists it.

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

`mod.find("gleaming_runs").exports`: `rules()` (a copy of this save's rules, nil when it has none), `on(kind)` ("nuzlocke", "monotype", "solo", "noItems", "hardcore", "inverse", "randomizer", "anyStarter"), `seed()`, `completed()`, `fallen()`, `locks()`.
