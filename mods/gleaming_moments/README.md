# Gleaming Moments

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's story moments for the original Pokemon Gold, Silver and Crystal: an evolution, an egg hatching and the Hall of Fame. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with. [Gleaming Abilities](../gleaming_abilities/README.md), [Gleaming Natures](../gleaming_natures/README.md), [Gleaming IVs](../gleaming_ivs/README.md) and [Gleaming Dex](../gleaming_dex/README.md) are optional: with them the cards show more.

Part of the [Modern UI Pack](../gleaming_pack_look/README.md).

## What it changes

- **MOMENTS** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It takes effect at once.
- The animations are Crystal's own, with their timings, sounds and music: the mod draws the stage under them and the card after them.
- **Evolution**: the animation plays on a purple stage under an "Evolution" bar, with "B Stop" at the bar's right while B can still stop it (never for a stone's). Crystal's text box stays under it. After its lines and any move it learns, a card of the new Pokemon: its picture and name, the old Pokemon's icon beside "evolved!", its types, its level, the six stats with what each gained and the moves it learned. A or B closes it. A stopped evolution ends as in Crystal, with no card.
  - With Gleaming Abilities its ability beside the level; with Gleaming Natures its nature under it, and the stat it raises in red and the one it lowers in blue; with Gleaming IVs its six IVs under the stats.
  - With Gleaming Dex, the new Pokedex entry of a species not caught before opens after the card.
- **Egg**: the hatching plays on a green stage under an "Egg" bar. Before "came out of its EGG!" and the nickname question, which stay Crystal's, the newborn's card: its picture, name, gender and a star when shiny, where it hatched ("Hatched at Route 34", from Crystal's caught data), its types and level, its moves and how many of them are egg moves. A or B closes it.
  - With Gleaming Abilities its ability; with Gleaming Natures its nature and the stats it raises and lowers; with Gleaming IVs its IVs.
- **Hall of Fame**: each Pokemon slides in as in Crystal, on a gold stage under a "Hall of Fame" bar that counts "1/6", with its card under it: nickname, gender, a star when shiny, level, types, number, species and ID (what the Hall of Fame keeps). The player slides in, and the induction closes on the team's photo: the party around the player, the name, "Champion", the play time, the badges, the Pokedex and the day, "No.3" at the bar's right. It stays up until A or B; the credits follow as in Crystal.
  - The PC's viewer opens each team on its photo. A walks its Pokemon one by one and comes back to the photo after the last; A again, START or right goes to the next team (older), left to the one before, B leaves.
  - The photo's caption is what you had on the day the team was inducted, kept in this mod's part of the save. A team inducted before the mod was installed has a photo with the name alone.
- With CRYSTAL, Crystal's own screens are back.
- If a screen ever fails to draw, Crystal's takes over until the game is closed, and the log says why.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has a **Moments** tab: the option, then four rows. **Evolve** evolves the party's first Pokemon into the first species its evolutions name, as after a level up (the party is changed for real). **Hatch** adds a ready Egg of the first Pokemon's species and hatches it. **Hall of Fame** inducts the party without the credits (a team is added to the save's Hall of Fame). **PC viewer** opens the Hall of Fame as the PC does. The rows that change the save back it up first.

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal. MOMENTS' second choice reads ORIGINAL there. Gold and Silver keep no caught data, so the newborn's card says "Hatched from an Egg". Their Hall of Fame photo uses the player's picture from the trainer card. Where this page says Crystal, read the game you play.

## Installing

From gen1recomp's mod manager, or download `gleaming_moments-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It is part of [Modern UI Pack](../gleaming_pack_look/README.md). It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- It wraps the engine's `EvolutionAnim` (`commit`, `setPhase`, `update`, `drawPanel`) `EggHatchAnim` (`finish`, `update`, `drawPanel`), `HallOfFame` (`enterView`, `viewInput`, `step`, `drawPanel`) and the Hall of Fame's `buildParty` (permission `engine_internals`). What they do and write is unchanged.
- It reads the Pokemon and never writes them. Its own save data is the photos' captions (`photos`).

## For other mods

`exports.on()` says whether MOMENTS is GLEAMING now. `exports.lastEvolution()` and `exports.lastHatch()` are the last cards' views, `exports.lastHall()` the Hall of Fame's last photo caption and card.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/screens-rest-plan.md](../../docs/dev/screens-rest-plan.md).
