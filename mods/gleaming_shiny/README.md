# Gleaming Shiny

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Shiny odds for the original Pokemon Gold, Silver and Crystal: the SHINY ODDS option makes shiny Pokemon as common as you want, from Crystal's own 1 in 8192 to every one. SHINY TRAINERS gives some trainers a shiny Pokemon of their own.

Part of the [Shiny & Pokedex Hunting Pack](../gleaming_pack_collector/README.md).

## What it changes

- **SHINY ODDS**: CRYSTAL, 1/4096, 1/2048, 1/1024, 1/512 (the default), 1/256, 1/128, 1/64, 1/32, 1/16, 1/8, 1/4, 1/2 or ALWAYS, in the OPTIONS menu. CRYSTAL leaves the game as it is.
- It is an extra roll on top of Crystal's own, made only when Crystal's said no: at 1/512 a wild Pokemon is shiny a little more often than 1 in 512 (Crystal's 1 in 8192 counts too).
- **Wild Pokemon**: grass, caves, water, the rods, Headbutt trees, Rock Smash rocks, the Bug-Catching Contest and the scripted wild battles (Sudowoodo, Snorlax, Lapras, Suicune, Ho-Oh, Lugia, Celebi...). The roll is made once, when the Pokemon appears.
- **Gifts**: the Pokemon people give you (your starter, Dratini, Tyrogue, Bill's Eevee...) are rolled once, when you receive them.
- **Eggs**: the Togepi Egg is rolled when you receive it, and a Day-Care Egg when the Day-Care couple has it (Crystal decides an Egg's DVs then, and it hatches with them). A shiny Egg hatches shiny. In Crystal an Egg from a shiny parent is already shiny more often; the mod's roll comes on top of that.
- **Raikou and Entei** are rolled once, the first time you meet each, when Crystal makes them; after that they come back as they were, shiny or not.
- **Left as Crystal has them**: trainers' Pokemon, the Battle Tower's, a trade's, a link opponent's, a Pokemon another trainer gives you as their own (Kenya the Spearow, Shuckie the Shuckle: they keep that trainer's name, like a trade), the Odd Egg (it has its own shiny odds), the catching tutorial's Rattata and the red Gyarados (shiny already).
- A change counts from the next Pokemon, with no restart.

## Shiny trainers

- **SHINY TRAINERS**: ON (the default) or OFF, in the OPTIONS menu, counted from the next battle.
- Some trainers carry one shiny Pokemon, always the same one, in every battle and every save. It shows the shiny colours and comes out with the sparkle.
- **Looks only.** Its DVs, and so its stats, are the ones Crystal gives it (and Gleaming Difficulty's on HARD and ULTRA): nothing gets stronger or weaker.
- **Who**:
  - Silver's starter, from the Cherrygrove battle, through its evolutions; with Gleaming Rivals, Kris's (Chris's) starter too, Cap's Squirtle and Laser's Charmander;
  - Bugsy's Scyther, Morty's Gengar, Clair's Kingdra, Misty's Starmie, Blaine's Rapidash, Sabrina's Alakazam, Karen's Houndoom and Blue's Arcanine, in the first battle and the rematches (when another mod has evolved it, as Gleaming Scaling turns Scyther into Scizor, the last Pokemon of its line);
  - about one ordinary trainer in forty, picked by its class and name, shows its last Pokemon shiny, in its phone rematches too. Trainers that share one name (Team Rocket's grunts) are picked one by one.
- One shiny a team at most. Lance, Red and the other leaders and Elite Four keep Crystal's teams.
- **Left out**: the Battle Tower, and every trainer another mod builds (Gleaming Frontier's, the wanderer and the challenger of Gleaming Daily, the Rockets' squads of Gleaming Rockets).

## Crystal's shiny DVs

In Crystal a shiny is its DVs: Defense, Speed and Special 10, and Attack one of eight values. A shiny made by this mod is given exactly those DVs, so it stays shiny everywhere: in your boxes, in a trade, on a link and with any other mod. The price is Crystal's own:

- Its Defense, Speed and Special DVs are 10, never the best.
- A species that is one female in eight (the starters, Eevee, Snorlax, Marill...) is always male when shiny.
- Unown's letter comes from its DVs too, and a shiny Unown can only be an I or a V. A shiny Unown is made only when that letter is one you have unlocked.

**With Gleaming IVs** none of this applies: a Pokemon on IVs keeps its shininess as a mark apart from its IVs, so a shiny made by this mod keeps its IVs, its gender and its letter (any Unown can be shiny). The mod sets that mark through Gleaming IVs' `setShiny`; a Pokemon still on Crystal's DVs gets Crystal's shiny DVs as above.

## For other mods

    local shiny = mod.find("gleaming_shiny")
    if shiny then
      local n = shiny.exports.odds()        -- 0 for CRYSTAL, 1 for ALWAYS, else the 1/n of the option
      local made = shiny.exports.apply(mon) -- the rule on a Pokemon you create for the player: true if it made it shiny
      local on = shiny.exports.trainers()     -- SHINY TRAINERS as it is now
    end

A trainer your mod builds is left out of SHINY TRAINERS when its member id (the second argument of `trainer.party`) starts with `GLEAMING_` or is not a string.

SHINY TRAINERS is one link on the engine's `trainer.party` chain (priority 50, after Gleaming Scaling, Gleaming Rivals and Gleaming Difficulty): it sets the shiny mark (`mon.shiny`) the battle screen reads, on the team as the other mods left it, and never the DVs. The mod listens to `battle.started` (the wild Pokemon, before the battle shows it), `roamer.encountered` (a first meeting with a roaming beast) and `breeding.egg_created` (the Day-Care's Egg). For gifts it wraps the engine's `World:givePoke` and `World:giveEgg` (permission `engine_internals`): the public `pokemon.before_give` comes before the Pokemon exists and hands over no DVs. It does not wrap `shiny.roll`: the engine asks that hook every time a Pokemon is drawn, so a roll there would change its answer from one screen to the next.

## Debug rows

With Gleaming Debug installed (a development tool, never in a Release), its Mods page has a Shiny card: SHINY ODDS, the chance now (Crystal's and the mod's roll together: 1 in 482 at 1/512), **Fight a wild** (any species at level 5, through the game's wild battle, so it takes the roll), **Gift a Pokemon** and **Gift an Egg** (any species, through Crystal's own `givepoke` and `giveegg`, saying whether it came out shiny), and **Shiny trainer here** (ON: the next trainer battle shows its last Pokemon shiny, whoever the trainer is).

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal, which share its shiny DVs: SHINY ODDS for wild Pokemon, gifts, Eggs and the roaming beasts, and SHINY TRAINERS. There the first value of SHINY ODDS, the game's own odds, reads ORIGINAL instead of CRYSTAL. Where this page says Crystal, read the game you play. Crystal's Odd Egg is not in Gold and Silver.

## Installing

From gen1recomp's mod manager, or download `gleaming_shiny-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository: Gleaming EVs never touches DVs, and Gleaming Scaling raises a wild Pokemon's level before this mod rolls it.
- A mod that wraps `shiny.roll` to answer differently still decides how a Pokemon reads; this mod only gives the DVs.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/options-plan.md](../../docs/dev/options-plan.md), [docs/dev/casual-cup-shiny-plan.md](../../docs/dev/casual-cup-shiny-plan.md).
