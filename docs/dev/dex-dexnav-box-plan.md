# Pokedex, DexNav and the PC boxes as mods: plan

Three more pieces of Gleaming Crystal for the ORIGINAL Pokemon Crystal on
gen1recomp: its Pokedex, its DexNav and its Bill's PC box screen. The
GleamingUI plan ([ui-plan.md](ui-plan.md)) left them out because in
Gleaming they sit on Polished Crystal's data. This plan says what of each
one can be carried over with Crystal's own data, and how.

Status: plan, nothing coded.

## What exists today

**In gen1recomp (v0.4.7), for Crystal**

- The whole Pokedex of Crystal: the list in its three orders (NEW, OLD,
  A-Z), the entry, the area with the nests, the search, the option screen
  and the Unown dex, all in one menu whose drawing is split in methods
  (list, entry, area, search, option, Unown). The model (cursor, scroll,
  order, search results, cries) is the engine's.
- Bill's PC as Crystal has it: fourteen boxes of twenty, a list of names
  with the picked Pokemon's picture at the left, and WITHDRAW, DEPOSIT and
  MOVE as separate lists. The rules (no deposit of the last healthy
  Pokemon, none with MAIL, a full box, a full party) are a module apart
  from the screen.
- No DexNav. The engine answers the wild table of a map for grass (by
  time of day) and water with no roll, swarms included, through a query
  that other mods' changes to the table pass through (`encounter.table`),
  so Gleaming Scaling's WILD SCALING is seen. The rods (fish groups, by
  time too), the Headbutt trees and the Rock Smash rocks are tables of
  the game's data the query does not cover: the mod reads them itself.
- Crystal's data has what the extra Pokedex pages need: base stats, catch
  rate, base experience, growth rate, egg groups, hatch steps, gender
  ratio, evolutions, level-up moves, TMs.

**In Gleaming Crystal**

- The Pokedex is its own model over Polished's data, with four pure
  views (list, entry, area, search) that answer a list of draws. The
  entry has five tabs: Info, Stats, Bio, Moves, Area.
- The box screen is a controller of its own over a model of twenty boxes,
  with a pure view: a five by four grid, the party as a strip of six, the
  picked Pokemon's card, three modes on SELECT (menu, swap, item), a
  colour per box.
- The DexNav is an extra of Gleaming, not a screen of Crystal: what
  lives on the map by way of meeting it, a card per species, a call that
  starts a battle with the picked species, and a chain with rewards.

**Not in Crystal, so not carried over**

- Abilities and natures, regional forms (Unown is the only species with
  forms), the footprint-and-ball details that depend on Polished's dex.
- A mini per species. Crystal has one small icon per body shape, shared
  by many species. A list row uses that icon, as Gleaming Party does; the
  real picture is on the card and the entry.
- The EVs a species gives: shown only with Gleaming EVs installed.
- A fourth time of day: Crystal has morning, day and night.

**In the mod index**

- `gen3_box` (a five by four grid with wallpapers; widely used) and
  `gen3_dex` (the Pokedex as a grid of pictures, Johto included), and
  `useful_dex` (stats, evolutions and moves on the entry). They cover part
  of the same ground with another look. Ours are made anyway, for a game
  that looks like one piece with the other GleamingUI mods, and each one
  stands down when the other mod for the same screen is installed, as
  Gleaming Menus does with `pokegear_menu`.
- No DexNav. The engine ships an example mod of that name which is only a
  list of species.

## Three mods

| Mod | What it changes | Depends on |
| --- | --- | --- |
| `gleaming_dex` | The Pokedex in Gleaming's look, with Stats, Bio and Moves pages | `gleaming_ui` |
| `gleaming_dexnav` | A new START entry: what lives here, a card per species, the call and the chain | `gleaming_ui` |
| `gleaming_box` | Bill's PC as a grid with the party and a card | `gleaming_ui` |

They share nothing but the kit, so they are three mods: a player can keep
Crystal's Pokedex or another mod's and still have the DexNav. Each has a
GLEAMING or CRYSTAL row in OPTIONS, as the other UI mods.

Names (species, moves, items) are in mixed case in the game's own font,
as in every GleamingUI mod.

## Decisions

1. **The engine keeps the Pokedex's model.** `gleaming_dex` wraps the
   engine menu's drawing and, for the new pages, its input on the entry.
   Crystal's three orders, its search and the Unown dex stay as they are
   in behaviour.
2. **The entry's tabs** are Info, Stats, Bio, Moves and Area. Stats has
   the six base stats and their total. Bio has catch rate, base
   experience, growth, egg groups, hatch, gender ratio and the evolution
   line. Moves has the level-up moves; TMs are a second list. The pages
   read the game's merged data at draw time, so Gleaming Moveset's lists
   and Gleaming Split's categories show when installed.
3. **A species not yet caught shows less.** Seen only: Info without the
   text, and Area. Stats, Bio and Moves open once it is caught, so the
   Pokedex does not hand out everything from the first sighting. (An
   option to show everything can come later if wanted.)
4. **The boxes stay fourteen of twenty.** Gleaming has twenty boxes; here
   that would change the save's shape and break it for a player who
   removes the mod. `gleaming_box` is a new screen over the engine's
   boxes and its rules, nothing more.
5. **The box screen** is Gleaming's: the grid, the party strip, the card,
   SELECT for the mode (menu, swap, item), the box's menu (change,
   rename, colour). The colour of each box is the mod's own save data.
   Moving between boxes is free; Crystal's "saving" on a box change is
   the engine's and is kept wherever the engine does it.
6. **The DexNav's screen** is Gleaming's area screen and species card:
   one row of icons per way of meeting (grass or cave by time of day,
   surf, each rod in the bag, Headbutt, Rock Smash), the share of each,
   the levels, a ball when caught, a silhouette when not seen, a count of
   the area.
7. **The call is an option.** DEXNAV CALL ON or OFF, on by default:
   A on a species starts a wild battle with it, by what is in front (on
   foot the land's list of the hour; surfing, the water's; a rod facing
   water; Headbutt facing a tree; Rock Smash facing a rock). It changes
   how hard a species is to find, so a player can turn it off and keep
   the DexNav as a list.
8. **The chain is an option too.** DEXNAV CHAIN ON or OFF, on by default:
   beating or catching the same species in a row gives the next one
   better DVs (one, two, three best ones from 5, 10 and 20), an egg move
   from 20, and more tries at a shiny. Gleaming's hidden ability step has
   no meaning in Crystal and is dropped. With Gleaming Shiny the extra
   tries go on top of SHINY ODDS.
9. **Where the DexNav opens.** A START row of its own, added through the
   engine's START menu hook; with Gleaming Menus it is an icon of the
   phone. It appears once the player has the Pokedex.
10. **Other mods.** Each mod's own marks keep their own drawing and use
   the place the screen exports, as with the party menu and the bag.
   Gleaming Debug gets a tab per mod in the closing pull requests.

## Pull requests

A mock painted over the real game, sent for approval, comes before every
pull request that changes a screen. Each one has a unit test of its view
and a driver on the Crystal ROM, and updates its mod's README and the
CHANGELOG.

**gleaming_dexnav (5)**
1. Skeleton and the data: the rows of a map by way of meeting, shares
   and levels, read from the engine's query and the game's tables; unit
   tests against Crystal's routes. No screen yet.
2. The area screen and the START row (and the phone's icon).
3. The species card.
4. The call (DEXNAV CALL), each way of meeting.
5. The chain (DEXNAV CHAIN), debug rows, closing.

**gleaming_dex (5)**
1. Skeleton and the list (POKEDEX GLEAMING or CRYSTAL), the three orders.
2. The entry: the tab bar, Info and Area.
3. Stats and Bio.
4. Moves; the search, the option screen and the Unown dex in the look.
5. Closing: the new entry after a catch, debug rows, docs.

**gleaming_box (4)**
1. Skeleton and the screen: grid, party strip, card, moving a Pokemon
   (PC BOXES GLEAMING or CRYSTAL).
2. The modes on SELECT (swap, item) and a Pokemon's menu (summary,
   release, item).
3. The box's menu: change, rename, colour.
4. Closing: debug rows, docs.

Order: the three are independent and can run in parallel. If one goes
first it is `gleaming_dexnav`, the only one nobody has made.

## Left out

Twenty boxes, wallpapers, a search across boxes, multi-select; a
Pokedex grid of pictures; a DexNav for the Bug-Catching Contest, the
roaming beasts and the swarms' phone calls (the swarm itself shows, since
the engine's table has it).
