# Gleaming Clock

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The game's own clock for the original Pokemon Crystal: morning, day and night come and go while you play, at the pace you pick, instead of following your computer's clock.

The plan is [docs/dev/events-plan.md](../../docs/dev/events-plan.md) (gleaming_clock, 4 pull requests). All four done: 1, the clock, the day counter and DAY LENGTH; 2, the new game's start and the bed; 3, the slow dusk; 4, the debug tab, the AGENDA's rows and these docs.

## What it changes

- **DAY LENGTH**, in the OPTIONS menu: how many real minutes one game day lasts. 24 MIN, 72 MIN (the default: a game hour every 3 real minutes), 3 H, or PC CLOCK (the computer's own time, as Crystal has it). A change counts at once.
- **The clock is kept in your save** and runs only while you play: in the overworld, its menus and battles. It stops on the title screen and while the game is closed. GAME SPEED does not make the days shorter.
- **Crystal's daily life follows the game's day**: Kurt's balls, the fruit trees, the once-a-day Bug-Catching Contest, Mt. Moon Square, the daily flags, Pokerus, the Lucky Number's week, the weekday siblings and the contest days, the hours of day and night, the time of day of wild Pokemon. With 72 MIN, a whole week of Crystal passes in about eight and a half real hours.
- **What stays in real time**: the Bug-Catching Contest's twenty minutes and the waits between the phone's calls. They are timers, not the time of day.
- Morning, day and night keep Crystal's hours (morning from 4:00, day from 10:00, night from 18:00).
- **The slow dusk**: in the half hour before morning, day and night, the map's colours move toward the next part of the day in eight steps instead of changing all at once (with 72 MIN, over 90 real seconds); at the hour Crystal's own colours come in. Interiors that keep their colours and dark caves do not change, and people keep their colours until the hour. With Gmarc's Gen 2 Voxel Mod (DAYTIME SYNC) the 3D light moves with the game's clock as well, and the map's colours under it blend the same way.
- **PC CLOCK** reads the computer's time, as Crystal does, but keeps the save's day counter going up, so switching back and forth never moves a day backwards.
- **The bed** in your room (upstairs at home): A on it asks "Sleep until…" with MORNING, DAY, NIGHT or CANCEL. The screen fades to black and the clock moves forward to the next 6:00, 10:00 or 20:00; when that hour has already gone by today you wake up tomorrow, and the day's things renew. Choosing the part of the day you are already in answers "It's already night!" and moves nothing. The bed does not heal your Pokemon. It works with PC CLOCK too.
- **A new game** starts on a Monday, at the time you tell Oak. When Mom hands you the POKEGEAR she no longer asks the day of the week or about daylight saving time: the clock is the game's, there is nothing to set. She still asks whether you know how to use the PHONE.
- A save from before the mod takes, the first time, the hour and the weekday it was on.
- **Removing the mod** gives the computer's clock back. The hour Oak or Mom last set is still in the save where Crystal reads it.

## In the AGENDA

With Gleaming Agenda installed, its Today page has a **Clock** row (the next part of the day and when it starts, and DAY LENGTH: "Night at 18:00 - 72 min days") and its GUIDE has **The clock** (DAY LENGTH, the bed, the slow dusk). Without it, nothing changes.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has a Clock card: DAY LENGTH, then, to read only, **Now** (weekday, hour and the day counter) and **Dusk** (the dusk's step, or off), and **Set the hour** (0 to 23, the same day), **Next hour**, **Next part** (the next 4:00, 10:00 or 18:00), **Next day** (the next midnight) and **Dusk preview** (17:45, half way from day to night).

## For other mods

    local clock = mod.find("gleaming_clock")
    if clock then
      local today = clock.exports.day()     -- the game's day: an integer that only goes up (nil with no game)
      local wd = clock.exports.weekday()    -- SUNDAY 0 .. SATURDAY 6, as Crystal counts
      local h, m = clock.exports.hour(), clock.exports.minute()
      local len = clock.exports.length()    -- 24, 72, 180 (real minutes a day lasts) or "pc"
    end

`day()` is "today" for every Gleaming event mod: a daily thing follows from the day and the trainer ID, so it does not change on a reload. Without this mod, those mods count the computer's days (local days since 1970); a save that gets this mod later starts its day counter from that same number, so their day never goes back.

Mods that read the engine need nothing from this one: gen1recomp's `Clock.hour`, `Clock.minute` and `Clock.weekday`, the world's hour and weekday, `world.tod` and Crystal's scripts all read the game's clock, and `clock.day_changed` is raised at every game midnight (`reason = "rollover"`) and when Mom's question moves the weekday (`reason = "set"`).

The bed is two `BGEVENT_READ` events added to `PLAYERS_HOUSE_2F` (the bed's tiles, (0,4) and (0,5)) running a script of Crystal's own commands (`FadeOutToBlack`, `FadeInFromBlack`) around three of the mod's `modcommand` verbs (`gleaming_clock:bed_menu`, `bed_already`, `bed_sleep`). Mom's script is found by its shape (the `SetDayOfWeek` special and the daylight saving ladder after it), in both of its entries, and its ladder replaced by the PHONE question; a script not shaped as expected is left alone. A new save's clock is set on `save.created`.

The slow dusk wraps `World.applyPalettes` (works out the step from the world's hour and minute and asks for a new bake when it moves), `World.mapCacheKey` (a bake per step) and `Palettes.bgSet` (mixes the two parts of the day's colours).

The mod wraps the engine's `Clock` functions, `BugContest.now` (the day Crystal's daily timers compare), `Palettes.clockDaytime` without an hour (the battle's time of day, the Magnet Train) and `Game2.update` (the tick), with the permission `engine_internals`: no public hook hands over the time.

## Installing

From gen1recomp's mod manager, or download `gleaming_clock-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository.
- Another mod that changes how the engine reads the clock would fight with this one; a mod that only reads the hour or listens to `clock.day_changed` follows it.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
