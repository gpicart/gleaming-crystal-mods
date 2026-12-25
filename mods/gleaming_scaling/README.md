# Gleaming Scaling

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Level scaling for the original Pokemon Gold, Silver and Crystal: the leaders', the rival's and, if you want, every trainer's and wild Pokemon rise to your team's level, so the game keeps up with you whatever order you play it in.

Part of the [Hard Mode Pack](../gleaming_pack_challenge/README.md).

## What it changes

- **Your level.** The mean of the three highest levels in your party (eggs left out, fainted Pokemon counted). With SCALE FROM PARTY+BOX, your boxes count too.
- **LEVEL SCALING BOSSES** (the default): a boss's team goes up so that its strongest Pokemon is two levels above yours. Bosses are the Johto and Kanto leaders, the Elite Four, the Champion, Red, your rival and Team Rocket's executives.
- **LEVEL SCALING ALL**: and every other trainer's team goes up so that its strongest Pokemon is five levels below yours.
- **LEVEL SCALING OFF**: Crystal's levels.
- Every Pokemon of a team goes up by the same amount, never above 100, and never down: a team already strong enough stays as Crystal has it.
- **Evolving on the way.** A raised Pokemon evolves when its new level reaches its evolution level, even if Crystal's level was already past it (a Pidgey raised to 40 is a Pidgeot). Stone and happiness evolutions count from level 30, a baby's (Pichu, Cleffa, Igglybuff, Togepi) from 15 and trade evolutions from 37, never sooner than ten levels after the stage before (a Golbat becomes a Crobat at 32). Species with several evolutions take a fixed one: Gloom a Vileplume, Poliwhirl a Poliwrath, Eevee one of its five, always the same for the same trainer; Slowpoke becomes a Slowbro and Tyrogue goes by its stats. Never with an Everstone, and Red's and the Pokefans' Pikachu stay Pikachu.
- **WILD SCALING ON** (OFF by default): wild Pokemon follow your level too. Each table (a route's grass or cave for the time of day, its water, a rod's list, a Headbutt tree's lists, a Rock Smash rock's list) goes up so that its highest level is ten below yours, every slot by the same amount, never down, never above 100. A wild Pokemon learns the moves of its new level, as Crystal builds any wild Pokemon.
- **Wild evolutions.** With a raise, a rare slot evolves at its new level, by the trainers' rules (a map always gives the same evolution of a species with several): grass and cave slots 4 to 7, the third water slot, the last entry of a rod's, a tree's or a rock's list. Every other slot evolves the same way but ten levels later, so first stages still turn up in the middle of the game: on Route 29 at your level 50, Pidgey come as Pidgeotto at 39 and 40, the rare Hoppip as Jumpluff.
- The Bug-Catching Contest's bugs go up from the top of the park's ranges and never evolve. The scripted battles go up to ten below your level, never evolved: the Rocket Hideout's Voltorb, Geodude, Koffing and Electrode, the Lake of Rage's red Gyarados, Sudowoodo, Union Cave's Lapras, Vermilion's Snorlax, Suicune, Ho-Oh, Lugia and Celebi. The catching tutorial, Raikou and Entei, and gift Pokemon keep Crystal's levels.
- **Trainers' bags.** In Crystal only the bosses carry items (Pryce and Jasmine a Hyper Potion, the Elite Four Max Potions, Red and Blue Full Restores). When a team goes up, its potions go up with it to the step of its strongest Pokemon: a Super Potion from level 20, a Hyper Potion from 40, a Max Potion from 55, a Full Restore from 60, never a weaker one than Crystal gives. Full Heal, Dire Hit and the rest stay; a trainer with no items still has none. A raised Pokemon's Berry (the Pokefans') is a Gold Berry from level 30. A team left at Crystal's levels keeps Crystal's items.
- A Pokemon the game gave its own moves keeps them, evolved or not, and learns up to two of its new species' level moves from the levels it climbed, newest first: into a free slot, or an attack in place of a weaker attack. Its status moves are never replaced. Any other Pokemon learns the moves of its new species at its new level, as Crystal builds a trainer's team.
- Your rival's first battle, in Cherrygrove, keeps Crystal's levels. The Battle Tower is left alone.
- Nothing is stored: each team is worked out when the battle starts, so a changed option counts from the next battle, with no restart.

## For other mods

    local scaling = mod.find("gleaming_scaling")
    if scaling then
      local level = scaling.exports.reference()  -- the player's level, as the options read it
      local mode = scaling.exports.mode()        -- "off", "bosses" or "all"
      local wild = scaling.exports.wild()        -- WILD SCALING on or off
      scaling.exports.request(function() return "bosses" end)  -- at least this LEVEL SCALING (nil: the option)
    end

A raised Pokemon carries `gleamingRaisedFrom`, the level Crystal gave it, and an evolved one `gleamingEvolvedFrom`, the species Crystal gave it. The mod listens to `battle.started` (the trainer's bag) and wraps `trainer.party`, `encounter.roll`, `encounter.fishing` and `script.command` (its `loadwildmon` rows) at the default priority, and two engine functions no hook reaches: `Encounter.treeSlot` (Headbutt) and `World:rockMonEncounter` (Rock Smash).

## Testing it by hand

With Gleaming Debug installed (a development tool, never in a Release), its Mods page has a Scaling card: the three options, the level teams follow now (the party's, and the party and boxes' in brackets), **Preview a team** (every class on a Bosses and a Trainers tab with how many levels it goes up; a team shows Crystal's Pokemon next to the ones the battle would bring, its bag, and Fight) and **Wild here** (the map's grass by time of day and its water, Crystal's slots next to WILD SCALING's, even with it off; A fights a slot as WILD SCALING would roll it).

## Installing

From gen1recomp's mod manager, or download `gleaming_scaling-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- Works alone. Beside Gleaming Moveset, a raised Pokemon learns Gleaming's lists when MOVESETS says so.
- Other mods that rebuild trainers' teams through `trainer.party`: the one further in runs first; this mod raises whatever team it hands back. The same for wild rolls: a mod that changes the species or level of an encounter further in is raised from what it hands back.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Gold and Silver

The mod works on Pokemon Gold and Silver as on Crystal ([plan](../../docs/dev/gold-silver-ai-plan.md)): the trainers, their teams and the wild tables are read from the ROM being played, and the bosses are the same trainers with the same teams. WILD SCALING raises Gold's and Silver's own scripted Pokemon too, Ho-Oh and Lugia included (40 and 70 there, 60 in Crystal).

## Plan

For developers, how it was designed: [docs/dev/ai-scaling-difficulty-plan.md](../../docs/dev/ai-scaling-difficulty-plan.md).
