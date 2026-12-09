# Gleaming Clock

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The game's own clock for the original Pokemon Crystal: morning, day and night come and go while you play, at the pace you pick, instead of following your computer's clock.

The plan is [docs/dev/events-plan.md](../../docs/dev/events-plan.md) (gleaming_clock, 4 pull requests). Done: 1, the clock, the day counter and DAY LENGTH. Next: the new game's start and the bed, the slow dusk, closing.

## What it changes

- **DAY LENGTH**, in the OPTIONS menu: how many real minutes one game day lasts. 24 MIN, 72 MIN (the default: a game hour every 3 real minutes), 3 H, or PC CLOCK (the computer's own time, as Crystal has it). A change counts at once.
- **The clock is kept in your save** and runs only while you play: in the overworld, its menus and battles. It stops on the title screen and while the game is closed. GAME SPEED does not make the days shorter.
- **Crystal's daily life follows the game's day**: Kurt's balls, the fruit trees, the once-a-day Bug-Catching Contest, Mt. Moon Square, the daily flags, Pokerus, the Lucky Number's week, the weekday siblings and the contest days, the hours of day and night, the time of day of wild Pokemon. With 72 MIN, a whole week of Crystal passes in about eight and a half real hours.
- **What stays in real time**: the Bug-Catching Contest's twenty minutes and the waits between the phone's calls. They are timers, not the time of day.
- Morning, day and night keep Crystal's hours (morning from 4:00, day from 10:00, night from 18:00).
- **PC CLOCK** reads the computer's time, as Crystal does, but keeps the save's day counter going up, so switching back and forth never moves a day backwards.
- A save from before the mod takes, the first time, the hour and the weekday it was on.
- **Removing the mod** gives the computer's clock back. The hour Oak or Mom last set is still in the save where Crystal reads it.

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

The mod wraps the engine's `Clock` functions, `BugContest.now` (the day Crystal's daily timers compare), `Palettes.clockDaytime` without an hour (the battle's time of day, the Magnet Train) and `Game2.update` (the tick), with the permission `engine_internals`: no public hook hands over the time.

## Installing

From gen1recomp's mod manager, or download `gleaming_clock-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository.
- Another mod that changes how the engine reads the clock would fight with this one; a mod that only reads the hour or listens to `clock.day_changed` follows it.
