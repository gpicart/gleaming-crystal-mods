# Gleaming House

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

A house of your own for the original Pokemon Crystal: bought in Goldenrod, standing in Cherrygrove City, laid out by you, with a yard behind it.

The plan is [docs/dev/house-plan.md](../../docs/dev/house-plan.md) (12 pull requests). In so far: the house on the town, Nora, who sells it and its upgrades, the room, the visitors with their guest book, and the yard with its garden.

## What it changes

- **The house on the town.** In Cherrygrove City's north-east clearing, where Crystal has a pond, stands a house with a fenced flower yard behind it. A sand path runs from its door down to the way to Route 29, with a sign beside it. Until you buy it the sign reads FOR SALE and the door is locked; once it is yours the sign carries your name. The trees round the clearing stay.
- **Nora, the estate agent.** From the fourth badge Nora stands behind a desk of her own against the east wall of Goldenrod's Dept. Store 1F, with the house advisor beside her; you talk to each across the desk, as to the receptionist. The house is ¥10,000. Once it is yours she sells its upgrades, one by one, as your badges reach them (the list scrolls, your money shows top left):

  | Upgrade | From | Price |
  |---|---|---|
  | RECORD PLAYER | the house | ¥2,000 |
  | DUMMY | 3 badges | ¥5,000 |
  | DAY CARE | 3 badges | ¥7,500 |
  | TM COUNTER | 4 badges | ¥7,500 |
  | TUTOR MASTER | 4 badges, with Gleaming Moveset | ¥7,500 |
  | GARDEN | 5 badges | ¥5,000 |
  | GARDENER | 5 badges | ¥5,000 |
  | CATALOGUE | 6 badges | ¥10,000 |
  | BOUTIQUE | 6 badges, after the CATALOGUE | ¥10,000 |
  | TRAINER | the Hall of Fame, with Gleaming EVs or Gleaming IVs | ¥25,000 |
  | PEN LVL 1, 2, 3 | the house, each after the one before | ¥10,000, ¥15,000, ¥20,000 |

  The house and all of them are ¥139,500, about a third of what Crystal's trainers pay if you beat each of them once. What each upgrade does in the house comes with the next versions of this mod. The advisor explains every upgrade your badges reach, bought or not, and never quotes a price.
- **The room.** Behind the door, a room of 12 by 8 cells made with the tiles of your bedroom in New Bark Town: a bed, your PC and radio (the bedroom's own: the same item storage, mail box and DECORATION), a TV shelf, a table, a plant, stairs down and a red rug at the way out. The bed asks "Take a rest?" and heals your party; with Gleaming Clock installed it then asks "Sleep until..." like your bed at home. The stairs lead to a basement that is still empty. A save made in the room continues there.
- **Visitors.** Most days somebody waits in the room, standing above the table. One day in four nobody comes, nobody comes two days running, and whoever never came comes first. Who comes:

  | Visitor | From | Visit |
  |---|---|---|
  | Mom, Prof. Elm, Prof. Oak | the house | a gift |
  | Kurt | the Slowpoke Well cleared | a gift |
  | Bill | Eevee received at his home | a gift |
  | Kris or Chris | with Gleaming Rivals, their number held | a gift, then a battle asked |
  | Silver | beaten at Mt. Moon | a battle asked |
  | The sixteen gym leaders | with Gleaming Rematch, each from their badge | a battle asked |

  The gifts are Crystal's items and grow with your badges (4 to 7, 8 to 15, 16 or the Hall of Fame): Mom three Berries of one kind (Gold Berries, MiracleBerries or MysteryBerries from 8 badges, five from 16), Elm a PP Up, two Ethers or two MysteryBerries (after: a Rare Candy one visit in five, else a PP Up, a Max Ether or an Elixer), Oak Poke Balls, Great Balls or Ultra Balls by how many Pokemon you have caught (ten Ultra Balls from 155), Kurt his balls of one colour and Apricorns of another, Bill an evolution stone (two from 16 badges), Kris Hyper Potions, Great Balls or Revives (then Full Restores, Ultra Balls, PP Ups; then Max Revives). A full bag sends the gift to your PC.

  A battle at home can be lost: no white-out, no money lost, and your party is healed after it, won or lost. Every Pokemon of their team goes up by the same amount until the strongest is at your strongest Pokemon's level (never down; with Gleaming Scaling its own rule may raise them more), evolving on the way. The leaders bring their gym team, and after Red the second team of Gleaming Rematch (its HARD team on Gleaming Difficulty's HARD or ULTRA); Kris their last team; Silver his Mt. Moon team. A win pays money, 2 BP with Gleaming Frontier, and the first win against each sends home a decoration you do not have yet (a bed, a carpet, a plant, a poster, a console or a doll, for your bedroom's PC), or a Rare Candy once you have them all. Answer NO and they wait for the rest of the day. "The day" is Gleaming Clock's day when it is installed, otherwise your computer's date.

  With Gleaming Agenda, the You page shows who waits ("Kurt at home", "Whitney wants a battle") and the GUIDE has a Visitors entry.
- **The guest book.** The room's table opens it: a card for everyone who has visited, with their sprite, their name and their visits, and for those who fight, their wins (green) and losses (red). The bar counts the guests out of everyone who can come with your mods. Up and down scroll, left and right turn a page, A or B close it. Without Gleaming UI the table says how many guests signed it.
- **The yard.** A dark doorway in the room's north wall, beside the radio, is the back door. Behind it is the house's yard: a fenced lawn with the back of the house on its north side, laid out like Gleaming Crystal's, and round the fence a little Cherrygrove of its own (the sea, a Pokemon Center and a Mart, houses and streets) that you see but cannot reach. Inside: the garden's field, a lone tree, a small fenced pen with its gate and sign (its wild visitors come with a later version) and the lawn.
- **The garden.** Two rows of plots, each a bed of furrows framed in dark earth on the plain path, a free cell between two plots, two rows to walk between the rows. Eight plots, twelve with the GARDEN upgrade (the last two of each row; grass until then). Press A on an empty plot to plant a Berry or an Apricorn from your PACK (the list shows the ones you hold). It sprouts, and from the next day it is a tree in blossom with its fruit: press A to pick 3 to 5 of what you planted, one more if you watered it with the SQUIRTBOTTLE while it grew. With a full PACK the fruit waits on the tree. "The next day" is Gleaming Clock's day counter when it is installed, else your computer's date. The path, the plot's bed, the sprout and the tree are tiles this mod draws, in Crystal's four shades and colours, into free slots of the Johto tileset's picture.
- **The gardener** (GARDENER upgrade). He stands by the field. Everything planted from the day you first walk into the yard with him hired counts as watered; talk to him and he picks every ripe plot for you and, if you say YES, plants each one again with one of its own fruit.
- **CHEAP IMPROVEMENTS** (OPTIONS, off by default). Every upgrade costs ¥100. The house keeps its price.
- **HOUSE** (OPTIONS, on by default). Off, Cherrygrove is as Crystal made it, pond included, and Nora and her desk are not in the store. A house you bought stays bought, with all in it, and comes back when you turn it on again.

## Installing

From gen1recomp's mod manager, or download `gleaming_house-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- The house changes six blocks of `CHERRYGROVE_CITY` (blocks (17,0) to (18,2)) and adds a sign, a locked door's text and, once the house is owned, a warp. It only does so when those blocks are Crystal's own: a mod that already changed that corner of Cherrygrove is left alone and the house is not put. Two of the blocks (the fenced yard) and a copy of the house's front with its door shut are added to `TILESET_JOHTO` after Crystal's 128, made from Crystal's own tiles at run time.
- The room is a map of the mod's own (`GLEAMING_HOUSE_1F`, registered through the engine's maps registry) in Cherrygrove's map group (26), number 110: Gleaming House numbers its maps 110 to 119 there. It uses `TILESET_PLAYERS_ROOM`; its rug and its shut stairs are two blocks added to that tileset after Crystal's 128, made from Crystal's carpet and stairs. The PC and the radio call the bedroom's own scripts. A save made in the room and loaded without the mod continues at home, as gen1recomp does for any map it no longer knows.
- The yard is a map of the mod's own too (`GLEAMING_HOUSE_YARD`, number 111 in group 26), on `TILESET_JOHTO` with Cherrygrove's colours, song and landmark. Its field's six blocks (a plot each, as soil, sprout or tree), the pen's gate and the room's back door are blocks added after Crystal's 128 at run time. The garden's four cells (the path's earth, a plot's bed, the sprout and the tree) are sixteen tiles drawn in code at the Johto sheet's free slots `$e0`-`$ef`: a wrap of `World.atlasFor` (`engine_internals`) paints them on the sheet the game makes for Johto maps, roof colours and all, and their palettes are the soil's and the flowers'. The plots are saved by number in the mod's save (`plots`).
- Nora's desk adds three blocks to `TILESET_MART` after Crystal's 128, made of the store's own tiles (its counter and its potted plant), and writes them over three blocks of plain floor of `GOLDENROD_DEPT_STORE_1F` (blocks (7,1) to (7,3)) only while she is there and only where the floor is Crystal's own. Nora and the advisor are two people added to that map.
- A wrap of `World.setMap` (`src/world/gen2/World.lua`, permission `engine_internals`) puts the lot, the desk, the day's visitor and the yard as the save says before each map is built (and the field on the yard once it is built).
- The visitors' battles use the game's own trainers (the leaders' classes, `RIVAL2`, Gleaming Rivals' Kris) and a `trainer.party` hook that raises their levels, just outside Gleaming Scaling's. The first win's decoration sets Crystal's own decoration flag. A gift that does not fit in the bag goes to `save.pcItems`.
- Nothing of the ROM is shipped: every block is taken from your own game.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
