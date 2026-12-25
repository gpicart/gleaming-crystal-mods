# Gleaming Crystal Mods

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Small standalone mods for the original Pokemon Crystal on gen1recomp, each one installable on its own. They bring features of [Gleaming Crystal](https://github.com/gpicart/gleaming-crystal) to the original game, one feature per mod. Seven [packs](#packs) install them by theme in one go.

Twenty-six of them also run on the original Pokemon Gold and Silver: Gleaming Natures, Gleaming EVs, Gleaming IVs, Gleaming Items, Gleaming Runs, Gleaming Abilities, Gleaming AI, Gleaming Scaling, Gleaming Difficulty, Gleaming Split, Gleaming Moveset, Gleaming Comforts, Gleaming Exp, Gleaming Shiny, Gleaming Unlocks and the eleven mods of Gleaming's look (Gleaming UI, Menus, Party, Box, Dex, DexNav, Pokegear, Battle, Card, Moments and Voxel) (see [Gold and Silver](#gold-and-silver)).

> **About AI.** I make these mods with the help of AI (Claude, by Anthropic), which writes most of the code under my direction. The design and every decision are mine. More in [Use of AI](#use-of-ai).

This is an unofficial project. It is not affiliated with BOIS CLUB GAMES, Nintendo, Creatures Inc. or GAME FREAK inc.

## Packs

Thirty-seven mods are a lot to pick one by one, so they also come in seven **packs**. A pack is a mod with no code of its own: it asks for its members, and gen1recomp's launcher downloads them from this repository's latest Release. Every member stays its own mod, switched on and off, updated and removed on its own. Packs stack: install as many as you want, since no mod is in two of them. Each mod's index entry is tagged with its pack (`pack-look`, `pack-modern`...), so searching the tag lists the pack and its members.

| Pack | Members | Games |
| --- | --- | --- |
| [Modern UI Pack](mods/gleaming_pack_look/README.md) (`gleaming_pack_look`) | Gleaming UI, Menus, Party, Box, Dex, Pokegear, Battle, Card, Moments and Voxel: Gleaming Crystal's look. | Gold, Silver, Crystal |
| [Modern Battle Mechanics Pack](mods/gleaming_pack_modern/README.md) (`gleaming_pack_modern`) | Gleaming Split, Moveset, Abilities, Natures, EVs, IVs and Items: battles as in the later games. | Gold, Silver, Crystal |
| [Hard Mode Pack](mods/gleaming_pack_challenge/README.md) (`gleaming_pack_challenge`) | Gleaming AI, Difficulty, Scaling and Runs (and EVs, which Difficulty needs): a harder game, and run rules picked at NEW GAME. | Gold, Silver, Crystal |
| [Quality of Life Pack](mods/gleaming_pack_comforts/README.md) (`gleaming_pack_comforts`) | Gleaming Comforts and Exp: a smoother game. | Gold, Silver, Crystal |
| [Living World Pack](mods/gleaming_pack_world/README.md) (`gleaming_pack_world`) | Gleaming Clock, Agenda, Daily, Rockets, Rivals and House (and UI, which Agenda needs): a world that goes on without you. | Crystal |
| [Postgame Content Pack](mods/gleaming_pack_postgame/README.md) (`gleaming_pack_postgame`) | Gleaming Frontier, Rematch and Records: more to do after the story. | Crystal |
| [Shiny & Pokedex Hunting Pack](mods/gleaming_pack_collector/README.md) (`gleaming_pack_collector`) | Gleaming DexNav, Shiny, Wild and Celebi (and UI, which DexNav needs): for filling the Pokedex. | Crystal |

Gleaming Unlocks is in no pack, on purpose: it hides information the other mods show, and a pack would hide it from players who never asked for that.

Installing a pack:

- **By hand:** download `<pack id>-<version>.zip` from the [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and drop it on gen1recomp's launcher. The launcher opens its Dependency Resolver with every member; press **Pull All Available** and keep the window open until the downloads finish.
- **From the mod index:** install the pack, then open its actions in the mod manager and press **Check dependencies**, then **Pull All Available**. gen1recomp 0.4.7 does not open that window by itself after an install from the index.
- If a member is still missing afterwards, press **Check dependencies** again: the launcher lists what is left.

Removing a pack leaves its members installed. Switching a member off is fine: the launcher marks the pack as needing it, and the pack does nothing either way. The plan is [docs/dev/packs-plan.md](docs/dev/packs-plan.md).

Two **cartridges** set up a whole Crystal game in one click, each in its own save folder (a game started with the mods one by one does not carry over):

- **Gleaming Complete** (`gleaming_complete-<version>.g1rcart`): every Gleaming mod, Gleaming Unlocks included.
- **Gleaming Hard** (`gleaming_hard-<version>.g1rcart`): the Modern UI, Modern Battle Mechanics and Hard Mode packs' mods, with DIFFICULTY on HARD.

Both are open cartridges: the options you change are kept, and other mods you have installed run beside them. Download the `.g1rcart` from the [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest), or install it from the mod index; the launcher downloads every mod it pins. More in [carts/README.md](carts/README.md).

## The mods

| Mod | What it does | Status |
| --- | --- | --- |
| [Gleaming Split](mods/gleaming_split/README.md) (`gleaming_split`) | Every move is physical or special by itself, not by its type, as in the later games. | 1.0.0 ([plan](docs/dev/split-plan.md), [Gold and Silver](docs/dev/gold-silver-ai-plan.md)) |
| [Gleaming Moveset](mods/gleaming_moveset/README.md) (`gleaming_moveset`) | Gleaming Crystal's movesets, 94 newer moves, the Fairy type, 55 new TMs and five tutors. Needs Gleaming Split. | 1.0.0 ([plan](docs/dev/moveset-plan.md), [Gold and Silver](docs/dev/gold-silver-ai-plan.md)) |
| [Gleaming Scaling](mods/gleaming_scaling/README.md) (`gleaming_scaling`) | Trainers' and, if you want, wild Pokemon rise to your team's level, evolving on the way; a raised boss's potions go up with it. | 1.0.0 ([plan](docs/dev/ai-scaling-difficulty-plan.md), [Gold and Silver](docs/dev/gold-silver-ai-plan.md)) |
| [Gleaming AI](mods/gleaming_ai/README.md) (`gleaming_ai`) | A trainer AI that plays better. The TRAINER AI option picks the game's own (CRYSTAL, or ORIGINAL on Gold and Silver), IMPROVED or SHARP. | 1.0.0 ([plan](docs/dev/ai-scaling-difficulty-plan.md), [Gold and Silver](docs/dev/gold-silver-ai-plan.md)) |
| [Gleaming EVs](mods/gleaming_evs/README.md) (`gleaming_evs`) | Modern EVs: 252 a stat and 510 in all, Special Attack and Special Defense apart. On its own it makes your team weaker than Crystal's: it is meant for a harder game. | 1.0.0 ([plan](docs/dev/evs-plan.md)) |
| [Gleaming IVs](mods/gleaming_ivs/README.md) (`gleaming_ivs`) | Modern IVs: six individual values from 0 to 31 in place of the four DVs, HP and Special Defense with their own; shininess, gender and Unown's letter decided apart from them. | 1.0.0 ([plan](docs/dev/ivs-plan.md)) |
| [Gleaming Natures](mods/gleaming_natures/README.md) (`gleaming_natures`) | The modern games' 25 natures: each Pokemon raises one stat by a tenth and lowers another; Goldenrod's mint tea, the Everstone, Synchronize, and natures for the trainers on HARD and ULTRA and for Cap, Laser and Kris. | 1.0.0 ([plan](docs/dev/natures-plan.md)) |
| [Gleaming Items](mods/gleaming_items/README.md) (`gleaming_items`) | The modern battle items: Muscle Band, Wise Glasses, Expert Belt, Life Orb, the Choice items, Eviolite, Assault Vest, Focus Sash, Rocky Helmet and Shell Bell, with Gleaming Crystal's numbers. | 1.0.0 ([plan](docs/dev/items-plan.md)) |
| [Gleaming Abilities](mods/gleaming_abilities/README.md) (`gleaming_abilities`) | The later games' abilities: each of the 251 Pokemon gets its abilities, hidden ones included, and every one of them works in battle as in the newest games (Pickup and Honey Gather, which act outside battle, do nothing yet). An ABILITY page on the summary, the battle's line, hidden abilities one time in twenty, ABILITY CAP and ABILITYPATCH in the marts, trainers with mixed abilities, and the bosses' own abilities with Gleaming Difficulty. | 1.0.0 ([plan](docs/dev/abilities-plan.md)) |
| [Gleaming Difficulty](mods/gleaming_difficulty/README.md) (`gleaming_difficulty`) | HARD and ULTRA: trained bosses and the SHARP trainer AI. Needs Gleaming AI and Gleaming EVs. | 1.0.0 ([plan](docs/dev/ai-scaling-difficulty-plan.md), [Gold and Silver](docs/dev/gold-silver-ai-plan.md)) |
| [Gleaming Exp](mods/gleaming_exp/README.md) (`gleaming_exp`) | How fast your team grows: EXP RATE 100%, 75%, 50% or 25%; EXP SHARE for the whole party; a LEVEL CAP at the next leader's strongest Pokemon; Gleaming's Exp. Candies in a CANDY JAR, sold by the candy man in Goldenrod's Underground. | 1.0.0 ([plan](docs/dev/options-plan.md), [candies](docs/dev/candy-plan.md)) |
| [Gleaming Shiny](mods/gleaming_shiny/README.md) (`gleaming_shiny`) | The SHINY ODDS option: shiny Pokemon from Crystal's 1 in 8192 to always (1/512 by default), wild Pokemon, gifts and Eggs, with Crystal's shiny DVs. SHINY TRAINERS: some trainers carry a shiny Pokemon, looks only. | 1.0.0 ([plan](docs/dev/options-plan.md)) |
| [Gleaming Comforts](mods/gleaming_comforts/README.md) (`gleaming_comforts`) | Small comforts, one OPTIONS row each: another Repel when one wears off, a one-press nurse, the map's music on the bike and the water, SELECT for the last item in battle, page jumps in the marts and the item PC, instant text, effectiveness marks and stat tags in battle, each ball's catch chance, a mark for who can evolve, forgotten moves relearned from the party menu, autosaves apart from your save, a retry after losing to a boss, gifts to the PC with a full party, running, field moves from the machines in the bag, TMs that are never used up, a stone clerk in Goldenrod Dept. Store 4F, a CASUAL mode with double prize money. | 1.0.0 ([plan](docs/dev/options-plan.md)) |
| [Gleaming UI](mods/gleaming_ui/README.md) (`gleaming_ui`) | Gleaming Crystal's look, the base: every box as a white card with rounded corners (FRAME GLEAMING or CRYSTAL), who speaks on a tab over the dialogue box, a highlighted YES/NO, and the pieces the other Gleaming UI mods draw with. | 1.0.0 ([plan](docs/dev/ui-plan.md)) |
| [Gleaming Battle](mods/gleaming_battle/README.md) (`gleaming_battle`) | Gleaming Crystal's battle HUD, in Gmarc's Gen 2 Voxel Mod's 3D battle and on the flat screen: a card for each Pokemon, the move box, the weather and its animation each turn, an INFO panel on START, the menu as coloured buttons, the level-up box with the gains (BATTLE HUD GLEAMING or CRYSTAL). Needs Gleaming UI. | 1.0.0 ([plan](docs/dev/ui-plan.md)) |
| [Gleaming Voxel](mods/gleaming_voxel/README.md) (`gleaming_voxel`) | Fixes for Gmarc's Gen 2 Voxel Mod: the 3 key, the labs' bookcases, Fly, hidden people, seats and gate doors in 3D; in 3D battles move effects in front of the cards, whole-screen effects on the whole picture (BATTLE FX), Surf's water, Black/White sprites sharp at true size, the arena on level ground. Also CUT's animation, in 2D too. | 1.0.0 ([plan](docs/dev/voxel-anims-plan.md)) |
| [Gleaming Menus](mods/gleaming_menus/README.md) (`gleaming_menus`) | Gleaming Crystal's menus: START as a phone with an icon for each row (START MENU PHONE or LIST), the bag as cards or a grid with a drawing for each item (BAG GLEAMING or CRYSTAL), no pocket ever full, a Held items pocket and a sort menu, the marts as cards with a how-many panel (MART), OPTIONS as Gleaming's list with every mod's rows on pages (OPTIONS), saving and the title menu with your file's card (FILE CARD), the PC's screens, the Bank of Mom, the elevator and the Day-Care in the bag's look (PC). Needs Gleaming UI. | 1.0.0 ([plan](docs/dev/ui-plan.md)) |
| [Gleaming Pokegear](mods/gleaming_pokegear/README.md) (`gleaming_pokegear`) | Gleaming Crystal's Pokegear as an app: a clock home with the sky of the time of day and a dock for the map, the phone and the radio, a title bar in place of the icon strip, the phone list with sprites, marks and a card per number, a map with a free cursor and a drawing of its own, a radio dial that jumps from station to station, Chill and Battle Channel (POKEGEAR, MAP GLEAMING or CRYSTAL). Needs Gleaming UI. | 1.0.0 ([plan](docs/dev/ui-plan.md)) |
| [Gleaming Party](mods/gleaming_party/README.md) (`gleaming_party`) | Gleaming Crystal's party menu: a row per Pokemon with its icon, HP bar and status badge, and a card for the picked one (PARTY MENU GLEAMING or CRYSTAL); a summary with Info, Stats and Moves tabs, DVs, Hidden Power, stat experience or EVs and each move's category, and the move lists in the same look (SUMMARY). Needs Gleaming UI. | 1.0.0 ([plan](docs/dev/ui-plan.md)) |
| [Gleaming DexNav](mods/gleaming_dexnav/README.md) (`gleaming_dexnav`) | Gleaming Crystal's DexNav: what lives where you stand, by way of meeting it (the grass or the cave by time of day, the water, each rod, Headbutt, Rock Smash), a card per species, a call for a battle with it (DEXNAV CALL) and a chain that makes the next one better (DEXNAV CHAIN). Needs Gleaming UI. | 1.0.0 ([plan](docs/dev/dex-dexnav-box-plan.md)) |
| [Gleaming Dex](mods/gleaming_dex/README.md) (`gleaming_dex`) | Gleaming Crystal's Pokedex: the list as rows with Crystal's icon, the number, the name and a ball once caught, and a card for the picked species; the entry with tabs, Info, Stats, Bio, Moves and Area; the option, search and Unown screens (POKEDEX GLEAMING or CRYSTAL); START on a summary opens the species' entry, and a new entry opens after evolving. Needs Gleaming UI. | 1.0.0 ([plan](docs/dev/dex-dexnav-box-plan.md), [helpers](docs/dev/helpers-plan.md)) |
| [Gleaming Box](mods/gleaming_box/README.md) (`gleaming_box`) | Gleaming Crystal's PC boxes: the box as a grid with your party under it and a card for the picked Pokemon; pick a Pokemon up and put it down anywhere (PC BOXES GLEAMING or CRYSTAL). Crystal's fourteen boxes stay. Needs Gleaming UI. | 1.0.0 ([plan](docs/dev/dex-dexnav-box-plan.md)) |
| [Gleaming Card](mods/gleaming_card/README.md) (`gleaming_card`) | Gleaming Crystal's trainer card: a licence with your picture, four rank stars and a band in the rank's colour, and the Badges card with Kanto's badges drawn (TRAINER CARD GLEAMING or CRYSTAL). Needs Gleaming UI; Gleaming Records adds its Records and Stats. | 1.0.0 ([plan](docs/dev/card-plan.md)) |
| [Gleaming Moments](mods/gleaming_moments/README.md) (`gleaming_moments`) | Gleaming Crystal's story moments: an evolution and an egg hatching play Crystal's animation on a stage under a bar and close on a card of the new Pokemon (MOMENTS GLEAMING or CRYSTAL). Needs Gleaming UI; Gleaming Abilities, Natures and IVs add their lines to the cards. | 1.0.0 ([plan](docs/dev/screens-rest-plan.md)) |
| [Gleaming Daily](mods/gleaming_daily/README.md) (`gleaming_daily`) | Things that change every day, decided by the day and your trainer ID: an outbreak, the weather, an alpha Pokemon, a wandering trainer, the Champion's challenger, missions, an Underground market and a daily gift, each with its own ON/OFF row. | 1.0.0 ([plan](docs/dev/events-plan.md)) |
| [Gleaming Records](mods/gleaming_records/README.md) (`gleaming_records`) | Gleaming Crystal's records: counters of trainers beaten, wild Pokemon knocked out, catches, Eggs hatched, shinies met and steps, and marks such as the Hall of Fame or Red, on two RECORDS pages of the trainer card; achievements that pay Crystal's items; a COMPLETION page; rows on the AGENDA. | 1.0.0 ([plan](docs/dev/events-plan.md)) |
| [Gleaming Clock](mods/gleaming_clock/README.md) (`gleaming_clock`) | The game's own clock: a game day every 72 real minutes (DAY LENGTH 24 MIN, 72 MIN, 3 H or PC CLOCK), kept in the save, running only while you play. | 1.0.0 ([plan](docs/dev/events-plan.md)) |
| [Gleaming Agenda](mods/gleaming_agenda/README.md) (`gleaming_agenda`) | Gleaming Crystal's AGENDA: what is on today and this week in Crystal's world (the contest, the weekday siblings, the swarms, the Lucky Number, the phone's rematches...), a GUIDE, a news station and a registry the other events mods add to. Needs Gleaming UI. | 1.0.0 ([plan](docs/dev/events-plan.md)) |
| [Gleaming Rematch](mods/gleaming_rematch/README.md) (`gleaming_rematch`) | REMATCH: a trainer you have beaten asks "Battle again?" and fights you again with the same team (raised to your level with Gleaming Scaling). After Red, the sixteen gym leaders fight again once a day with new teams. | 1.0.0 ([plan](docs/dev/events-plan.md)) |
| [Gleaming Rockets](mods/gleaming_rockets/README.md) (`gleaming_rockets`) | Team Rocket comes back: once the Radio Tower is free, a squad of three grunts and an executive holds one place for three days, then another, until you drive them out for a prize (ROCKET HEISTS); the story's Rocket battles get new teams with the 251 (ROCKET TEAMS). | 1.0.0 ([plan](docs/dev/events-plan.md)) |
| [Gleaming Rivals](mods/gleaming_rivals/README.md) (`gleaming_rivals`) | Rivals beside Silver. Kris, the protagonist you did not choose: an optimistic rival next door with an undeletable number, who cheers you on as your badges grow; and Gleaming Crystal's Cap and Laser, with their eleven battles on the way. | 1.0.0 ([plan](docs/dev/rivals-plan.md)) |
| [Gleaming Frontier](mods/gleaming_frontier/README.md) (`gleaming_frontier`) | Trial Isle, from Olivine's port after the fourth badge: a tower of ten floors with bosses and a prize, the Battle Hall and the Battle Arcade. Battle Points won there and in Crystal's Battle Tower, spent in a BP shop on training items (MACHO BRACE, the Power items) and what money cannot easily buy. | 1.0.0 ([plan](docs/dev/frontier-plan.md)) |
| [Gleaming House](mods/gleaming_house/README.md) (`gleaming_house`) | A house of your own in Cherrygrove City, with a fenced yard behind it: bought in Goldenrod, laid out by you, with a garden, a pen, visitors and a basement of services. | 1.0.0 ([plan](docs/dev/house-plan.md)) |
| [Gleaming Celebi](mods/gleaming_celebi/README.md) (`gleaming_celebi`) | Celebi's event: after the Hall of Fame, Goldenrod's Pokemon Center gives the GS Ball and Crystal's own event runs, Kurt and the Ilex Forest shrine, where Celebi comes down (CELEBI EVENT). With Celebi leading, the shrine sends you three years back to Route 22 and a cave under Tohjo Falls to battle Giovanni. Not with Gmarc's Celebi Time Travel. | 1.0.0 ([plan](docs/dev/celebi-plan.md)) |
| [Gleaming Wild](mods/gleaming_wild/README.md) (`gleaming_wild`) | Gold's and Silver's wild Pokemon on Crystal's maps: every encounter in the grass, a cave or the water rolls Crystal's, Gold's or Silver's table (WILD MIXED or CRYSTAL), so Mareep, Flaaffy, Mankey, Primeape, Vulpix, Girafarig and Beedrill can be caught; each Ruins of Alph puzzle solved gives its fossil (Kabuto, Omanyte, Aerodactyl). | 1.0.0 ([plan](docs/dev/wild-plan.md)) |
| [Gleaming Runs](mods/gleaming_runs/README.md) (`gleaming_runs`) | Gleaming Crystal's run rules, picked at NEW GAME on a "Run rules" screen and kept with the save: a Nuzlocke, a challenge (Monotype, Solo, No Items, Hardcore, Inverse), a randomizer with a seed and ANY STARTER. | 1.0.0 ([plan](docs/dev/runs-plan.md)) |
| [Gleaming Unlocks](mods/gleaming_unlocks/README.md) (`gleaming_unlocks`) | Gleaming Crystal's info key items: the leaders and Prof. Elm hand out eight keys along the story, each opening what the other Gleaming mods keep back until then (IVs and EVs, Hidden Power's type, evolutions and moves in the Pokedex, RELEARN, DexNav calls and chains), and the TM RADAR lists every missing TM and where to get it (INFO STORY or ALL). Needs no other mod; the radar's screen needs Gleaming UI. | 1.0.0 ([plan](docs/dev/helpers-plan.md)) |
| [Gleaming Debug](mods/gleaming_debug/README.md) (`gleaming_debug`) | A debug menu to test the other mods by hand. Development only, not in a Release. | in progress ([plan](docs/dev/debug-plan.md)) |

Each mod is its own entry in the mod index and its own zip in a Release (`<id>-<version>.zip`), and so is each pack. All the mods and packs here share one version number.

## Installing

From gen1recomp's mod manager, or by hand: download `<id>-<version>.zip` from the [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder, so that `mods/<id>/manifest.json` exists. Each mod needs your own Pokemon Crystal ROM, imported by gen1recomp as usual; the ones that also run on Gold and Silver take your own Gold or Silver ROM just the same.

## Gold and Silver

Twenty-six mods run on Pokemon Gold and Silver as well as Crystal:

- [Gleaming Natures](mods/gleaming_natures/README.md), [Gleaming EVs](mods/gleaming_evs/README.md), [Gleaming IVs](mods/gleaming_ivs/README.md) and [Gleaming Abilities](mods/gleaming_abilities/README.md) ([plan](docs/dev/gold-silver-plan.md)): the same stats, summary pages, items in the same department stores, the mint tea lady and the Hyper Trainer in the same places. Without Gleaming Frontier, which is always so in Gold and Silver, Goldenrod Game Corner offers a BOTTLE CAP for 2500 coins.
- [Gleaming AI](mods/gleaming_ai/README.md), [Gleaming Scaling](mods/gleaming_scaling/README.md), [Gleaming Difficulty](mods/gleaming_difficulty/README.md), [Gleaming Split](mods/gleaming_split/README.md) and [Gleaming Moveset](mods/gleaming_moveset/README.md) ([plan](docs/dev/gold-silver-ai-plan.md)): TRAINER AI calls the game's own AI ORIGINAL there; Gold's and Silver's bosses have Crystal's teams, so Gleaming Difficulty's written teams fit them, and keep their Crystal moves (Flamethrower, Thunderbolt and Ice Beam are Gleaming Moveset's TMs there).
- [Gleaming Items](mods/gleaming_items/README.md): the same twelve held items, in the same marts on HARD and ULTRA.
- [Gleaming Runs](mods/gleaming_runs/README.md): the same run rules at NEW GAME, and the same seed gives the same randomizer swaps in the three games.
- The ten mods of Gleaming's look ([Gleaming UI](mods/gleaming_ui/README.md), [Menus](mods/gleaming_menus/README.md), [Party](mods/gleaming_party/README.md), [Box](mods/gleaming_box/README.md), [Dex](mods/gleaming_dex/README.md), [DexNav](mods/gleaming_dexnav/README.md), [Pokegear](mods/gleaming_pokegear/README.md), [Battle](mods/gleaming_battle/README.md), [Card](mods/gleaming_card/README.md) and [Moments](mods/gleaming_moments/README.md)): the same screens, reading the game's own texts, maps and Pokemon from its ROM; each choice that keeps the game's own screen reads ORIGINAL there instead of CRYSTAL.
- [Gleaming Voxel](mods/gleaming_voxel/README.md): every fix for Gmarc's Gen 2 Voxel Mod and CUT's animation, the same in the three games.
- [Gleaming Comforts](mods/gleaming_comforts/README.md), [Gleaming Exp](mods/gleaming_exp/README.md) and [Gleaming Shiny](mods/gleaming_shiny/README.md): every row the same, with the game's own nurse, Headbutt man, gifts and leaders, and the candy man in Goldenrod's Underground; SHINY ODDS' first value reads ORIGINAL there instead of CRYSTAL. Crystal's Odd Egg is not in Gold and Silver.
- [Gleaming Unlocks](mods/gleaming_unlocks/README.md): the same seven leaders and Prof. Elm hand over the same eight keys after the same TMs, and the TM RADAR reads the game's own places. Without it, the DexNav's call and chain, the IVs and EVs and the rest are open from the start, as before.

gen1recomp runs the three games on the same Gen 2 code, so these work there as in Crystal. What they do with a Crystal-only mod (Gleaming Rivals, Gleaming House, Gleaming Frontier, Gleaming Debug...) is Crystal's only.

Every other mod here is for Crystal only: gen1recomp's loader leaves it out on Gold and Silver. Of the [packs](#packs), Modern UI, Modern Battle Mechanics, Hard Mode and Quality of Life run on Gold and Silver too; the other three are for Crystal only (on Gold and Silver, install Gleaming DexNav and Gleaming Shiny by hand).

## Use of AI

I build these mods with Claude (Anthropic) as a coding assistant. The design, the testing and every decision are mine; the commits and pull requests that Claude wrote carry a `Co-Authored-By: Claude` line.

This covers only this project's own work: the mods' code, their tests, their tools and their docs. The work this project builds on is its authors' own and is not part of it: Pokemon Crystal, pokecrystal by pret, gen1recomp by BOIS CLUB GAMES, LLC, and the other third-party work it uses. Problems found here are this project's, not theirs.

## License

The mods run inside gen1recomp and hook into its code, so they are works based on gen1recomp and are licensed the same way: **GPLv3 with gen1recomp's Additional Terms** (Section 7). See [LICENSE.md](LICENSE.md). The terms are gen1recomp's, unchanged, with my copyright line added above BOIS CLUB GAMES'.

In short (the license file is what counts):

- You may use, change and share these mods, and use parts of them in other projects, as long as what you share stays under GPLv3 with the same Additional Terms, with its source.
- Anything based on them must keep the license and the copyright notices, and must credit gen1recomp visibly in its README and in-app credits, with the line: "Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp)".
- The license gives no right to the names or logos of BOIS CLUB GAMES, LLC.

### What the license does not cover

The license covers only this project's own code, tests, tools and documents. It does not cover the following, and this repository includes none of it but the drawings named below:

- **Pokemon Crystal**: its code, names, text, graphics, music and data. Pokemon and all related names and content are the property of Nintendo, Creatures Inc. and GAME FREAK inc. The player supplies a ROM they own, and gen1recomp imports it on their computer. Facts about the games that the mods use (such as which later games' category a move has) are written here by hand, never read out of a ROM.
- **Polished Crystal** by Rangi42 and its contributors, which [Gleaming Crystal](https://github.com/gpicart/gleaming-crystal) is based on. Some teams, tutor lists and item numbers here follow it.
- **Drawings that are not mine**, kept in the code as rows of pixels. They stay their owners', and the license gives no right to them:
  - the sprite of Nora and the house advisor in Gleaming House (`mods/gleaming_house/src/LadySprite.lua`) is Polished Crystal's Lady;
  - the five Exp. Candy icons in Gleaming Exp (`mods/gleaming_exp/src/JarScreen.lua`) and Gleaming Menus (`EXP_CANDY_*` in `mods/gleaming_menus/src/ItemArt.lua`) are traced from the official ones, which are the property of Nintendo, Creatures Inc. and GAME FREAK inc.
- **gen1recomp** itself, which is not in this repository and keeps its own license, including its proprietary Launcher.
- **Other mods** these can work beside: their files are never copied here.

## For developers

- `mods/<id>/`: one folder per mod, with its manifest, code, README and tests.
- `tools/`: `upstream.sh` (checks out the pinned gen1recomp in `.upstream/`), `public_check.sh` and `identity_check.sh` (the checks every pull request runs), `release.sh` (the Release zips; [docs/dev/releasing.md](docs/dev/releasing.md)), `driver.sh` (runs a mod's game driver on the real game with your own ROM: Crystal, or Gold or Silver with `VERSION`), `ai_report.sh` (the trainer AI simulator: every trainer of the game against a stock team, [docs/dev/ai-baseline.md](docs/dev/ai-baseline.md)).
- `scripts/test.sh`: runs every mod's tests on LuaJIT, after `tools/upstream.sh`.
- [CONTRIBUTING.md](CONTRIBUTING.md): the rules a pull request follows and the checks to run before one.
- `docs/dev/`: plans and engineering notes.

gen1recomp itself is not in this repository. The mods are pinned to its release v0.4.7 (commit `b4bb287`) for tests, and `tools/upstream.sh` checks out that commit unchanged. Newer releases are accepted too, with no upper bound.
