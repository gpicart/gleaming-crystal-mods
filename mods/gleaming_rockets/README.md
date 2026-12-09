# Gleaming Rockets

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Team Rocket comes back to the original Pokemon Crystal. Once the Radio Tower is free, a squad holds one place for three days, then moves on to another, until you drive them out. The plan is [docs/dev/events-plan.md](../../docs/dev/events-plan.md).

**In progress.** This first part decides where and when Team Rocket is; the squads themselves, the song and the prize come next.

## What it does

- **Where.** Five places in Johto: the Slowpoke Well, Goldenrod's Underground, the hideout under Mahogany's shop, the Radio Tower and Union Cave. After the Hall of Fame, three in Kanto: the Power Plant, the Celadon Game Corner and Mt. Moon. A place whose story is not done yet is never taken: the Slowpoke Well waits for the Slowpoke Well's Rockets to be beaten, the hideout for the hideout to be cleared, the Power Plant for Kanto's power to be back.
- **When.** Nothing before the Radio Tower is free. Then Team Rocket holds a place for three days and moves on; it never holds the same place twice in a row. Which place comes from the day and your trainer ID: reloading never changes it, and another player sees other places.
- **The day.** With Gleaming Clock installed, a day is its day. Without it, a day is your computer's date.
- **The squad.** Three grunts, then an executive. Beating the executive drives the squad out for the rest of its three days. A squad whose days end while you are in its place stays until you leave.

## Options

Under START > MODS > Gleaming Rockets:

- **ROCKET HEISTS** (ON by default): OFF and Team Rocket never comes back.

## For other mods

`mod.find("gleaming_rockets").exports`:

- `today()`: the heist now, or nil (OFF, before the Radio Tower is free, no save loaded): `{ period, place, daysLeft, record, carried, done }`, where `place` is a row of `Places.LIST` (`id`, `name`, `maps`).
- `beat(slot)`: slot 1 to 3 (a grunt) or 4 (the executive) beaten; true when it counted.
- `on()`: whether ROCKET HEISTS is ON.
- `Places`, `Rotation`, `Day`: the modules behind them.

## Tests

`scripts/test.sh mods/gleaming_rockets/tests/rotation_test.lua` (no ROM). The game driver: `CRYSTAL_ROM=<your ROM> DRIVER_MODS="gleaming_debug gleaming_rockets" tools/driver.sh mods/gleaming_rockets/tests/drivers/rotation.lua`.
