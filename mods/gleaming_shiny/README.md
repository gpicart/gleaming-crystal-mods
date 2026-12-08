# Gleaming Shiny

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Shiny odds for the original Pokemon Crystal: the SHINY ODDS option makes shiny Pokemon as common as you want, from Crystal's own 1 in 8192 to every one.

The plan is [docs/dev/options-plan.md](../../docs/dev/options-plan.md) (gleaming_shiny, 2 pull requests). This is pull request 1: the option and wild Pokemon. Gifts and Eggs come in pull request 2.

## What it changes

- **SHINY ODDS**: CRYSTAL, 1/4096, 1/2048, 1/1024, 1/512 (the default), 1/256, 1/128, 1/64, 1/32, 1/16, 1/8, 1/4, 1/2 or ALWAYS, in the OPTIONS menu. CRYSTAL leaves the game as it is.
- It is an extra roll on top of Crystal's own, made only when Crystal's said no: at 1/512 a wild Pokemon is shiny a little more often than 1 in 512 (Crystal's 1 in 8192 counts too).
- **Wild Pokemon**: grass, caves, water, the rods, Headbutt trees, Rock Smash rocks, the Bug-Catching Contest and the scripted wild battles (Sudowoodo, Snorlax, Lapras, Suicune, Ho-Oh, Lugia, Celebi...). The roll is made once, when the Pokemon appears.
- **Raikou and Entei** are rolled once, the first time you meet each, when Crystal makes them; after that they come back as they were, shiny or not.
- **Left as Crystal has them**: trainers' Pokemon, the Battle Tower's, a trade's, a link opponent's, the catching tutorial's Rattata and the red Gyarados (shiny already).
- A change counts from the next Pokemon, with no restart.

## Crystal's shiny DVs

In Crystal a shiny is its DVs: Defense, Speed and Special 10, and Attack one of eight values. A shiny made by this mod is given exactly those DVs, so it stays shiny everywhere: in your boxes, in a trade, on a link and with any other mod. The price is Crystal's own:

- Its Defense, Speed and Special DVs are 10, never the best.
- A species that is one female in eight (the starters, Eevee, Snorlax, Marill...) is always male when shiny.
- Unown's letter comes from its DVs too, and a shiny Unown can only be an I or a V. A shiny Unown is made only when that letter is one you have unlocked.

## For other mods

    local shiny = mod.find("gleaming_shiny")
    if shiny then
      local n = shiny.exports.odds()        -- 0 for CRYSTAL, 1 for ALWAYS, else the 1/n of the option
      local made = shiny.exports.apply(mon) -- the rule on a Pokemon you create for the player: true if it made it shiny
    end

The mod listens to `battle.started` (the wild Pokemon, before the battle shows it) and `roamer.encountered` (a first meeting with a roaming beast). It does not wrap `shiny.roll`: the engine asks that hook every time a Pokemon is drawn, so a roll there would change its answer from one screen to the next.

## Installing

From gen1recomp's mod manager, or download `gleaming_shiny-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository: Gleaming EVs never touches DVs, and Gleaming Scaling raises a wild Pokemon's level before this mod rolls it.
- A mod that wraps `shiny.roll` to answer differently still decides how a Pokemon reads; this mod only gives the DVs.
