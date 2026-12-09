# Gleaming Daily

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Things that change every day in the original Pokemon Crystal: an outbreak, the weather, an alpha Pokemon, a wandering trainer, the Champion's challenger, missions, an Underground market and a daily gift. Each day's are decided by the day and your trainer ID, so reloading never changes them and two players see different ones.

The plan is [docs/dev/events-plan.md](../../docs/dev/events-plan.md) (gleaming_daily, 9 pull requests). Status: pull request 1 of 9, the day's rule and the options; the events come in the next ones.

## Options

Each event has its own ON/OFF row in the mod's OPTIONS page, all ON to start: OUTBREAK, DAILY WEATHER, ALPHA, WANDERER, CHALLENGER, MISSIONS, MARKET and DAILY GIFT. A row turned OFF counts at once.

## The day

- With Gleaming Clock installed, the day is that mod's day: a short day of 72 minutes means a new outbreak every 72 minutes of play.
- Without it, the day is your computer's date, and the events change at your computer's midnight.
- A day only goes forward: putting the computer's clock back never gives you yesterday's events again.

## For other mods

    local daily = mod.find("gleaming_daily")
    if daily then
      local e = daily.exports
      e.today()                 -- the day now, a whole number that only grows
      e.trainerId()             -- the save's trainer ID
      e.on("outbreak")          -- whether an event's row is ON
      e.roll(n, "my_mod")       -- 0 .. n-1 for today and this player ("my_mod" keeps your rolls apart)
      e.pick(list, "my_mod")    -- one entry of a list, the same way
      e.onNewDay(function(day, previous, reason) end) -- once per new day
    end

The mod keeps the last day it saw in its own save data and hears a new day on loading a game, entering a map and on Crystal's `clock.day_changed`. It changes no engine function.
