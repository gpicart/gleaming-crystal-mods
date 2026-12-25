# Gleaming Dex

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's Pokedex for the original Pokemon Gold, Silver and Crystal. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with.

Part of the [Modern UI Pack](../gleaming_pack_look/README.md).

## What it changes

- **POKEDEX** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It changes at once.
- With GLEAMING the Pokedex's list is one screen of its own:
  - a dark bar on top with a red Pokédex chip, the order on a pill after it (Johto, National or A-Z; on a search's results a red `Search 3`), and how many species you have seen and own, counted over the whole Pokedex;
  - seven rows: Crystal's icon of the species (the picked one moves, as in the party), its number, its name and a ball once you caught it. The number is the Johto one in Johto order and the national one in National and A-Z order and on a search's results. A species you have not seen yet is its number and `-----`;
  - on the right, a card for the species under the cursor: its name and number, its picture, and once caught its types, its kind, its height and its weight. One you have only seen shows its kind and `?????` for the rest, as Crystal does; one not seen yet is a grey question mark.
- A on a species you have seen opens its entry, in the same look:
  - a dark bar with the pages as tabs (Info pink, Stats blue, Bio orange, Moves green, Area teal; the open one wider with its name), the species' number and Crystal's icon at the right. Left and right go from page to page, round the bar; Stats, Bio and Moves open once you caught the species (dimmed and skipped before). Up and down go to the species you have seen before and after it on the list, on the same page; B goes back to the list;
  - **Info**: its picture, its name and a ball once caught, its kind ("Leaf Pokémon"), its types and Crystal's footprint, its height and weight, and under them the whole entry text on one page (Crystal's two pages joined: it fits four lines for every species). A plays its cry. One you have only seen shows its kind and footprint, `?????` for the sizes and no text, as Crystal does;
  - **Stats**: its picture and its six base stats from Crystal's data, each with a bar (green from 80, yellow from 60, orange under) and their total. With [Gleaming EVs](../gleaming_evs/README.md) installed, the EVs it gives as a gold `+1` by the stat. With [Gleaming Abilities](../gleaming_abilities/README.md) installed and on, its abilities as pills under a rule (the hidden one tagged `Hidden`) and the picked one's line; A picks the next one. Without it that part stays empty: Crystal has no abilities;
  - **Bio**: catch rate, base experience, growth (`Medium Slow`), egg groups by the later games' names (`Monster, Grass`), the steps an egg takes to hatch (`---` for those that lay none) and the gender ratio as a bar (`87.5% ♂`, `Unknown`). Under a rule the whole evolution line with Crystal's icons, the species open highlighted, and what evolves each stage under the arrow (`Lv16`, `Thunderstone`, `Trade, Metal Coat`, `Happiness, night`, `Lv20, more Atk`; with [Gleaming Comforts](../gleaming_comforts/README.md)' TRADE EVOS on, a trade evolution reads as that rule: `Lv37`, or the item alone like a stone, `Metal Coat`); a line with branches (Eevee, Tyrogue, Gloom, Poliwhirl, Slowpoke) as rows, four at a time, A the next ones. A species you have not seen in the line is `?????`. At the foot, the items wild ones hold (Crystal's 23% and 2% slots; `Leftovers 25%` when both are the same);
  - **Moves**: its level-up moves, eleven a page: the level, the name, the type in its colour (and its colour as a stripe), the category (Phys, Spec, Stat) and the power. A shows the next eleven; SELECT switches to the TMs and HMs it learns, by number (and the tutor moves, as `Tutor`). The lists are read from the game when drawn, so with [Gleaming Moveset](../gleaming_moveset/README.md) they are its lists (with its pre-evolutions' moves, through its `lineMoves`), and with [Gleaming Split](../gleaming_split/README.md) on the category is its own; otherwise Crystal's (by the move's type);
  - **Area**: the map with the nests blinking, under the bar (with [Gleaming Pokegear](../gleaming_pokegear/README.md) installed and its MAP GLEAMING, its own drawing of the map; otherwise Crystal's), with the region on a pill at the foot, and "Area unknown" on a card when the region has none (the starters, the legendaries). Once you have entered the Hall of Fame, SELECT switches between Johto and Kanto;
  - the new entry after a catch shows Info with a red "New" in place of the number, and keeps Crystal's keys (A or B twice).
- SELECT on the list opens the **option screen** in the same look: the orders as buttons (Johto order, National order, A to Z, and Unown words once you have the Unown dex), the one in use tagged `In use`, and a line about the picked one. START opens the **search**: Type 1 and Type 2 as type pills between arrows (`Any` for none), Search and Cancel; when none of the Pokemon you have seen match, a red line says so. The **Unown dex** shows the picked letter's picture and word and the 26 letters, the ones you caught marked. All three keep Crystal's keys.
- Names are in mixed case, in the game's own font ("Chikorita", "Mr.Mime", "Ho-Oh").
- With CRYSTAL all of Crystal's own Pokedex screens are back.

## Two helpers

- **From the summary to the Pokedex.** START on a Pokemon's summary (from the party or from a PC box, on any page) opens its species' entry on the **Moves** tab, to see what it learns; left and right turn the entry's tabs, and B comes back to the same summary. A species you have not caught opens on Info. With POKEDEX CRYSTAL it opens Crystal's entry, and B there comes back too. Not in battle, not for an Egg, not while the summary's move cursor is on, and only once Prof. Oak has given you the Pokedex. With [Gleaming Party](../gleaming_party/README.md)'s summary, the foot of Info and Stats says `START Dex` (Moves keeps its `A Choose`).
- **A new entry after evolving.** When a Pokemon evolves into a species you had not caught, its entry opens after the evolution (once its new moves are learned), with its cry and the red `New`, as after a catch; A or B closes it. Every kind of evolution: by level in or after a battle, by a stone, by trade, by happiness. Evolving into a species you already caught opens nothing.
- Both work with POKEDEX GLEAMING and CRYSTAL.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has a Dex card: the POKEDEX option, then rows to set up the Pokedex and open it. **Fill the dex** marks every species seen and caught, **Only seen** every one seen and none caught (Stats, Bio and Moves dimmed), **Some caught** every one seen and one in three caught, **Empty dex** clears it. **Unown dex** unlocks the Unown dex with all 26 letters. **Pokedex** opens it as START does; **New entry** opens the new entry after a catch for your lead Pokemon (Chikorita with an empty party); **Evolve lead** has your lead Pokemon evolve now (its first evolution), its new species taken off the Pokedex first so the new entry opens after it.

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: the list, the entry with its tabs, the area, the option screen, the search and the Unown dex. The entries' texts, the areas and the moves are the game's own, read from the ROM. POKEDEX's second choice reads ORIGINAL there. Where this page says Crystal, read the game you play. Gleaming Debug is for Crystal only; Gleaming Unlocks, Gleaming Split, Gleaming EVs and Gleaming Abilities run on Gold and Silver too and show in the entry as on Crystal.

## Installing

From gen1recomp's mod manager, or download `gleaming_dex-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- It draws all of the engine's Pokedex screens in place of Crystal's (`PokedexMenu:drawPanel`: the list, the entry, the area, the option screen, the search and the Unown dex; permission `engine_internals`), and takes the entry's and the area's keys (`PokedexMenu:update` there: tabs, species before and after, cry, abilities, evolutions, moves' pages and lists, region, back; Crystal's PAGE / AREA / CRY / PRNT bar is not used while POKEDEX is GLEAMING). Stats, Bio and Moves are views of its own on the engine's menu (`gleaming_stats`, `gleaming_bio`, `gleaming_moves`); with POKEDEX CRYSTAL, or if drawing fails, they turn back into Crystal's entry.
- It reads Gleaming EVs' `yield`, Gleaming Abilities' `list`, `name`, `text` and `on`, and Gleaming Split's `categoryOf` and `enabled` exports when those mods are installed; it needs none of them. The cursor, the orders, the search and the keys of the list, the option screen, the search and the Unown dex stay the engine's. If anything goes wrong while drawing, Crystal's screen is drawn instead for the rest of the session and the reason is logged.
- With another Pokedex mod installed (`gen3_dex`, `useful_dex`) this one stands down: the Pokedex stays that mod's or Crystal's.
- The helpers wrap `SummaryMenu:update` (START), `PokedexMenu:update` (B on an entry opened from the summary) and `EvolutionAnim:commit` and `:setPhase` (the species added, then the entry before the evolution's end). `exports.summaryDex(menu)` says whether START on that summary opens the Pokedex now; Gleaming Party reads it for its hint.
- With [Gleaming Unlocks](../gleaming_unlocks/README.md) installed, Bio's evolution conditions read ??? until you have its EVO CHIP, and the Moves tab's level-up list stops at your party's highest level until its MOVE CHIP.

## Testing

- `scripts/test.sh mods/gleaming_dex/tests/list_test.lua`: the list's view and draw list, and the patch, with no ROM.
- `scripts/test.sh mods/gleaming_dex/tests/entry_test.lua`: the entry's view, its Info and Area draw lists, its keys and the patch.
- `scripts/test.sh mods/gleaming_dex/tests/stats_test.lua`: the facts of Stats and Bio (growth, egg groups, hatch, gender, evolution conditions, lines straight and branched, wild items), their views, draw lists and keys, and the patch.
- `scripts/test.sh mods/gleaming_dex/tests/moves_test.lua`: the Moves lists (levels, TM and HM numbers, categories, pages), its view, draw list and keys, and the option, search and Unown screens.
- `CRYSTAL_ROM=<your Crystal ROM> DRIVER_MODS="gleaming_ui gleaming_dex" tools/driver.sh mods/gleaming_dex/tests/drivers/list.lua`: the real game, the Pokedex opened from START with a part-filled Pokedex: the rows, the counts, a caught, a seen and an unseen species' card, the three orders, a search, the entry on A, and POKEDEX CRYSTAL.
- `.../drivers/entry.lua` (same command): Info (Chikorita, Gengar's four lines, a seen Bayleef), Area (no nest, Pidgey's nests, Kanto after the Hall of Fame), the tabs round the bar, B, the new entry after a catch, and Crystal's entry with POKEDEX CRYSTAL.
- `.../drivers/stats.lua` (best with `DRIVER_MODS="gleaming_ui gleaming_dex gleaming_evs gleaming_abilities"`; it also runs without the last two): Bulbasaur's Stats (stats, total, EVs, abilities, A) and Bio (facts, the line of three), up and down, Eevee's branched line paged by A, Pikachu, Tyrogue, Snorlax, Scyther, Chansey, Ditto and Golbat, a seen Hitmonlee with Stats and Bio skipped, and POKEDEX CRYSTAL on Stats.
- `CRYSTAL_ROM=<your Crystal ROM> DRIVER_MODS="gleaming_debug gleaming_ui gleaming_dex" tools/driver.sh mods/gleaming_dex/tests/drivers/debug.lua`: the debug menu's Dex tab with the pad: every row, the Pokedex and the new entry it opens.
- `scripts/test.sh mods/gleaming_dex/tests/helpers_test.lua`: the helpers' rules (when START opens, which tab, which species is new, the row in another order) and their wraps on stand-in engine classes.
- `CRYSTAL_ROM=<your Crystal ROM> DRIVER_MODS="gleaming_ui gleaming_party gleaming_dex" tools/driver.sh mods/gleaming_dex/tests/drivers/helpers.lua`: START on a party summary (the hint on Info and Stats, Moves opened, B back), a species not caught, an Egg, before the Pokedex, in a battle, POKEDEX CRYSTAL; Chikorita evolving into a Bayleef not caught (its new entry) and Pidgey into a caught Pidgeotto (none).
- `.../drivers/moves.lua` (also with `gleaming_split gleaming_moveset`): Bulbasaur's and Gengar's Moves (level-up list from the game, pages, TMs with an HM on the last page), the option screen and a mode change, the Unown dex, the search with and without a match, and Crystal's option screen with POKEDEX CRYSTAL.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/dex-dexnav-box-plan.md](../../docs/dev/dex-dexnav-box-plan.md), [docs/dev/helpers-plan.md](../../docs/dev/helpers-plan.md).
