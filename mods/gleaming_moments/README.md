# Gleaming Moments

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's story moments for the original Pokemon Gold, Silver and Crystal: an evolution and an egg hatching. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with. [Gleaming Abilities](../gleaming_abilities/README.md), [Gleaming Natures](../gleaming_natures/README.md), [Gleaming IVs](../gleaming_ivs/README.md) and [Gleaming Dex](../gleaming_dex/README.md) are optional: with them the cards show more.

The plan is [docs/dev/screens-rest-plan.md](../../docs/dev/screens-rest-plan.md) (pull requests 8 to 10).

## What it changes

- **MOMENTS** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It takes effect at once.
- The animations are Crystal's own, with their timings, sounds and music: the mod draws the stage under them and the card after them.
- **Evolution**: the animation plays on a purple stage under an "Evolution" bar, with "B Stop" at the bar's right while B can still stop it (never for a stone's). Crystal's text box stays under it. After its lines and any move it learns, a card of the new Pokemon: its picture and name, the old Pokemon's icon beside "evolved!", its types, its level, the six stats with what each gained and the moves it learned. A or B closes it. A stopped evolution ends as in Crystal, with no card.
  - With Gleaming Abilities its ability beside the level; with Gleaming Natures its nature under it, and the stat it raises in red and the one it lowers in blue; with Gleaming IVs its six IVs under the stats.
  - With Gleaming Dex, the new Pokedex entry of a species not caught before opens after the card.
- **Egg**: the hatching plays on a green stage under an "Egg" bar. Before "came out of its EGG!" and the nickname question, which stay Crystal's, the newborn's card: its picture, name, gender and a star when shiny, where it hatched ("Hatched at Route 34", from Crystal's caught data), its types and level, its moves and how many of them are egg moves. A or B closes it.
  - With Gleaming Abilities its ability; with Gleaming Natures its nature and the stats it raises and lowers; with Gleaming IVs its IVs.
- With CRYSTAL, Crystal's own screens are back.
- If a screen ever fails to draw, Crystal's takes over until the game is closed, and the log says why.

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal. MOMENTS' second choice reads ORIGINAL there. Gold and Silver keep no caught data, so the newborn's card says "Hatched from an Egg". Where this page says Crystal, read the game you play.

## Installing

From gen1recomp's mod manager, or download `gleaming_moments-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It is part of [Gleaming Pack: Look](../gleaming_pack_look/README.md). It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- It wraps the engine's `EvolutionAnim` (`commit`, `setPhase`, `update`, `drawPanel`) and `EggHatchAnim` (`finish`, `update`, `drawPanel`) (permission `engine_internals`). What they do and write is unchanged.
- It reads the Pokemon and never writes them.

## For other mods

`exports.on()` says whether MOMENTS is GLEAMING now. `exports.lastEvolution()` and `exports.lastHatch()` are the last cards' views.
