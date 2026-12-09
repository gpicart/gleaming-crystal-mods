# Gleaming Dex

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's Pokedex for the original Pokemon Crystal. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with.

The plan is [docs/dev/dex-dexnav-box-plan.md](../../docs/dev/dex-dexnav-box-plan.md) (gleaming_dex, 5 pull requests). In progress: the list is in; the entry, its new pages, the search and option screens and the Unown dex come next.

## What it changes

- **POKEDEX** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It changes at once.
- With GLEAMING the Pokedex's list is one screen of its own:
  - a dark bar on top with a red Pokédex chip, the order on a pill after it (Johto, National or A-Z; on a search's results a red `Search 3`), and how many species you have seen and own, counted over the whole Pokedex;
  - seven rows: Crystal's icon of the species (the picked one moves, as in the party), its number, its name and a ball once you caught it. The number is the Johto one in Johto order and the national one in National and A-Z order and on a search's results. A species you have not seen yet is its number and `-----`;
  - on the right, a card for the species under the cursor: its name and number, its picture, and once caught its types, its kind, its height and its weight. One you have only seen shows its kind and `?????` for the rest, as Crystal does; one not seen yet is a grey question mark.
- Crystal's three orders (SELECT, the option screen), its search (START) and A for the entry work as before; those screens, the entry and the area keep Crystal's look for now.
- Names are in mixed case, in the game's own font ("Chikorita", "Mr.Mime", "Ho-Oh").
- With CRYSTAL Crystal's own list is back.

## Installing

From gen1recomp's mod manager, or download `gleaming_dex-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- It draws the engine's Pokedex list in place of Crystal's (`PokedexMenu:drawPanel` while the list is on screen; permission `engine_internals`). The cursor, the orders, the search and everything A, B, SELECT and START do stay the engine's. If anything goes wrong while drawing, Crystal's screen is drawn instead for the rest of the session and the reason is logged.
- With another Pokedex mod installed (`gen3_dex`, `useful_dex`) this one stands down: the Pokedex stays that mod's or Crystal's.

## Testing

- `scripts/test.sh mods/gleaming_dex/tests/list_test.lua`: the list's view and draw list, and the patch, with no ROM.
- `CRYSTAL_ROM=<your Crystal ROM> DRIVER_MODS="gleaming_ui gleaming_dex" tools/driver.sh mods/gleaming_dex/tests/drivers/list.lua`: the real game, the Pokedex opened from START with a part-filled Pokedex: the rows, the counts, a caught, a seen and an unseen species' card, the three orders, a search, the entry on A, and POKEDEX CRYSTAL.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
