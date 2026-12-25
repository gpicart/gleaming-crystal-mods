# Gleaming Records

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's records for the original Pokemon Crystal: counters of what you have done, marks for what is done once, achievements that pay Crystal's items, and a COMPLETION page, all on three pages more of the trainer card.

Part of the [Postgame Content Pack](../gleaming_pack_postgame/README.md).

## What it changes

- **Counters.** From the moment the mod is installed, it counts:
  - **Trainers**: trainer battles won, the Battle Tower's too.
  - **Wild KOs**: wild Pokemon knocked out. A Pokemon you catch or run from is not knocked out.
  - **Caught**: Pokemon caught. The Bug-Catching Contest's are only held until the judging, so they do not count.
  - **Hatched**: Eggs hatched.
  - **Shinies**: shiny wild Pokemon met, caught or not.
  - **Steps**: steps walked, on foot, on the bike or on the water.
  - **Time**: the play time, read from your save, so it counts from the start of the game.
- **The RECORDS page.** The trainer card has one page more, after the badge pages, in Crystal's own look: the top half of the card stays, and the lower box lists the counters, one a row, with the number on the right (the play time is on the first page already). RIGHT from the last badge page reaches it, RIGHT again goes back to the first page; A and B close the card. When other mods add rows and they do not fit, UP and DOWN scroll and an arrow shows there is more.
- **RECORDS 2**, the page after it, lists the marks, each with ■ once you have it and - until then: CHAMPION (the Hall of Fame), 16 BADGES, RED, POKéDEX (every species but Mew and Celebi, which Crystal only gives at an event; with Gleaming Celebi's event on, Celebi counts too), UNOWN (all 26), SHINY (a shiny caught), TOWER (the Battle Tower won), BEASTS (Raikou, Entei and Suicune caught), LUGIA and HO-OH (caught), RED GYARADOS, SUDOWOODO and SNORLAX (fought), LV. 100 (a Pokemon at level 100, in the party or a box) and EEVEELUTIONS (the five caught). UP and DOWN scroll the list. Red beaten and the shinies caught are counted from the day the mod is installed; the rest is read from your save.
- **COMPLETION**, the page after RECORDS 2, says how much of Crystal you have done, one row a part, with the share of all of it on the right of the caption: POKéDEX (of 249: every species but Mew and Celebi; of 250 with Gleaming Celebi's event on, Celebi counted), BADGES (of 16), UNOWN (of 26), LEGENDS (Raikou, Entei, Suicune, Lugia and Ho-Oh caught), TRAINERS (every trainer standing on Crystal's maps, beaten), ITEMS (every item ball lying on Crystal's maps, picked up), MARKS (of RECORDS 2) and PRIZES (the achievements' tiers paid). The share is the mean of the rows, each weighing the same, rounded down: 100% only once every row is full. Hidden items and phone numbers are not counted (Crystal keeps ten numbers at most).
- **Achievements.** Five counters pay Crystal's items at fixed tiers, each tier once:
  - Trainers 10, 50, 100, 250, 500: potions and status heals.
  - Wild KOs 10, 50, 100, 250, 500: Poke, Great and Ultra Balls.
  - Caught 10, 25, 50, 100, 200: Kurt's balls.
  - Hatched 1, 5, 10, 25, 50: Rare Candies, PP Ups and vitamins.
  - Steps 1,000, 5,000, 10,000, 50,000, 100,000: Repels.
  The box shows on the map as soon as nothing else is happening (never in a battle or in the middle of a talk): "Achievement!" and the counter, then each item. When the item's pocket is full, it goes to your PC.
- The catching tutorial and link battles count for nothing.
- A counter stops at 9,999,999.
- The counts are kept in your save file, in the mod's own part of it: each save has its own, and a save from before the mod starts at zero. Removing the mod leaves your save as Crystal reads it.

## For other mods

    local records = mod.find("gleaming_records")
    if records then
      local n = records.exports.get("caught")  -- an own counter, a number
      local rows = records.exports.rows()      -- { key, label, value } in order, value as text
      records.exports.register({               -- a row of your own
        key = "alphas", label = "Alphas", after = "shiniesMet",
        value = function(save) return tostring(myCount(save)) end,
      })
    end

      records.exports.addMark({                -- a mark of your own on RECORDS 2
        key = "hardHof", label = "Hard HoF", after = "champion",
        met = function(save) return myHallOfFameOnHard(save) end,
      })
      local marks = records.exports.marks()    -- { key, label, met } in order
      local next = records.exports.tier("caught")  -- { at, items } of the next prize, or nil
      local c = records.exports.completion()   -- { rows = { key, label, have, all, done }, total = 0..100 }
      records.exports.addCompletion({          -- a row of your own on COMPLETION
        key = "outbreaks", label = "Outbreaks", after = "legends",
        count = function(save) return seen(save), 20 end,   -- have, all
      })
      records.exports.countEventSpecies("CELEBI", function()   -- count an event species (MEW, CELEBI)
        return myEventIsOn()                                  -- in POKéDEX while this is true
      end)

A registered row's value is yours to keep and to say; the mod only shows it. `after` names one of the own keys (`trainerWins`, `wildKOs`, `caught`, `hatched`, `shiniesMet`, `steps`, `playTime`); without it the row goes last. Registering the same key again replaces the row.

No hook reaches the trainer card, so the mod wraps three of its functions, `pages`, `update` and `drawPanel` (permission `engine_internals`). The achievements wait for an idle world by wrapping the world's `tickFrameClocks`. The counts are heard through public notices: the mod listens to `battle.started`, `battle.ended`, `pokemon.caught`, `egg.hatched` and `world.stepped`. gen1recomp announces a Crystal battle's start and end twice (the battle, then its screen); the mod reads the screen's notice only, once per battle.

## Installing

From gen1recomp's mod manager, or download `gleaming_records-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## With other mods

- **Gleaming Agenda**: the AGENDA's You page gets two rows, *Completion* (the COMPLETION share over a bar, a tick at 100) and *Next prize* (the counter closest to its next tier, as "8/10"), and its GUIDE an entry, *Records*. Without the agenda, nothing changes.
- **Gleaming Exp**: when COMPLETION's Badges row reaches 8 of 16, a prize box pays three EXP.CANDY L into Gleaming Exp's CANDY JAR (and the jar, if your bag has none), once a save, at the next quiet moment on the map, as the achievements are paid. A save already past 8 badges gets it then. Without Gleaming Exp, no prize.
- **Gleaming Celebi**: its event hands Celebi out in the game, so while CELEBI EVENT is on the POKéDEX mark and COMPLETION's POKéDEX row ask for Celebi too, and RECORDS 2 gets its CELEBI mark (Giovanni beaten in the past).
- **Gleaming Debug** (a development tool): a Records card on its Mods page, with the counters (A sets one, and its prize then pays on the map as in a game), the prizes paid (A makes every tier reached pay again), Red beaten (A flips it), the marks and the COMPLETION rows.
- Neither is named in the manifest: the mod looks for them once the game is ready.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository.
- `recomp_achievements` (RetroAchievements' lists) is another thing; both can be installed.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/events-plan.md](../../docs/dev/events-plan.md).
