# Gleaming Runs

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's run rules for the original Pokemon Gold, Silver and Crystal: a Nuzlocke, a challenge, a randomizer and ANY STARTER, picked once at NEW GAME and kept with that save.

Part of the [Hard Mode Pack](../gleaming_pack_challenge/README.md).

## What changes, said plainly

- **NEW GAME asks first.** After NEW GAME, a "Run rules" screen comes before Prof. Oak: NUZLOCKE, CHALLENGE, RANDOMIZER and STARTER, all off (STARTER Classic). TYPE shows under Monotype, SEED with the randomizer on. START GAME (or START) begins the game; B goes back to the title menu. CONTINUE never shows it.
- **The screen looks like OPTIONS.** It is the game's own OPTION screen; with Gleaming Menus (OPTIONS GLEAMING) it is drawn as Gleaming's pages, with a line about each row.
- **Some rows hold others.** HARDCORE holds NUZLOCKE on; RANDOMIZER ALL picks the starters too, so STARTER stays Classic.
- **SEED**: left and right roll a new one; A edits it digit by digit (left and right pick the digit, up and down change it, A ends). The same seed gives the same mix on every machine.
- **The rules stay with the save.** Another save, or another new game, has its own. A save from before this mod has none: every rule off, and nothing is asked.
- **OPTIONS shows them, read-only**: this mod's page under START > MODS, and the Challenge page with Gleaming Menus, each row locked and "Set at New Game".
- **With another mod that does the same job**, its rows stay off: with Stone696's Nuzlocke installed, NUZLOCKE, CHALLENGE and RANDOMIZER; with inmento's Starter Picker, STARTER.

## The Nuzlocke

- **One catch per map.** The first wild Pokemon met on a map is the only one that may be caught there; a ball thrown at any other is refused ("SENTRET was this area's catch!"), not spent, and the turn is not taken. Static battles (the legendaries, the red Gyarados, Sudowoodo) count like any wild battle; gifts, eggs and trades do not.
- **Dupes clause.** A first encounter whose evolution line is already caught (the Pokedex's caught marks) does not count ("Its kind is already caught!"); the next one on that map does.
- **Shiny clause.** A shiny may always be caught, and does not count.
- **Nicknames.** Every caught, gift and hatched Pokemon, the starter too, goes straight to the naming screen, with no YES/NO question.
- **Fainted is gone.** At the end of a battle every fainted party Pokemon is released, "WINGS is gone...", and its held item goes back to the bag. The other mods read the memorial with `fallen()`.
- **The end.** Lose with nobody healthy in the party but someone in the boxes: the first healthy boxed Pokemon comes to the party ("... left the PC to help."). With nobody anywhere: "Your NUZLOCKE run has ended.", the party is kept and the game goes on as a normal game (OPTIONS reads ENDED).
- **Complete.** Entering the Hall of Fame completes the run ("Your NUZLOCKE run is complete!", OPTIONS reads COMPLETE); `completed()` then holds `nuzlocke`.
- **Not everywhere.** The Battle Tower, Gleaming Frontier's Trial Isle and link battles keep their own rules: no encounter counted, nobody released.

## The challenges

- **MONOTYPE** (with its TYPE). The starter is free. After it, a wild Pokemon can be caught only when its evolution line has the type at some stage (Azurill counts as Water, Eevee as Water, Fire, Electric, Psychic and Dark): a ball thrown at another is refused, not spent, and the turn is not lost. A gift, a trade or a hatched Pokemon of another line goes to the PC as soon as the map is free ("SENTRET went to the PC. MONOTYPE!"), never the last Pokemon of the party, and Bill's PC refuses to WITHDRAW it. Eggs are free until they hatch.
- **SOLO**. The party's lead at your first battle is the solo. In battle only the solo fights: the party list refuses the others, Baton Pass, Whirlwind and Roar find nobody to bring in, and the battle is lost when the solo faints, whoever else stands. Only the solo earns experience (an EXP.SHARE on another Pokemon pays nothing). Outside battle the party is free. A solo released, or left out of the party, makes the next battle's lead the new solo.
- **NO ITEMS**. In a trainer battle the bag's items are refused ("No items in trainer battles!"); held items work, and so does the bag against wild Pokemon. HARDCORE counts as No Items too.
- **HARDCORE**. The Nuzlocke and No Items together, both held on (the NUZLOCKE row shows ON and does not move), and every battle in the SET style: no switch is offered when a foe's Pokemon faints, whatever OPTIONS says. OPTIONS shows BATTLE STYLE locked at SET ("Hardcore holds it at SET."); your own BATTLE STYLE is not changed, and another save keeps it. With Gleaming Exp installed, LEVEL CAP is on too, locked ("Hardcore holds it on.") while the Nuzlocke runs; without it, HARDCORE is the rest. If the Nuzlocke ends, LEVEL CAP is yours again, No Items and SET stay, and the run can no longer be completed.
- **INVERSE**. Every battle but a link battle is fought on the inverse type chart: what was super effective is not very effective, and what was not very effective or had no effect is super effective (Normal hits Ghost, Ground hits Flying).
- **The Hall of Fame** marks the run complete ("Your INVERSE run is complete!"); `completed()` lists it. A HARDCORE run counts as a Nuzlocke too: both are marked, with one line, "Your HARDCORE run is complete!".

## RANDOMIZER

- **WILD** swaps the Pokemon of the wild tables: grass, water, the swarms, the three rods, Headbutt trees and Rock Smash, and Gleaming Wild's Gold and Silver tables when it is installed. The Bug-Catching Contest and the roaming beasts keep theirs.
- **ALL** swaps those, Elm's three balls (their picture, cry and gift, and Elm names the new Pokemon and its type) and every trainer's Pokemon: the same level, held item and stats' training, with the new Pokemon's own moves by level. The swap comes after any other mod has raised, evolved or trained a team, so it always lands on a Pokemon of the same strength. The Battle Tower and Gleaming Frontier's teams are left alone.
- **Each Pokemon is swapped for one of about the same strength**: the 251 species sorted by base stat total and cut into bands (each within 20 % of the band's first), shuffled inside each band. The legendaries and Unown are never swapped; gifts, eggs, trades and the Pokemon met in a script keep theirs.
- **The SEED decides it**: the same seed gives the same swaps on every machine, and on Gold, Silver and Crystal alike. The Pokedex's area pages and the mods that read the wild tables show the swapped ones.
- **Removing the mod** gives the save the game's own Pokemon back.

## ANY STARTER

- **STARTER ANY** adds a POKéMON row under it: left and right step through the list, A opens it as a page (each Pokemon with its types; up and down a row, left and right a page, A picks, B goes back).
- **The list**: every first stage of a line that evolves, without legendaries and without babies: a line that starts with a baby is offered from its second stage (Pikachu, not Pichu; Hitmonlee from Tyrogue's line). 88 Pokemon, read from your own game's data.
- **In Elm's lab** the three balls all hold the pick: its picture, its cry, Elm asks about it by name and type, and you get it at level 5 with the game's Berry, whichever ball you take.
- **The rival** takes the Johto starter that beats the pick's first type (Cyndaquil against Grass, Totodile against Fire, Chikorita against Water, Totodile for the rest), and the story counts the starter that rival's choice implies, so his later teams, and Gleaming Rivals' Kris, follow it.
- **RANDOMIZER ALL** picks the starters itself, so STARTER stays Classic under it; with inmento's Starter Picker installed, STARTER stays Classic too.
- **A save without it**, or removing the mod, gives Elm's table Cyndaquil, Totodile and Chikorita back.

## With the other Gleaming mods

- **Gleaming Records**: RECORDS 2 gets six marks, Nuzlocke, Monotype, Solo, No Items, Hardcore and Inverse, each met once that run of this save is complete (and counted in COMPLETION's Marks, as in Gleaming Crystal).
- **Gleaming Card**: with RANDOMIZER on, the licence has a **Seed** line under Play time, the five digits to share.
- **Gleaming Exp**: LEVEL CAP held on under HARDCORE (above).
- **Gleaming Menus**: the New Game screen and OPTIONS' Challenge page in Gleaming's look, and BATTLE STYLE's lock under HARDCORE.
- **Gleaming Debug** (a development tool): a Runs tab with this save's rules, the Run rules screen (START writes them into this save), the Nuzlocke's state (A ends a running one), the Nuzlocke again, and every run of this save complete or not.

## The rows

| Row | Values |
| --- | --- |
| NUZLOCKE | OFF (default), ON |
| CHALLENGE | OFF (default), MONOTYPE, SOLO, NO ITEMS, HARDCORE, INVERSE |
| TYPE | the 17 types (Monotype only) |
| RANDOMIZER | OFF (default), WILD, ALL |
| SEED | 00000 to 99999 (randomizer only) |
| STARTER | CLASSIC (default), ANY |
| POKéMON | one of the list (Any only) |

## For other mods

`mod.find("gleaming_runs").exports`: `rules()` (a copy of this save's rules, nil when it has none), `on(kind)` ("nuzlocke", "monotype", "solo", "noItems", "hardcore", "inverse", "randomizer", "anyStarter"), `seed()`, `completed()`, `fallen()` (the Nuzlocke's memorial: `{ name, species, level, time }`, oldest first), `randomized(species)` (what this save's randomizer puts in place of a species; the species itself when it is off), `mapping()` (the whole swap table, nil when off), `locks()`. Once a Nuzlocke has ended, `on("nuzlocke")` is false. A HARDCORE save answers true to `on("nuzlocke")` (until it ends), `on("noItems")` and `on("hardcore")`.

## Installing

From gen1recomp's mod manager, or download `gleaming_runs-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp, v0.4.7 or newer.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/runs-plan.md](../../docs/dev/runs-plan.md).
