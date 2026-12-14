# Gleaming House

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

A house of your own for the original Pokemon Crystal: bought in Goldenrod, standing in Cherrygrove City, laid out by you, with a yard behind it.

The plan was [docs/dev/house-plan.md](../../docs/dev/house-plan.md) (12 pull requests, all done): the house on the town, Nora, who sells it, its upgrades and its furniture, the room and its decorations, the basement with all its services and the Day-Care under it, the visitors with their guest book, the trophy case, Nora's phone, and the yard with its garden, its pen, its honey tree and its lot.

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
  | TRAINER | the Hall of Fame, with Gleaming EVs, Gleaming IVs or Gleaming Natures | ¥25,000 |
  | PEN LVL 1, 2, 3 | the house, each after the one before | ¥10,000, ¥15,000, ¥20,000 |

  The house and all of them are ¥139,500, about a third of what Crystal's trainers pay if you beat each of them once. What each does is under the basement, the garden and the pen below. The advisor explains every upgrade your badges reach, bought or not, and never quotes a price.
- **The room.** Behind the door, a room of 12 by 8 cells made with the tiles of your bedroom in New Bark Town: a bed, your PC and radio (the bedroom's own: the same item storage and mail box; its DECORATION row decorates the house), a TV shelf, a table, a plant, stairs down and a red rug at the way out. The bed asks "Take a rest?" and heals your party; with Gleaming Clock installed it then asks "Sleep until..." like your bed at home. The stairs lead to a basement that is still empty. A save made in the room continues there.
- **The basement.** Down the room's stairs, a basement of 12 by 8 cells made with the tiles of your house in New Bark: a bookcase, the stairs up and a shop counter. It is bare until you buy its services from Nora (the RECORD PLAYER goes in the room):
  - **RECORD PLAYER**: the room's radio. Once bought, A on it asks RADIO (the radio as before) or RECORD PLAYER, which lists HOUSE (the house's own song, Cherrygrove's houses') and every song of Crystal by name; the one you pick plays in the room and the basement from then on.
  - **CATALOGUE**: a clerk behind the counter, talked to across it. He asks which row you want (RECOVERY, POKé BALLS, OTHER) and opens Crystal's mart on it, at the ROM's prices, with SELL as in any mart. His stock is what Crystal's town marts sell, each mart from the badges that reach it (Cherrygrove and Violet from the start, Azalea at one, Goldenrod at two, Ecruteak at three, Olivine at four, Blackthorn at seven, Kanto's and the Indigo Plateau's at eight). No TMs, no mail, no vitamins, nothing from the special shops.
  - **BOUTIQUE** (after the CATALOGUE): two more rows for the clerk, which Crystal sells nowhere. STONES: the Fire, Water, Thunder, Leaf, Sun and Moon Stones and the Everstone, ¥2,100 each. HELD ITEMS: from six badges the items that power up a type (Mystic Water, Miracle Seed, Magnet, NeverMeltIce, BlackBelt, Poison Barb, Soft Sand, Sharp Beak, TwistedSpoon, SilverPowder, Hard Stone, Spell Tag, Dragon Fang, Metal Coat, BlackGlasses, Pink Bow, Polkadot Bow) at ¥9,800, what Azalea asks for Charcoal; from eight badges Quick Claw, King's Rock, Scope Lens, BrightPowder, Focus Band and Smoke Ball at ¥10,000; after the Hall of Fame Leftovers at ¥20,000. Crystal's own prices for held items are what you get selling them (Leftovers ¥200), so these are the mod's. Never sold: Lucky Egg, Amulet Coin, the items for one species, Berserk Gene and the Berries.
  - **DUMMY**: a Sudowoodo standing still. Talk to it, pick any Pokemon you have seen, and fight it at the level of your highest Pokemon: all its DVs 15 (so never shiny), no item. It never acts ("The dummy stands still."), a hit that would knock it out leaves it standing, and after every hit a line gives the damage and its share of its HP ("123 damage, 45/100 of its HP"); its HP fill again each turn. RUN always works, a ball is refused and kept, and losing costs nothing. When the battle ends the game is put back as it was before it: your party's HP and PP, your bag and your money; only the clock goes on.
  - **DAY CARE**: stairs down in the basement's north-west corner to a second basement, a Day-Care of your own, apart from Route 34's. Its lady (Crystal's granny) greets you and asks which of her two places; each place's talk is Crystal's own Day-Care talk (leave a Pokemon, take it back for ¥100 and ¥100 a level grown, the eggs), with the same rules, fees and odds. With an egg waiting she offers it first. The two you leave walk about her floor; talk to one for its cry, "staying at the DAY-CARE" and how the two get along (very well, fine, not very well, or they ignore each other and will have no egg). They grow and breed on your steps right after Route 34's pair, so with both you have four Pokemon growing and two pairs breeding. With Gleaming Agenda the You page shows each one's levels grown and the egg.
  - **TM COUNTER**: a man behind the counter beside the clerk, with Crystal's mart of every TM, no HMs, growing with your badges. A TM some mart of the game sells is on it from the badges that reach that mart, at that mart's price (Goldenrod's Dept. Store from two badges, Celadon's from eight; with Gleaming Moveset also its TMs in the towns' marts). The rest go by their move's power: up to 70 from four badges at ¥10,000, up to 85 and the status moves from eight at ¥20,000, up to 100 from twelve at ¥30,000, the strongest from sixteen at ¥50,000. With Gleaming Moveset its TM51 to TM105 are on it too.
  - **TUTOR MASTER** (with Gleaming Moveset): in the tutors' purple. He teaches the moves of that mod's five tutors (Signal Beam, Vacuum Wave, Draco Meteor, Dual Chop, Lava Plume) for free and as often as you like, each once you have visited its tutor's town (Azalea, Cianwood, Blackthorn, Cinnabar), on Crystal's tutor screen (ABLE / NOT ABLE). His last row, **EGG MOVE**, is Gleaming Moveset's egg-move tutor, free: a Pokemon, then one of its line's egg moves.
  - **TRAINER** (the Hall of Fame, with Gleaming EVs, Gleaming IVs or Gleaming Natures): his rows follow the mods. EFFORT (with Gleaming EVs and Gleaming UI): ¥500 to set a Pokemon's six EVs on a screen of its own: up and down pick a stat, left and right take or add 4 (held, they repeat), SELECT sets it to 0, never past 252 a stat or 510 in all; the stat they give shows beside each, in green with the gain while it differs; A pays and writes them, B leaves without paying. HYPER TRAIN (with Gleaming IVs): free, ONE STAT (its IV shown) or ALL SIX to 31. MINT TEA (with Gleaming Natures): the Flower Shop lady's cup in his words, same price and rules. NICKNAME: free, the Name Rater's rule (a traded Pokemon keeps its name).
- **Visitors.** Most days somebody waits in the room, standing above the table. One day in four nobody comes, nobody comes two days running, and whoever never came comes first. Who comes:

  | Visitor | From | Visit |
  |---|---|---|
  | Mom, Prof. Elm, Prof. Oak | the house | a gift |
  | Kurt | the Slowpoke Well cleared | a gift |
  | Bill | Eevee received at his home | a gift |
  | Kris or Chris | with Gleaming Rivals, their number held | a gift, then a battle asked |
  | Silver | beaten at Mt. Moon | a battle asked |
  | Cap and Laser | with Gleaming Rivals, from their first story battle | a gift, then a battle asked; only a battle once you have beaten them for the last time |

  On the day Gleaming Rivals' Cap and Laser come with their invitation to Mt. Silver, nobody else visits, and the guest book counts them both. They do not visit while they wait for you at the summit. After the summit is won they ask for a battle with new lines.
  | The sixteen gym leaders | with Gleaming Rematch, each from their badge | a battle asked |

  The gifts are Crystal's items and grow with your badges (4 to 7, 8 to 15, 16 or the Hall of Fame): Mom three Berries of one kind (Gold Berries, MiracleBerries or MysteryBerries from 8 badges, five from 16), Elm a PP Up, two Ethers or two MysteryBerries (after: a Rare Candy one visit in five, else a PP Up, a Max Ether or an Elixer), Oak Poke Balls, Great Balls or Ultra Balls by how many Pokemon you have caught (ten Ultra Balls from 155), Kurt his balls of one colour and Apricorns of another, Bill an evolution stone (two from 16 badges), Kris Hyper Potions, Great Balls or Revives (then Full Restores, Ultra Balls, PP Ups; then Max Revives). Cap and Laser bring Gleaming Crystal's gifts by their own badge steps: Cap two Revives or three Super Potions (from 3 badges a PP Up, a Rare Candy or three Revives; from 6 two PP Ups, two Rare Candies or a Max Revive), Laser two of one X item (from 4 badges one vitamin, from 8 two). A full bag sends the gift to your PC.

  A battle at home can be lost: no white-out, no money lost, and your party is healed after it, won or lost. Every Pokemon of their team goes up by the same amount until the strongest is at your strongest Pokemon's level (never down; with Gleaming Scaling its own rule may raise them more), evolving on the way. The leaders bring their gym team, and after Red the second team of Gleaming Rematch (its HARD team on Gleaming Difficulty's HARD or ULTRA); Kris their last team; Cap and Laser the team of the last story battle you fought against them; Silver his Mt. Moon team. A win pays money, 2 BP with Gleaming Frontier, and the first win against each sends home a decoration you do not have yet (a bed, a carpet, a plant, a poster, a console or a doll, for your bedroom's PC), or a Rare Candy once you have them all. Answer NO and they wait for the rest of the day. "The day" is Gleaming Clock's day when it is installed, otherwise your computer's date.

  With Gleaming Agenda, the You page shows who waits ("Kurt at home", "Whitney wants a battle") and the GUIDE has a Visitors entry.
- **The guest book.** The room's table opens it (its GUEST BOOK row): a card for everyone who has visited, with their sprite, their name and their visits, and for those who fight, their wins (green) and losses (red). The bar counts the guests out of everyone who can come with your mods. Up and down scroll, left and right turn a page, A or B close it. Without Gleaming UI the table says how many guests signed it.
- **Decorating.** The table offers DECORATE, GUEST BOOK and TROPHIES; DECORATE, or the PC's DECORATION row in the house, opens the mode. A cursor moves over the room: green on a free cell, yellow on a piece, red on the house's own (the PC with the radio, the table, the stairs, the rug at the door and the back door's place). A on a free cell lists the categories with something to set up (CARPET, PLANT, POSTER, CONSOLE, DOLL, BIG DOLL, FURNITURE), then the pieces; A on a piece offers MOVE and PUT AWAY; SELECT puts everything away after a yes; B leaves. Posters and wall furniture go on the north wall (three free slots), everything else on the floor: a plant, a flower box or a carpet takes a block, the dining table two, a doll, a console or a trophy one cell, a big doll two cells by two. A doll may stand on a carpet. Nothing is set up where it would cut the way from the door to the PC, the bed, the table, the stairs, the back door or the cell where visitors stand, and never on your own cell; a line says why.
  - **Crystal's decorations**, shared with your bedroom: what you own serves both rooms, and each piece stands in one. Set up in the house, it leaves the bedroom; set up in the bedroom (from its PC), it leaves the house. A carpet is a square of one block you walk on; side by side they make a bigger one.
  - **The bed** is the house's own: always there (it heals), it can be moved and never put away. A on it offers COVER: any bed you own (FEATHERY, PINK, POLKADOT, PIKACHU), which stays in your bedroom too.
  - **The TV shelf and the plant** the room came with are the house's own pieces: they can be moved or put away and set up again.
  - **The trophy case** is the house's own piece of wall furniture too (a new house has it on the wall beside the PC).
- **Nora's FURNITURE.** Once the house is yours, a FURNITURE row in Nora's list (before CANCEL, also when no upgrade is open) sells the furniture of Crystal's other homes, one of each:

  | Piece | Where it goes | Price |
  |---|---|---|
  | TV | the wall | ¥4,000 |
  | KITCHEN | the wall | ¥3,000 |
  | FRIDGE | the wall | ¥3,000 |
  | BOOKSHELF | the wall | ¥2,000 |
  | BOOKCASE | the wall | ¥2,000 |
  | PICTURE | the wall | ¥1,000 |
  | WINDOW | the wall | ¥1,000 |
  | DINING TABLE | two floor blocks | ¥3,000 |
  | BIG TABLE | a floor block | ¥3,000 |
  | FLOWER BOX | a floor block | ¥1,500 |

  CHEAP IMPROVEMENTS does not change them.
- **The yard.** A dark doorway in the room's north wall, beside the radio, is the back door. Behind it is the house's yard: a fenced lawn with the back of the house on its north side, laid out like Gleaming Crystal's, and round the fence a little Cherrygrove of its own (the sea, a Pokemon Center and a Mart, houses and streets) that you see but cannot reach. Inside: the garden's field, the honey tree, a small fenced pen with its gate and sign and the lawn.
- **The garden.** Two rows of plots, each a bed of furrows framed in dark earth on the plain path, a free cell between two plots, two rows to walk between the rows. Eight plots, twelve with the GARDEN upgrade (the last two of each row; grass until then). Press A on an empty plot to plant a Berry or an Apricorn from your PACK (the list shows the ones you hold). It sprouts, and from the next day it is a tree in blossom with its fruit: press A to pick 3 to 5 of what you planted, one more if you watered it with the SQUIRTBOTTLE while it grew. With a full PACK the fruit waits on the tree. "The next day" is Gleaming Clock's day counter when it is installed, else your computer's date. The path, the plot's bed, the sprout and the tree are tiles this mod draws, in Crystal's four shades and colours, into free slots of the Johto tileset's picture.
- **The gardener** (GARDENER upgrade). He stands by the field. Everything planted from the day you first walk into the yard with him hired counts as watered; talk to him and he picks every ripe plot for you and, if you say YES, plants each one again with one of its own fruit.
- **The pen.** Wild Pokemon come to stay in the yard's small fenced pen: one each morning (from 4), day (from 10) and night (from 18), counted by Gleaming Clock's day when it is installed (else your computer's date) and the game's clock. Three stay at most; a new one takes the place of the one that came first, and after a long time away only the last three are there. They stand in the pen as Crystal's party icons, bouncing like the Day-Care's Pokemon (a shiny one's colours show in the battle). Talk to one for a wild battle at about your badges' level (5 to 59): caught or beaten it goes back to the wild, if you run it stays. Who comes:

  | Group | Opens | Species |
  |---|---|---|
  | Morning and day | always | Spearow, Aipom, Ledyba, Exeggcute, Pineco, Heracross |
  | Night | always | Hoothoot, Spinarak, Murkrow, Venonat, Pineco |
  | BABIES (rare) | the house | Togepi, Pichu, Cleffa, Igglybuff, Smoochum, Elekid, Magby, Tyrogue |
  | 4 BADGES (rare) | 4 badges | Eevee, Chansey, Ditto, Mareep, Phanpy, Teddiursa |
  | 8 BADGES (rare) | 8 badges | Dratini, Larvitar, Lapras, Porygon, Scyther, Pinsir |
  | STARTERS (rare) | the Hall of Fame | the two Johto starters you did not choose |
  | 12 BADGES (rare) | 12 badges | Bulbasaur, Charmander, Squirtle |
  | 16 BADGES (rare) | 16 badges | Kabuto, Omanyte, Aerodactyl, Sneasel, Kangaskhan |
  | RED (rare) | Red beaten | Snorlax, Tauros, Miltank, Skarmory, Mr. Mime |

  One visitor in ten is rare. Nora's PEN LVL 1, 2 and 3 raise that to 15, 20 and 30 in 100, and the shiny chance from 1 in 512 to 1 in 128, 32 and 6. A visitor that is not shiny has 3, 4, 5 or 6 perfect stats by the level: Crystal's DVs at 15 (four DVs at most, so from PEN LVL 1 all four), or IVs at 31 with Gleaming IVs, which also lets a shiny one have them; without it a shiny has Crystal's shiny DVs. The pen's sign tells the chances and, from a list of the groups, who may come; the ones you have not seen read ?????.
- **The honey tree.** The lone tree by the pen has honey for sale (Crystal has no Sweet Honey to bring): its menu shows your money. HONEY (¥300) makes rare visitors twice as likely for the next three arrivals; each group's honey (BABY ¥500, MEADOW ¥1,000, WILD ¥1,500, STARTER ¥2,500 for the starters and 12 badges, AMBER ¥2,000, EXOTIC ¥3,000 for Red's) does the same and makes the rare ones of its group. A group's honey is sold once its group is open. A new honey takes the place of the one on the tree.
- **The lot.** Each day four Pokemon of your PC boxes (never an Egg) stand in the yard with their party icons: by the honey tree, south of the field, west of it and between two plots. The day and your trainer ID choose them, so a reload keeps the day's four; one you withdraw or release is replaced by the next and the others keep their places. Talk to one: its cry and a line by its happiness, as the Name Rater's (under 50 it "glances at you warily", from 150 it "looks so happy to see you", between it enjoys the morning sun, the sun or the cool night air), and once a day each a point of happiness. One of the four has found something each day: a Berry three days in four, else a TinyMushroom, a Stardust or a Silver Leaf, given once; with a full PACK it goes to the PC.
- **The trophy case.** A glass case on the room's wall (Gleaming Crystal's drawing): A on it, or the table's TROPHIES, opens a wooden case of three boards, four trophies a board, a page after another (left and right past a board's end turn the page, A or B close it). Each trophy is its own figure on a pedestal: gold once a mark is won, and for a count bronze, silver, gold, platinum, then crystal at its last tier; one not won yet is a dark silhouette. Under the case: its name, its tier ("Won", "Gold", "Not yet"), what it is for and, for a count, "137/250" with a bar to the next tier. The bar counts the trophies won out of all.

  | Trophy | Won |
  |---|---|
  | Champion | the Hall of Fame entered |
  | Badges | 8 and 16 badges |
  | Pokédex | 50, 100, 150, 200 species caught, then every species but Mew and Celebi |
  | With Gleaming Records: Red | Red beaten on Mt. Silver |
  | Shinies | 1, 5, 10, 25, 50 shiny Pokemon met |
  | Trainers, Wild KOs, Caught, Hatched, Steps | the achievements' own tiers (Trainers 10, 50, 100, 250, 500...) |
  | Tower, Unown, Beasts, Lugia, Ho-Oh, Gyarados, Sudowoodo, Snorlax, Lv. 100, Eeveelutions | RECORDS 2's marks |
  | another mod's mark on RECORDS 2 | as it says, with a plain figure |

  Nothing is counted anew: the case reads your save and Gleaming Records. Without Gleaming UI the case says how many trophies are won.
- **Nora's phone.** When you buy the house Nora gives you her number (NORA, with the register jingle). It can't be deleted. With the phone full she says so, and gives it at the next talk once there is room. She calls when one of her upgrades opens by your badges or the Hall of Fame while you are outside (a town or a route), once, naming all that opened together: in practice at five badges (GARDEN, GARDENER), six (CATALOGUE) and the Hall of Fame (the TRAINER, with its mods). An upgrade that opens through another one you bought (the BOUTIQUE, the pen's next level) is said at her desk instead. Call her and she names what she can set up now, or says nothing is new.

  With Gleaming Agenda, the You page has two rows more: House upgrades (how many Nora sells now) and Garden (the ripe plots).
- **CHEAP IMPROVEMENTS** (OPTIONS, off by default). Every upgrade costs ¥100. The house keeps its price.
- **HOUSE** (OPTIONS, on by default). Off, Cherrygrove is as Crystal made it, pond included, and Nora and her desk are not in the store. A house you bought stays bought, with all in it, and comes back when you turn it on again.

- **With Gleaming Debug**, a House tab on its Mods page: the house owned or for sale, a warp into the room, each upgrade bought or not, one more visitor in the pen now, who visits today (or nobody), and 1,000 steps for the Day-Care's pair.
- **In 3D** ([Gmarc's Gen 2 Voxel Mod](https://github.com/gmarcmods/gmarcs_gen2_voxel_mod)), the town, the room, both basements, the yard and Nora's desk stand and are walkable. Three pieces the voxel mod does not know look plain: the garden's plots are pale slabs, the room's bed is a box on its side and the DUMMY lies flat.

## Installing

From gen1recomp's mod manager, or download `gleaming_house-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- The house changes six blocks of `CHERRYGROVE_CITY` (blocks (17,0) to (18,2)) and adds a sign, a locked door's text and, once the house is owned, a warp. It only does so when those blocks are Crystal's own: a mod that already changed that corner of Cherrygrove is left alone and the house is not put. Two of the blocks (the fenced yard) and a copy of the house's front with its door shut are added to `TILESET_JOHTO` after Crystal's 128, made from Crystal's own tiles at run time.
- The room is a map of the mod's own (`GLEAMING_HOUSE_1F`, registered through the engine's maps registry) in Cherrygrove's map group (26), number 110: Gleaming House numbers its maps 110 to 119 there. It uses a tileset of the mod's own, `TILESET_GLEAMING_HOUSE`: a copy of `TILESET_PLAYERS_ROOM` whose picture is made at run time (the engine's `Assets.compose`) from your bedroom's tiles with the furniture's tiles copied from `TILESET_PLAYERS_HOUSE` and `TILESET_HOUSE` into the bedroom's unused tile slots; the furniture's blocks follow the bedroom's own, and its rug and shut stairs are two blocks after its 128. Without the furniture's tiles (a game where they can't be made) the room keeps `TILESET_PLAYERS_ROOM` and Nora's furniture can't be set up. The PC and the radio call the bedroom's own scripts. A save made in the room and loaded without the mod continues at home, as gen1recomp does for any map it no longer knows.
- The yard is a map of the mod's own too (`GLEAMING_HOUSE_YARD`, number 111 in group 26), on `TILESET_JOHTO` with Cherrygrove's colours, song and landmark. Its field's six blocks (a plot each, as soil, sprout or tree), the pen's gate and the room's back door are blocks added after Crystal's 128 at run time. The garden's four cells (the path's earth, a plot's bed, the sprout and the tree) are sixteen tiles drawn in code at the Johto sheet's free slots `$e0`-`$ef`: a wrap of `World.atlasFor` (`engine_internals`) paints them on the sheet the game makes for Johto maps, roof colours and all, and their palettes are the soil's and the flowers'. The plots are saved by number in the mod's save (`plots`).
- The pen's visitors are objects of the yard's map, put before it is built, whose sprite is the engine's own Day-Care sprite of a species' icon (`World:breedmonSpriteDef`) with Crystal's bouncing movement; one beaten or caught is taken off with `World:disappearObject`. They are saved in the mod's save (`pen`), with the honey on the tree. The lot's Pokemon are objects of the same kind; the day's cells, talks and find are in the mod's save (`lot`), and the happiness point is written on the boxed Pokemon. The battle is the engine's `World:startBattle` with a wild Pokemon. With Gleaming IVs installed its `set` and `setShiny` give the perfect IVs and the shiny mark.
- Nora's desk adds three blocks to `TILESET_MART` after Crystal's 128, made of the store's own tiles (its counter and its potted plant), and writes them over three blocks of plain floor of `GOLDENROD_DEPT_STORE_1F` (blocks (7,1) to (7,3)) only while she is there and only where the floor is Crystal's own. Nora and the advisor are two people added to that map.
- The house's decorations are kept in the mod's save (`decor`). Crystal's decorations are read from the game's own event flags and bedroom slots (`save.decorations`): setting one up in the house clears the bedroom slot holding it. In the house only, the PC's DECORATION row opens the house's mode instead of Crystal's menu (a wrap of `Screens.push` for `Gen2DecorationMenu`, permission `engine_internals`); in the bedroom it is Crystal's.
- A wrap of `World.setMap` (`src/world/gen2/World.lua`, permission `engine_internals`) puts the lot, the desk, the day's visitor and the yard as the save says before each map is built (and the field on the yard once it is built).
- The basement is a map of the mod's own (`GLEAMING_HOUSE_B1F`), number 112 in group 26. It uses `TILESET_PLAYERS_HOUSE`; its counter is two blocks added to that tileset after Crystal's 128, made from the kitchen counter's tiles with the counter's cells talked across (`COLL_COUNTER`). With the basement the room's stairs are Crystal's own stairs block with a warp.
- The RECORD PLAYER writes the house's two maps in the game's `audio.mapSongs`. Once it is bought the room's radio runs a script of the mod's that asks first and then calls the bedroom's own radio script for RADIO.
- The clerk opens the engine's own mart (`Gen2MartMenu`) on a list of the mod's; a wrap of `MartMenu.new` puts the BOUTIQUE's and the TM COUNTER's prices on its rows, and only on a mart the mod opened. The TM COUNTER reads the game's TM items and marts' lists when you talk to him, so TMs another mod adds to the items and the marts are on it.
- The Day-Care's basement is a map of the mod's own (`GLEAMING_HOUSE_B2F`), number 113 in group 26, on `TILESET_PLAYERS_HOUSE` (Crystal's blocks: its stairs up `$23`, the first basement's stairs down `$24`). Its two places and egg are the mod's save (`daycare`) in the shape of the engine's `save.dayCare`; the engine's Day-Care (`Breeding` and `Gen2DayCareMenu`) is handed a stand-in save whose `dayCare` is that table and whose every other field reads and writes the real save. A wrap of `Breeding.step` (`src/core/gen2/Breeding.lua`, `engine_internals`) runs the engine's `dayCareStep` on it after Route 34's, on a step that hatched nothing. The two left there are objects with the engine's own Day-Care sprite of a species' icon (`World:breedmonSpriteDef`). A save without the mod keeps them in the mod's save, untouched.
- The Tutor Master reads Gleaming Moveset's exports (`Places.TUTORS`) and the engine's visited towns (`FieldMoves.hasVisitedSpawn`), and opens the engine's tutor screen (`MoveTutor`), which reads the species' lists that mod writes; EGG MOVE runs that mod's `eggTutor(vm, { price = 0 })`. The trainer's EFFORT and HYPER TRAIN write through Gleaming EVs' and Gleaming IVs' exports (`get`, `set`); MINT TEA runs Gleaming Natures' `tea(vm, { lines })` with his lines.
- The DUMMY's battle is the engine's `World:startBattle` with a wild Pokemon marked as the dummy. Wraps of `Battle.takeTurn`, `Battle.dealDamage`, `Battle.resolveFaints`, `Battle.runRoll` (`src/battle/gen2/Battle.lua`) and `BattleState.useItemBody` (`src/ui/gen2/BattleState.lua`) do nothing in any other battle.
- The visitors' battles use the game's own trainers (the leaders' classes, `RIVAL2`, Gleaming Rivals' Kris, Cap and Laser, whose look and team that mod's `houseGuest` export answers) and a `trainer.party` hook that raises their levels, just outside Gleaming Scaling's. The first win's decoration sets Crystal's own decoration flag. A gift that does not fit in the bag goes to `save.pcItems`.
- The trophy case's eight tiles are drawn in code (`src/CaseArt.lua`) into free slots of the room's own sheet, after the furniture's, each tile row in one of the room's palettes (yellow, red, grey, blue); its block follows the furniture's in `TILESET_GLEAMING_HOUSE`. Its screen (`GleamingHouseTrophies`) reads Gleaming Records' exports (`marks`, `get`, `Achievements`) when it is there.
- Nora's number is a contact of the engine's `phone_contacts` registry (`PHONE_GLEAMING_NORA`, index 39, after Gleaming Rivals' Kris at 38), answering at any hour; a wrap of the engine's `Phone.canDelete` (permission `engine_internals`) keeps it out of Delete. Her calls ring through `World:receivePhoneCall` on a step outside, 64 steps at least after the last, as Gleaming Agenda's calls do. What was told is kept in the mod's save (`phone`).
- The debug tab is added through Gleaming Debug's exports (`addPage`, `list`) when the game is ready; without that mod nothing of it runs.
- Nothing of the ROM is shipped: every block is taken from your own game.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
