# Plan: Gleaming House

A house of your own for the original Pokemon Crystal: bought in Goldenrod,
standing in Cherrygrove, laid out by you, with a yard behind it (a garden, a
pen where wild Pokemon come to stay, four Pokemon from your boxes), people
who visit, and a basement whose services you buy one by one.

In Gleaming Crystal the house stands on Polished Crystal's tilesets, items,
species and its second currency ([events-plan.md](events-plan.md), "Left
out"). This plan is that work done again with Crystal's own pieces.

## Facts checked

- Gleaming's house is nineteen files (`House*`, `Garden`, `GardenPen`,
  `Decorations`, about 8,000 lines) plus its screens. The logic (what fits
  where, the pen's arrivals, the visitors' calendar, the upgrades' rules)
  carries over; the maps, the items, the species and every screen are new.
- Crystal has the pieces the room needs: the houses' tileset
  (`CHERRYGROVE_GYM_SPEECH_HOUSE` is the template), the bedroom's
  decorations (beds, plants, posters, dolls, consoles, carpets), the
  Squirtbottle, Berries and Apricorns as bag items, a Day-Care.
- Crystal does not have: natures, Bottle Caps, Exp. Candies, Sweet Honey,
  the Apricorn Box, regional forms, Munchlax or Happiny, Lyra, Cap, Laser.
- `CHERRYGROVE_CITY` in Crystal is 20 by 9 blocks. North-east of the
  Pokemon Center there is a clearing shut in by trees: a pond (blocks
  (17,0) and (18,0)) over two blocks of grass ((17,1) and (18,1)), one row
  of trees above the way out to Route 29.
- No mod here adds a map yet. gen1recomp has `mod.content.maps:register`;
  the Frontier's isle has proved it on Crystal (a full map record
  registered at load, the people's scripts added when the game is ready, a
  save made inside). A map takes its roof colours from its group, so the
  house's maps go in Cherrygrove's group, numbers 110 to 119 (the Frontier
  has 100 to 109 of its own group).
  The house also changes blocks and adds a warp on a map that exists,
  which no mod has done: pull request 1 proves that.
- In Crystal a Pokemon is shiny because of its DVs (Defense, Speed and
  Special 10, Attack one of eight values), so "six perfect DVs" and
  "shiny" cannot both be true. gleaming_evs leaves DVs alone. A mod of
  modern IVs is being planned apart (thread of its own); the pen uses it
  when installed.

## What the player sees

1. **Buying it.** From the fourth badge an estate agent, Nora, stands in
   Goldenrod's Dept. Store 1F with the house advisor beside her. ¥10,000.
   Until then the house in Cherrygrove is shut and its sign reads FOR SALE;
   after, the sign carries your name.
2. **Where.** In Cherrygrove's north-east clearing: the house takes the two
   grass blocks under the pond, a path opens from its door down to the way
   to Route 29, the sign stands right of that path. The trees round it stay.
   The pond behind the house is gone: the yard takes its two blocks, so
   from the town you see the house with its fenced yard behind it.
3. **The room.** 12 by 8 cells: the bed (heals, and with gleaming_clock asks
   "Sleep until..."), the PC, the table (DECORATE, GUEST BOOK, TROPHIES), a
   back door to the yard, stairs down.
4. **Decorating.** Gleaming's mode: a cursor over the room, green, yellow or
   red; Crystal's own decorations (the bedroom's, shared: a piece stands in
   one of the two rooms) and a furniture catalogue at Nora's.
5. **The yard**, a map of its own behind the back door (larger than the
   two blocks seen from the town, as a house's inside is): the garden's
   plots, the pen with its honey tree and its sign, and four
   Pokemon from your boxes on the grass.
6. **The house's life.** A visitor a day, the guest book, the trophy case,
   Nora's number and her calls when an upgrade opens.
7. **The basement.** Empty at first; each service is bought once at Nora's.

## Decisions (recommended; the owner confirms on the plan)

1. **One mod, `gleaming_house`**, needs gleaming_ui. Optional:
   gleaming_clock (the bed's "Sleep until..."), gleaming_agenda (rows on
   YOU, Nora on the phone list with gleaming_pokegear), gleaming_records
   (trophies), gleaming_rivals (Kris visits), gleaming_rematch (leaders as
   guests), gleaming_evs (the trainer's EFFORT), gleaming_moveset (the Tutor Master),
   gleaming_abilities (hidden abilities in the pen), gleaming_shiny (the
   pen follows SHINY ODDS), the IVs mod (the pen's IVs, the trainer's HYPER TRAIN), gleaming_frontier
   (nothing to pay: the house costs money only).
2. **Three layers, in this order**, each playable when merged: the house
   and the decorating; the yard; the life and the basement.
3. **The basement's services** (bought at Nora's, shown by badges):

   | Service | From | What it is in Crystal |
   |---|---|---|
   | RECORD PLAYER | the house | Crystal's songs by name; the chosen one plays in the house |
   | DUMMY | 3 badges | a species you have seen, at your level, that never acts: damage and its share after each hit |
   | DAY CARE | 3 badges | a second basement with a second Day-Care, Crystal's rules, apart from Route 34's |
   | TM COUNTER | 4 badges | every TM, no HMs, as in Gleaming: the list grows with the badges (the Dept. Stores' TMs at their own price from the badges that reach them, the rest by the move's power, the strongest last), gleaming_moveset's TMs included when it is installed |
   | TUTOR MASTER | 4 badges | only with gleaming_moveset: its tutors' moves, free |
   | GARDEN | 5 badges | four more plots |
   | GARDENER | 5 badges | waters and picks for you |
   | CATALOGUE | 6 badges | a mart at home: what the towns' marts sell, by the badges that reach them |
   | BOUTIQUE | 6 badges, after CATALOGUE | the evolution stones and Crystal's held items |
   | TRAINER | Hall of Fame | his rows follow the mods installed: EFFORT (the EV editor, ¥500 a use) with gleaming_evs, HYPER TRAIN with the IVs mod, MINT TEA if a mod ever adds natures; NICKNAME always. Sold only when at least one of those mods is installed |
   | PEN LVL 1, 2, 3 | the house | the pen's chances (decision 5) |

   **Left out**: CANDY, the clerk's row for Exp. Candies, which Crystal
   does not have: the clerk has one row less.
4. **The garden.** Eight plots (twelve with GARDEN). Plant a Berry or an
   Apricorn from the bag; ripe the next day, 3 to 5 picked; the Squirtbottle
   adds one. Crystal's ten Berries and seven Apricorns.
5. **The pen.** One arrival each part of the day, three stay at most, a
   normal wild battle when you talk to one. One in ten is rare, the rare
   groups open with the story:

   | Group | Opens | Species |
   |---|---|---|
   | Common, morning and day | the house | Spearow, Aipom, Ledyba, Exeggcute, Pineco, Heracross |
   | Common, night | the house | Hoothoot, Spinarak, Murkrow, Venonat, Pineco |
   | Babies | the house | Togepi, Pichu, Cleffa, Igglybuff, Smoochum, Elekid, Magby, Tyrogue |
   | Johto 4 | 4 badges | Eevee, Chansey, Ditto, Mareep, Phanpy, Teddiursa |
   | Johto 8 | 8 badges | Dratini, Larvitar, Lapras, Porygon, Scyther, Pinsir |
   | Starters | Hall of Fame | the two Johto starters you did not choose |
   | Kanto 4 | 12 badges | Bulbasaur, Charmander, Squirtle |
   | Kanto 8 | 16 badges | Kabuto, Omanyte, Aerodactyl, Sneasel, Kangaskhan |
   | Red | Red beaten | Snorlax, Tauros, Miltank, Skarmory, Mr. Mime |

   The levels (PEN LVL 1 to 3) raise the rare chance to 15, 20 and 30% and
   the shiny chance to 1 in 128, 32 and 6 (1 in 512 without one).
   **Without the IVs mod** a visitor that is not shiny has 3, 4, 5 or 6 DVs
   at 15 by level, and a shiny one has Crystal's shiny DVs with Attack 15.
   **With it**, the IVs and the shiny roll are apart, as in Gleaming.
   Hidden abilities for the Red group only with gleaming_abilities. The
   species of each group are a first proposal: the owner reviews them with
   pull request 6.
6. **The honey tree**, as in Gleaming: the tree has the honey. A on it
   opens its menu with your money at the top: plain honey (rare twice as
   likely for the next three arrivals) and one honey per rare group reached
   (a rare one is of that group), paid there. Crystal has no Sweet Honey
   item, so nothing comes from the bag.
7. **The lot.** Four Pokemon of your boxes by day and trainer ID; talking
   raises happiness once a day; one of them has found something (a Berry,
   else a TinyMushroom, a Stardust or a Silver Leaf).
8. **Visitors.** Mom, Prof. Elm, Prof. Oak, Kurt and Bill, each from the
   point of the story where you know them, with gifts of Crystal's items
   that grow with the badges. Kris or Chris with gleaming_rivals. The gym
   leaders as guests, with a battle that can be lost, with gleaming_rematch.
   Cap's and Laser's invitation is not carried over.
9. **Trophies.** The Trophy Case is a piece of the house, yours with it.
   It shows the marks and counts it can read: badges, the Pokedex, the Hall
   of Fame, Red, and with gleaming_records every counter and achievement.
10. **Nora's calls.** Her number on the day you buy; one call when an
    upgrade opens by badges or the Hall of Fame, while you are outside.
11. **Prices.** The house ¥10,000. Upgrades as in Gleaming for what stays
    (¥2,000 to ¥25,000), ¥139,500 in all. Pull request 3
    measures them against what Crystal's trainers pay and brings the owner
    a table before merging. The option CHEAP IMPROVEMENTS (¥100 each) stays.
12. **An option, HOUSE (ON/OFF).** Off: the clearing is as Crystal made it
    and Nora is not there; a house you bought stays bought, with all in it.
13. **Nothing of the ROM in the repository.** The house's front, the room
    and the yard are made at run time from the player's own ROM's blocks.
    A new block (the yard's fence corners, Nora's desk) is drawn in code.
14. **Voxel Mod (3D).** Not a goal of 1.0.0: the maps use Crystal's own
    blocks where they can so the 3D mod has a chance, and the closing pull
    request reports how it looks.

## Pull requests

A picture goes to the owner before any pull request that shows a new map or
screen (marked "picture").

1. **The house on the town.** The mod, its option, its save data; the
   proof that a mod can change blocks and add a warp on a Crystal map; the
   front in the clearing, the FOR SALE sign, the door shut. Picture (the
   town, in the game).
2. **The room.** The registered map, door in and out, a save made inside;
   the bed, the PC, the table's line. Picture. After 1.
3. **Nora.** Her desk in the Dept. Store with the advisor, buying the
   house, the upgrade list by badges, CHEAP IMPROVEMENTS, the price table.
   Picture (the desk). Can start with 1.
4. **Decorating.** The mode, Crystal's decorations shared with the bedroom,
   the furniture catalogue, the PC's DECORATION row. Picture. After 2.
5. **The yard and the garden.** The yard's map, the back
   door, the plots, planting, watering, picking, GARDEN and the GARDENER.
   Picture. After 2.
6. **The pen.** Arrivals, the battle, the sign's list, the levels, the
   honey tree, the IVs mod's exports when it is there. Picture (the sign
   and the tree's menu). After 5.
7. **The lot.** The four Pokemon, their lines, the found item. After 5.
8. **The basement, part one.** The map, RECORD PLAYER, DUMMY, CATALOGUE and
   BOUTIQUE. Picture. After 3.
9. **The basement, part two.** DAY CARE's second basement, TM COUNTER,
   TUTOR MASTER and the TRAINER with their mods. After 8.
10. **Visitors and the guest book.** The calendar, the five visitors, Kris
    and the leaders with their mods. The table of gifts and lines goes to
    the owner first. After 2.
11. **Trophies and Nora's phone.** The Trophy Case and its screen
    (picture), her number and calls, the AGENDA's rows. After 4.
12. **Closing.** The Gleaming Debug tab (own the house, buy an upgrade,
    send an arrival, set the day's visitor), the 3D report, README,
    CHANGELOG, the listing, 1.0.0.

## Questions for the owner

1. The pen's species, group by group (decision 5): reviewed with pull
   request 6. Answered: as proposed.

## Changes while coding

Pull request 5 (the yard and the garden):

- **The yard is Gleaming's, block for block** (the owner's pick, after a
  first mock of a smaller yard of its own): 14 by 12 blocks, the fenced
  yard in the middle with the house's back on its north side, and round it
  the yard's own little Cherrygrove (the sea, the Pokemon Center and the
  Mart, houses, streets). Crystal's Johto blocks have the same numbers as
  Polished's for nearly all of it; Polished's cherry trees became Crystal's
  trees, its footprints plain sand.
- **The garden's look is drawn in code** (decision 13): Crystal has no
  tilled soil and draws no fruit on its trees, so four cells (the path's
  plain earth, a plot's bed of furrows in a dark frame, a sprout, a tree in
  blossom with its fruit) are sixteen tiles drawn in
  Crystal's four shades into free slots of the Johto sheet, with the soil's
  and the flowers' palettes. The plots are tiles of the map (a block per
  plot, changed as it grows), not objects.
- **The plots stand as in Gleaming** (two rows of six, a free cell
  between two, picked from the two rows between), numbered the same.
- **Planting takes from the PACK through a list** of the Berries and
  Apricorns held (Crystal has no Berries pocket and no Apricorn Box).
- **The back door** is the room's wall block with a dark doorway in its
  left cell, beside the radio, as Gleaming's.
- **The pen is placed, empty** (its fence, gate and sign, for pull request
  6): cells 17..20 by 7..10, the gate at (18,11); the honey tree's place
  is a lone tree at (8,8). Later made as Gleaming's (the owner's ask, after the
  plan): cells 15..20 by 7..10, the gate at (14,9) on the west side, the
  sign at (13,10), the honey tree inside at (17,7); the sign and the tree
  open Gleaming's screens with Gleaming UI.

Pull request 6 (the pen and the honey tree):

- **The visitors are Crystal's party icons** on the map, as the Day-Care's
  Pokemon outside Route 34's house (`World:breedmonSpriteDef`, bouncing).
  Crystal's icons have no shiny colours: a shiny visitor shows it in the
  battle.
- **The sign is Crystal's**: its text gives the chances ("Rare: 15/100",
  "Shiny: 1/128"; the font has no percent sign), then a scrolling list of
  the groups; one chosen reads its species, ????? for the unseen.
- **The honey is all bought at the tree** (decision 6): plain HONEY ¥300
  stands for Gleaming's Sweet Honey; the group honeys keep Gleaming's
  prices. The groups and species are the owner's, as proposed (question 1
  answered).
- **The visitors' level** follows the badges (5 with none, about 3 more
  each, 57 to 59 with 16).

Pull request 7 (the lot):

- **The lot's four keep their cells** for the day: the cells the day gave
  are saved, and one withdrawn is replaced by the next of the ranking
  without moving the others (Gleaming's ranking alone moved them up).
- **They stand still**, bouncing like the pen's visitors: Crystal's icon
  sprites have no walking frames.
- **The finds are Crystal's**: its seven common Berries, TinyMushroom,
  Stardust and Silver Leaf (no Sweet Honey in Crystal).
- **Happiness**: one point a day each (Crystal has no smaller step event
  to reuse).

Pull request 11 (trophies and Nora's phone):

- **The case is Gleaming's drawing**, a glass case one cell wide and two
  tall drawn in code into the room's own tileset's free slots; it is a
  piece of the house's furniture (moved or put away like the TV shelf), on
  the wall beside the PC in a new house.  A on it, or the table's
  TROPHIES, opens the case's screen.
- **Without Gleaming Records the case holds three trophies** (Champion,
  Badges at 8 and 16, the Pokedex up to every species but Mew and
  Celebi); Crystal keeps no count of the rest.  With it: Red, the shinies
  met, the five counters with the achievements' own tiers, and every mark
  of RECORDS 2 the tiers don't already tell (another mod's marks too, with
  a plain figure).
- **Nora's number is contact 39**, after Gleaming Rivals' Kris (38).  With
  the phone full on the day of the sale she says so and gives it at the
  next talk with room.
- **The AGENDA's rows** on YOU: the upgrades Nora sells now (a count) and
  the garden's ripe plots.

Pull request 9 (the basement, part two):

- **The Day-Care's basement is the first's shape** (12 by 8 cells of
  Crystal's ground-floor tiles): its stairs up in the north-west corner
  (Crystal's block `$23`), where the first basement's stairs down (`$24`)
  open once DAY CARE is bought; a bookcase and Crystal's kitchen table with
  its stools (blocks `$08` `$09` over `$0c` `$0d`, as in New Bark); the lady (Crystal's granny) and the two Pokemon walking a
  cell each way.
- **The TM man (`SPRITE_SUPER_NERD`) stands behind the counter beside the
  clerk**, the Tutor Master below them in the middle of the floor (in
  Gleaming Moveset's tutor sprite, a scientist without it), the trainer
  (`SPRITE_COOLTRAINER_M`) to the east.
- **The TM counter's marts**: a TM sold anywhere counts from the badges of
  the first mart that sells it (Gleaming Moveset's TMs in the towns' marts
  included); every other one goes by the move's power (Gleaming's tiers).
- **The Tutor Master teaches Gleaming Moveset's five tutor moves**, each
  once the player holds its tutor's Johto badges (Gleaming opened each
  tutor move with a badge; the owner's ask, 2026-12-15), on Gleaming's
  menu (TUTOR MOVE, EGG MOVE, QUIT; a Pokemon, then what it can learn);
  Crystal's three tutor moves are TMs with that mod.
- **HYPER TRAIN is free** (the owner's pick): ONE STAT or ALL SIX to 31.
  Crystal has no Bottle Caps to spend.
- **EFFORT needs Gleaming UI** for its screen (the editor in the house's
  look); without it the trainer has no EFFORT row.

Pull request 12 (closing):

- **The Gleaming Debug tab** (House, on the Mods page): the house owned or
  for sale, a warp into the room, the upgrades one by one, one more pen
  visitor now, today's visitor (or nobody), and 1,000 steps for the
  Day-Care's pair.  Only with Gleaming Debug installed.
- **The 3D report** (Gmarc's Gen 2 Voxel Mod, 2D and 3D shots of the town,
  the room, both basements, the yard and Nora's desk, by the closing
  driver): all six stand and are walkable.  Cherrygrove's house, the
  basements' walls, bookcases, counter and table, and Nora's desk come out
  as Crystal's own.  Three things look plain or odd, all from pieces the
  voxel mod does not know, since it reads the tiles of Crystal's own
  tilesets: the garden's plots (tiles drawn in code) stand as pale slabs,
  the room's bed stands on its side as a box, and the DUMMY Sudowoodo lies
  flat on the floor.  Nothing breaks; fixing them is the voxel mod's side
  (or hints from this mod), left for later.
