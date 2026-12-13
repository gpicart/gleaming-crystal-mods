# Gleaming Rockets

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Team Rocket comes back to the original Pokemon Crystal. Once the Radio Tower is free, a squad holds one place for three days, then moves on to another, until you drive them out. The plan is [docs/dev/events-plan.md](../../docs/dev/events-plan.md).

**In progress.** Every place has its squad. ROCKET TEAMS (the story's Rocket battles written again) and the closing part come next.

## What it does

- **Where.** Five places in Johto: the Slowpoke Well, Goldenrod's Underground, the hideout under Mahogany's shop, the Radio Tower and Union Cave. After the Hall of Fame, three in Kanto: the Power Plant, the Celadon Game Corner and Mt. Moon. A place whose story is not done yet is never taken: the Slowpoke Well waits for the Slowpoke Well's Rockets to be beaten, the hideout for the hideout to be cleared, the Power Plant for Kanto's power to be back.
- **When.** Nothing before the Radio Tower is free. Then Team Rocket holds a place for three days and moves on; it never holds the same place twice in a row. Which place comes from the day and your trainer ID: reloading never changes it, and another player sees other places.
- **The day.** With Gleaming Clock installed, a day is its day. Without it, a day is your computer's date.
- **The squad.** Three grunts, then an executive. Each grunt stands watch where you cannot walk past without being seen, fights you, says a parting line and leaves. The executive waits at the back and will not fight until the three grunts are down; then they step up. Beating the executive drives the squad out for the rest of its three days. A squad whose days end while you are in its place stays until you leave.
- **The Radio Tower** is taken whole: a grunt on the landing of each staircase up (1F, 2F and 3F's to the studio), the executive in the studio on 5F. In the Power Plant, the Celadon Game Corner and Mt. Moon the squad holds the way through, the executive by the manager, at the end of the back row and beside the ladder down to Mt. Moon Square.
- **The people.** While a squad holds the Radio Tower, the Power Plant or the Game Corner, its people say a frightened line instead of their own, so what they run is closed until the squad is gone: the Lucky Number, the Radio Card quiz, Buena's show and her prize counter, Oak's show, the coin counter and the prize desk. Once the executive falls, the receptionist and the director (the manager, the coin clerk) thank you for the rest of the three days.
- **The song.** Team Rocket's theme plays in the place while the squad is there; the place's own song comes back once they are gone.
- **The teams.** Written for the mod with Crystal's own Pokemon and moves, each Pokemon holding an item: Raticate, Golbat and Crobat, Weezing, Arbok, Muk, Houndoom, Murkrow, Hypno, Haunter and Sneasel lines, never the same line twice in a team. Grunts bring two Pokemon (three from 12 badges) two levels below your highest; the executive four (five from 12 badges, six from 16) one level below, with an ace one level above. The grunts are Crystal's ROCKET GRUNT (a man or a woman), the executive Crystal's own EXECUTIVE, a man and a woman by turns: with Gleaming Difficulty on HARD or ULTRA the executive brings a trained team like the story's bosses, and with Gleaming Abilities every Pokemon has its ability.
- **The prize.** The executive pays as Crystal's executives do and hands over an item: a Nugget, a PP Up, three Rare Candies, two Max Revives, a Max Elixer, two Big Pearls or Leftovers. One squad in ten carries a Master Ball. In the Game Corner the executive also gives back 500 coins.

## Options

Under START > MODS > Gleaming Rockets:

- **ROCKET HEISTS** (ON by default): OFF and Team Rocket never comes back.

## For other mods

`mod.find("gleaming_rockets").exports`:

- `today()`: the heist now, or nil (OFF, before the Radio Tower is free, no save loaded): `{ period, place, daysLeft, record, carried, done }`, where `place` is a row of `Places.LIST` (`id`, `name`, `maps`).
- `beat(slot)`: slot 1 to 3 (a grunt) or 4 (the executive) beaten; true when it counted.
- `on()`: whether ROCKET HEISTS is ON.
- `Places`, `Rotation`, `Day`, `Squad`, `Install`: the modules behind them.
- `sync()`: puts the heist now on the maps (flags, squad, teams, song).
- `force(placeId)`: the heist of this period at `placeId` from now on (for the debug menu and the drivers).

## Tests

`scripts/test.sh mods/gleaming_rockets/tests/rotation_test.lua` and `squads_test.lua` (no ROM). The game drivers: `CRYSTAL_ROM=<your ROM> DRIVER_MODS="gleaming_debug gleaming_rockets" tools/driver.sh mods/gleaming_rockets/tests/drivers/rotation.lua` (`squads.lua`: every Johto post on Crystal's own maps, then the four battles in the Slowpoke Well; `takeover.lua`: the Radio Tower's and Kanto's posts and people, then the tower taken back floor by floor).
