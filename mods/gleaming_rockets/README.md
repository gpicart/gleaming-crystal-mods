# Gleaming Rockets

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Team Rocket comes back to the original Pokemon Crystal. Once the Radio Tower is free, a squad holds one place for three days, then moves on to another, until you drive them out.

Part of the [Living World Pack](../gleaming_pack_world/README.md).

## What it does

- **Where.** Five places in Johto: the Slowpoke Well, Goldenrod's Underground, the hideout under Mahogany's shop, the Radio Tower and Union Cave. After the Hall of Fame, three in Kanto: the Power Plant, the Celadon Game Corner and Mt. Moon. A place whose story is not done yet is never taken: the Slowpoke Well waits for the Slowpoke Well's Rockets to be beaten, the hideout for the hideout to be cleared, the Power Plant for Kanto's power to be back.
- **When.** Nothing before the Radio Tower is free. Then Team Rocket holds a place for three days and moves on; it never holds the same place twice in a row. Which place comes from the day and your trainer ID: reloading never changes it, and another player sees other places.
- **The day.** With Gleaming Clock installed, a day is its day. Without it, a day is your computer's date.
- **The squad.** Three grunts, then an executive. Each grunt stands watch where you cannot walk past without being seen, fights you, says a parting line and leaves. The executive waits at the back and will not fight until the three grunts are down; then they step up. Beating the executive drives the squad out for the rest of its three days. A squad whose days end while you are in its place stays until you leave.
- **The Radio Tower** is taken whole: a grunt on the landing of each staircase up (1F, 2F and 3F's to the studio), the executive in the studio on 5F. In the Power Plant, the Celadon Game Corner and Mt. Moon the squad holds the way through, the executive by the manager, at the end of the back row and beside the ladder down to Mt. Moon Square.
- **The people.** While a squad holds the Radio Tower, the Power Plant or the Game Corner, its people say a frightened line instead of their own, so what they run is closed until the squad is gone: the Lucky Number, the Radio Card quiz, Buena's show and her prize counter, Oak's show, the coin counter and the prize desk. Once the executive falls, the receptionist and the director (the manager, the coin clerk) thank you for the rest of the three days.
- **The song.** Team Rocket's theme plays in the place while the squad is there; the place's own song comes back once they are gone.
- **The teams.** Written for the mod with Crystal's own Pokemon and moves, each Pokemon holding an item: Raticate, Golbat and Crobat, Weezing, Arbok, Muk, Houndoom, Murkrow, Hypno, Haunter and Sneasel lines, never the same line twice in a team. Grunts bring two Pokemon (three from 12 badges) two levels below your highest; the executive four (five from 12 badges, six from 16) one level below, with an ace one level above. The grunts are Crystal's ROCKET GRUNT (a man or a woman), the executive one of Crystal's own EXECUTIVE rows: Proton, Petrel, Ariana and Archer in turn, squad after squad, each with an ace of their own line (Proton a Zubat's, Petrel a Koffing's, Ariana an Ekans's, Archer a Houndour's; with EXECUTIVES CRYSTAL the nameless executive of Crystal and a random ace). With Gleaming Difficulty on HARD or ULTRA the executive brings a trained team like the story's bosses, and with Gleaming Abilities every Pokemon has its ability.
- **The story's Rocket teams** (ROCKET TEAMS GLEAMING). Every Rocket battle of Crystal's story gets a team written again with the 251: the same number of Pokemon at the same levels, each place with its own kind of team, and the old Rattata, Zubat, Ekans, Koffing and Grimer about a third of it. The Slowpoke Well has the cave's Spinarak and Gastly and a Houndour; the Mahogany hideout bugs, poison and the lake's Qwilfish; the Underground thieves' Pokemon (Meowth, Sneasel, Drowzee); the Radio Tower the electric ones (Magnemite, Voltorb, Elekid, Mareep's line) and Gastly's line; Route 24's grunt a Hypno. The executives bring written moves (the Radio Tower's director's office: Haunter, Magneton, Houndoom). A grunt's Pokemon know what the species knows at that level, as Crystal's grunts do. With Gleaming Difficulty on HARD or ULTRA the executives bring a trained set of the new team (items, EVs, its moves), and the grunts are trained as any trainer; Gleaming Scaling raises them as any trainer. CRYSTAL gives back Crystal's own teams.
- **The executives' names** (EXECUTIVES NAMES). Crystal's four Rocket executives are Archer, Ariana, Proton and Petrel, as in the later games: the battle says "EXECUTIVE ARCHER wants to battle!", and each has a portrait of their own, Crystal's executive picture (read from your ROM) with their hair colour, Archer's and Ariana's suits light. On the map each walks in Crystal's Rocket sprite with the cap and hair in that colour (Archer teal, Proton green, Petrel purple, Ariana red), in the story and the heists. Ariana fights you beside Lance in the hideout and on the Radio Tower's 5F, Petrel guards Giovanni's office in the hideout and plays the tower's fake director, Proton holds the 4F and Archer is the tower's boss. With Gleaming UI their scenes' lines carry their name on the speaker tab. CRYSTAL keeps them nameless.
- **The AGENDA.** With Gleaming Agenda installed, the Today page has a Team Rocket row with the place and the days left (A opens the Pokegear's map there, where the place has a rocket mark), and a tick once you drive them out. The news station warns about them (naming the executive), the GUIDE has a Team Rocket entry, and the neighbour calls you once, the first time Team Rocket comes back.
- **The prize.** The executive pays as Crystal's executives do and hands over an item: a Nugget, a PP Up, three Rare Candies, two Max Revives, a Max Elixer, two Big Pearls or Leftovers. One squad in ten carries a Master Ball. In the Game Corner the executive also gives back 3000 coins.

## Options

Under START > MODS > Gleaming Rockets:

- **ROCKET HEISTS** (ON by default): OFF and Team Rocket never comes back.
- **ROCKET TEAMS** (GLEAMING by default): the story's Rocket battles with the teams written again; CRYSTAL for Crystal's own. Read when each battle starts.
- **EXECUTIVES** (NAMES by default): Archer, Ariana, Proton and Petrel by name, portrait and map sprite colour, in the story and the heists; CRYSTAL for Crystal's nameless ROCKET EXECUTIVE. Read when each battle starts.

## For other mods

`mod.find("gleaming_rockets").exports`:

- `today()`: the heist now, or nil (OFF, before the Radio Tower is free, no save loaded): `{ period, place, daysLeft, record, carried, done }`, where `place` is a row of `Places.LIST` (`id`, `name`, `maps`).
- `beat(slot)`: slot 1 to 3 (a grunt) or 4 (the executive) beaten; true when it counted.
- `on()`: whether ROCKET HEISTS is ON.
- `Places`, `Rotation`, `Day`, `Squad`, `Install`: the modules behind them.
- `sync()`: puts the heist now on the maps (flags, squad, teams, song).
- `gleamingTeams()`: whether ROCKET TEAMS is GLEAMING; `Story`: the written teams (`Story.rows(memberId)`, `Story.hard(memberId)`).
- `named()`: whether EXECUTIVES is NAMES; `Executives`: who is who (`Executives.STORY`, `Executives.PEOPLE`, `Executives.SIGNATURE`); `Sprites`: the map sprites (`Sprites.name(person)`, `Sprites.PALETTE_ID`).
- `force(placeId)`: the heist of this period at `placeId` from now on (for the debug menu and the drivers).

## Debug

With Gleaming Debug installed (a development tool), the Mods page has a Rockets card under the options: **Heist now** (the place and the days left), **Squad** (`g` a grunt standing, `G` beaten, `e`/`E` the executive), **Prize** (this period's), **Move heist** (a list of the places), **Fresh squad** (the four standing again), **Fight a member** (a test battle that marks nothing; the executive by name), **Story teams** (ROCKET TEAMS) and **Executives** (EXECUTIVES).

## Tests

`scripts/test.sh mods/gleaming_rockets/tests/rotation_test.lua`, `squads_test.lua`, `story_test.lua`, `executives_test.lua`, `sprites_test.lua` and `closing_test.lua` (no ROM; with `CRYSTAL_DATA` the story test also checks the rows against Crystal's and every executive's move with Gleaming Difficulty's legality rules). The game drivers: `CRYSTAL_ROM=<your ROM> DRIVER_MODS="gleaming_debug gleaming_rockets" tools/driver.sh mods/gleaming_rockets/tests/drivers/rotation.lua` (`squads.lua`: every Johto post on Crystal's own maps, then the four battles in the Slowpoke Well; `takeover.lua`: the Radio Tower's and Kanto's posts and people, then the tower taken back floor by floor; `story.lua`, with `DRIVER_MODS="gleaming_ai gleaming_evs gleaming_abilities gleaming_difficulty gleaming_rockets"`: the story's teams on CRYSTAL, GLEAMING and Gleaming Difficulty's HARD; `closing.lua`, with `DRIVER_MODS="gleaming_ui gleaming_pokegear gleaming_agenda gleaming_debug gleaming_rockets"`: the AGENDA's row, mark, news and call, the map, and the debug tab; `executives.lua`, with `DRIVER_MODS="gleaming_ui gleaming_rockets"`: the six story executives' names and portraits, a heist's executive and its ace, CRYSTAL, and the fake director's line on the speaker tab; `executive_sprites.lua`, with `DRIVER_MODS="gleaming_rockets"`: the five story executives and a heist's in their own sprites on Crystal's maps, and CRYSTAL's back).

## Installing

From gen1recomp's mod manager, or download `gleaming_rockets-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository: Gleaming Clock (the days), Gleaming Scaling, Gleaming Difficulty and Gleaming Abilities (the teams), Gleaming Agenda (the AGENDA's entries), Gleaming Debug (its tab).
- It adds its own objects and scripts to the places' maps and swaps the scripts of the people there while a squad holds the place; another mod that changes the same maps' objects may clash with it.
- ROCKET TEAMS writes the story's Rocket teams on the `trainer.party` hook before any other mod's (priority -10); a mod that changes the number of Pokemon in those rows first makes it leave that team as Crystal's. It uses the engine's `Mon.new` (permission `engine_internals`).
- EXECUTIVES renames Crystal's EXECUTIVEM and EXECUTIVEF classes (EXECUTIVE) and their rows, wraps the engine's `Trainers.lookup` so a change counts at once, sets the class's `pic` for each executive battle on the `trainer.party` hook, and makes the portraits with `Assets.compose` from your ROM's pictures (nothing of the ROM is in the mod). The map sprites are four new `sprites` records made the same way from Crystal's Rocket sprites, on four new object palettes (ids 9 to 12), and the executives' map objects point at them; another mod changing those objects' sprites wins or loses by load order.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/events-plan.md](../../docs/dev/events-plan.md), [docs/dev/rocket-executives-plan.md](../../docs/dev/rocket-executives-plan.md).
