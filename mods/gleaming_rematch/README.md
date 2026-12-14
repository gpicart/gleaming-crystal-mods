# Gleaming Rematch

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Rematches in the original Pokemon Crystal: Gleaming Crystal's REMATCH and the gym leaders' rematches after Red, for the original game.

The plan is [docs/dev/events-plan.md](../../docs/dev/events-plan.md) (gleaming_rematch, 3 pull requests). All three are in: REMATCH, the leaders' rematches after Red, and the rows in Gleaming Agenda and Gleaming Debug.

## What it changes

- **REMATCH** ON (the default) or OFF. With ON, talking to a trainer you have already beaten gives you their usual line, then "Battle again?" with YES and NO.
  - YES fights them again, with the same team. The money is paid as in any trainer battle, every time: there is no limit and nothing to wait for.
  - NO ends the talk.
  - With Gleaming Scaling installed, a rematch's team rises to your level by that mod's rule for an ordinary trainer (its strongest Pokemon five levels below your team's level), whatever its LEVEL SCALING row says. Without it the team keeps Crystal's levels.
  - A trainer whose own talk already starts a battle (a phone number's rematch day) fights that battle, and no question follows it.
- Not offered: the leaders, the Elite Four, the Champion, Red, your rival and Team Rocket's executives, whose battles are the story's; and the Battle Tower, the Trainer House and the Elite Four's rooms. They talk as in Crystal.
- **GYM REMATCHES** ON (the default) or OFF. Once you have beaten Red on Mt. Silver, each of the sixteen gym leaders fights you again in their own gym, once a day, with a second team written for this mod (six Pokemon, Lv 72 to 80, every move one Crystal lets them have).
  - Talk to the leader: a new line of theirs, the battle, then "Let's battle again tomorrow!". Talked to again that day, only that line.
  - The money is paid as for any leader, and 2 Battle Points (BP) with Gleaming Frontier installed. No badge or TM again, and the gym's trainers do not come back.
  - "A day" is Gleaming Clock's day when that mod is installed, otherwise your computer's date.
  - Red beaten is kept in the mod's own save data the moment you win (Crystal writes no mark of its own), so a game that beat Red before the mod was installed opens the rematches after beating him again.
  - With Gleaming Scaling installed the teams follow that mod's LEVEL SCALING row for bosses.
  - With Gleaming Difficulty on HARD or ULTRA, each leader brings a HARD team instead: the same Pokemon at the same levels, with sets built to win (set-up moves, coverage, recovery, better held items), and that mod's boss DVs and EVs on top.
  - With Gleaming Abilities installed, every Pokemon of both teams has an ability picked for its set (Politoed's Drizzle and Golduck's Swift Swim for Misty, Ninetales' Drought for Blaine, Tyranitar's Sand Stream for Brock, Dragonite's Multiscale, Machamp's No Guard...).
- The rows are read on every talk, so a change counts at once, with no restart. It is on the mod's own page, under START > MODS.

## With Gleaming Agenda

With [Gleaming Agenda](../gleaming_agenda/README.md) installed, the mod adds:

- a **Gym leaders** row on the You page once Red is beaten: the leaders you can still fight today by name, how many of the sixteen you have beaten at least once, and a tick once they are all done for the day;
- a **Rematches** entry in the GUIDE;
- a call, once, when Red is beaten: the leaders want their rematch.

Without it nothing changes.

## The leaders' second teams

| Leader | Team |
| --- | --- |
| Falkner | Skarmory 72, Noctowl 72, Dodrio 73, Xatu 73, Aerodactyl 74, Pidgeot 76 |
| Bugsy | Venomoth 72, Forretress 72, Pinsir 73, Scyther 73, Heracross 74, Scizor 76 |
| Whitney | Clefable 72, Girafarig 72, Kangaskhan 73, Tauros 73, Ursaring 74, Miltank 76 |
| Morty | Haunter 72, Wobbuffet 72, Xatu 73, Umbreon 73, Misdreavus 74, Gengar 76 |
| Chuck | Hitmontop 72, Hitmonchan 72, Hitmonlee 73, Primeape 73, Machamp 74, Poliwrath 76 |
| Jasmine | Magneton 72, Forretress 72, Skarmory 73, Scizor 73, Ampharos 74, Steelix 76 |
| Pryce | Jynx 72, Sneasel 72, Cloyster 73, Dewgong 73, Lapras 74, Piloswine 76 |
| Clair | Aerodactyl 72, Dragonair 72, Gyarados 73, Charizard 73, Dragonite 74, Kingdra 76 |
| Brock | Sudowoodo 72, Omastar 73, Kabutops 73, Golem 74, Rhydon 75, Tyranitar 77 |
| Misty | Azumarill 72, Politoed 72, Quagsire 73, Golduck 73, Vaporeon 74, Starmie 77 |
| Lt. Surge | Electrode 72, Lanturn 72, Magneton 73, Jolteon 73, Electabuzz 75, Raichu 77 |
| Erika | Tangela 72, Jumpluff 72, Victreebel 73, Bellossom 74, Exeggutor 74, Vileplume 77 |
| Janine | Ariados 72, Nidoqueen 73, Muk 73, Weezing 74, Venomoth 74, Crobat 77 |
| Sabrina | Mr. Mime 72, Hypno 72, Slowbro 73, Girafarig 73, Espeon 75, Alakazam 77 |
| Blaine | Ninetales 72, Rapidash 73, Flareon 73, Houndoom 74, Magmar 75, Arcanine 77 |
| Blue | Exeggutor 75, Gyarados 76, Rhydon 76, Alakazam 77, Arcanine 78, Pidgeot 80 |

Every Pokemon holds an item (no luck items such as Bright Powder or Quick Claw). The HARD teams (`src/LeaderTeamsHard.lua`) have the same Pokemon at the same levels with other sets; the abilities are in `src/LeaderAbilities.lua`.

## For other mods

    local rematch = mod.find("gleaming_rematch")
    if rematch then
      local on = rematch.exports.on()          -- REMATCH as it counts now
      local fighting = rematch.exports.active() -- a rematch's battle is on
      local open = rematch.exports.leadersOpen() -- GYM REMATCHES on and Red beaten
      local days = rematch.exports.leaderDays()  -- { FALKNER = day last beaten, ... }
      local ever = rematch.exports.leadersBeaten() -- { FALKNER = true, ... }
    end

The mod wraps the `world.talk` hook. An A press on a beaten trainer it covers starts its own script on that trainer (the engine's `World:startTrainerScript`, as Crystal's talk does); a press on a leader (found by gym and sprite) with the rematches open starts the leader's rematch script, which fights the second team the mod adds to that leader's class in the game's trainer roster (`CLASS_REMATCH`); every other press goes on to the hooks further in. With Gleaming Scaling installed it hands that mod a `request` that answers ALL while a rematch's team is built. It patches nothing in the engine.

## Debug

With Gleaming Debug (a development tool, not in a Release) installed, the Mods page has a Rematch card under the two options: Gym rematches (Open, Off or After Red), Red beaten (A flips it), Teams (Normal or Hard), Today (the day and whether it comes from Gleaming Clock or the PC), Leaders (the sixteen, each Ready, Done today or Never; A fights that leader's second team as a test battle that marks nothing) and Reset today.

## Installing

From gen1recomp's mod manager, or download `gleaming_rematch-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository.
- `trainer_rematch` (another author's rematch mod): with it installed the REMATCH row reads "OFF: OTHER MOD" and does nothing, so the two never answer the same talk. GYM REMATCHES stays: that mod leaves the leaders alone. Your own setting is kept for the day the other mod goes.
- Another mod that answers talks through `world.talk`: the one further out answers first.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
