# Gleaming Rematch

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Rematches in the original Pokemon Crystal: Gleaming Crystal's REMATCH for the original game.

The plan is [docs/dev/events-plan.md](../../docs/dev/events-plan.md) (gleaming_rematch, 3 pull requests). This is the first: REMATCH. The leaders' rematches after Red come next.

## What it changes

- **REMATCH** ON (the default) or OFF. With ON, talking to a trainer you have already beaten gives you their usual line, then "Battle again?" with YES and NO.
  - YES fights them again, with the same team. The money is paid as in any trainer battle, every time: there is no limit and nothing to wait for.
  - NO ends the talk.
  - With Gleaming Scaling installed, a rematch's team rises to your level by that mod's rule for an ordinary trainer (its strongest Pokemon five levels below your team's level), whatever its LEVEL SCALING row says. Without it the team keeps Crystal's levels.
  - A trainer whose own talk already starts a battle (a phone number's rematch day) fights that battle, and no question follows it.
- Not offered: the leaders, the Elite Four, the Champion, Red, your rival and Team Rocket's executives, whose battles are the story's; and the Battle Tower, the Trainer House and the Elite Four's rooms. They talk as in Crystal.
- The row is read on every talk, so a change counts at once, with no restart. It is on the mod's own page, under START > MODS.

## For other mods

    local rematch = mod.find("gleaming_rematch")
    if rematch then
      local on = rematch.exports.on()          -- REMATCH as it counts now
      local fighting = rematch.exports.active() -- a rematch's battle is on
    end

The mod wraps the `world.talk` hook. An A press on a beaten trainer it covers starts its own script on that trainer (the engine's `World:startTrainerScript`, as Crystal's talk does); every other press goes on to the hooks further in. With Gleaming Scaling installed it hands that mod a `request` that answers ALL while a rematch's team is built. It patches nothing in the engine.

## Installing

From gen1recomp's mod manager, or download `gleaming_rematch-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository.
- `trainer_rematch` (another author's rematch mod): with it installed the REMATCH row reads "OFF: OTHER MOD" and does nothing, so the two never answer the same talk. Your own setting is kept for the day the other mod goes.
- Another mod that answers talks through `world.talk`: the one further out answers first.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
