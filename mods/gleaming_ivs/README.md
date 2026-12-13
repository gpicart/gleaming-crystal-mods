# Gleaming IVs

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Modern individual values (IVs) for the original Pokemon Crystal: six IVs from 0 to 31 in place of Crystal's four DVs from 0 to 15, with HP and Special Defense getting their own.

> **Status: in progress.** The IVs, the conversion of your Pokemon, new Pokemon with their shiny, gender and Unown letter decided apart from the IVs, and trading are in. Hidden Power, breeding and the stats screen come in the next parts; until then Hidden Power and Eggs still read Crystal's DVs.

The plan is [docs/dev/ivs-plan.md](../../docs/dev/ivs-plan.md) (8 pull requests).

## What changes, said plainly

- **Strength barely moves.** An IV adds what twice the DV added: a DV of 15 is worth 30 points at level 100, an IV of 31 is worth 31.
- **HP has its own IV.** Crystal builds the HP DV from the low bits of the other four.
- **Special Attack and Special Defense have one each.** Crystal's one Special DV fed both.
- **Your Pokemon are converted** the first time the game is loaded or saved with the mod: each IV is the DV x 2 + 1 (15 becomes 31, 0 becomes 1), HP from Crystal's HP DV and the Special DV to both special stats. No stat goes down; most go up a point. Shininess, gender and Unown's letter stay what they were, and are kept from then on.
- **New Pokemon roll six IVs**: wild Pokemon, gifts and Eggs. Pokemon whose DVs the game gives (trainers, the Battle Tower, scripted battles) keep Crystal's DVs.
- **A shiny can have any IVs**, and any IVs can be shiny. Shininess is its own roll, Crystal's 1 in 8192, kept on the Pokemon. With Gleaming Shiny, its SHINY ODDS still adds its own roll on top.
- **Gender follows the species' ratio and nothing else**, rolled once and kept: a female is no longer a Pokemon with a low Attack, and evolving keeps it.
- **Unown's letter is kept.** A wild Unown's letter is one of the letters you have unlocked, as in Crystal, and it no longer depends on its IVs.
- **Enemy trainers, the Battle Tower and link opponents are not touched**: their DVs are read with Crystal's formula, as before.

## Trading

- **With a game without the mod**, your Pokemon travels as Crystal's DVs worth about the same stats (each DV is half the IV, the Special DV half the two special IVs together), so the other game reads it as a normal Pokemon. A shiny leaves with one of Crystal's shiny DV patterns and arrives shiny; a Pokemon that is not shiny never arrives shiny. Its gender and Unown's letter come along too where Crystal's DVs can show them: a shiny Unown can only be a few letters, and a shiny female of a mostly male species does not exist in Crystal, so those keep the shiny and lose the rest.
- **Its IVs travel beside the DVs.** If it comes back to a game with the mod with the DVs it left with, it gets its six IVs, its shiny, gender and letter back. If its DVs changed on the way, it is converted from the DVs it brings (each IV is the DV x 2 + 1), and a Pokemon can only come back shiny if its DVs are Crystal's shiny pattern.
- **A Pokemon from a game without the mod**, or from an NPC's trade, is converted when it arrives, like your own were: each IV is the DV x 2 + 1, and its shiny and gender are the ones Crystal's DVs give it, kept from then on.
- **Link battles** read every Pokemon's DVs with Crystal's formula on both sides, yours included, so both games work out the same stats whether the other has the mod or not. Your Pokemon at home is not changed.

## Removing the mod

The IVs are kept inside the Pokemon's DVs: Crystal's four DVs hold the top part of the Attack, Defense, Speed and Special Attack IVs, and the rest sits beside them where Crystal does not look. Without the mod a Pokemon reads those four as its DVs, so it loses at most a point or two in a stat, and HP and Special Defense go back to Crystal's rule. Its gender and Unown's letter go back to what those DVs say, and a shiny whose DVs are not Crystal's shiny pattern shows as shiny only where the game reads the Pokemon's own shiny flag.

## For other mods

`mod.find("gleaming_ivs").exports`:

| Call | What it does |
| --- | --- |
| `MAX` | 31. |
| `ORDER` | The six stats: `hp`, `attack`, `defense`, `speed`, `specialAttack`, `specialDefense`. |
| `get(mon)` | The six IVs of a Pokemon, as a new table (converted first if it was on DVs). |
| `set(mon, ivs)` | Writes six IVs, each cut to 0-31 (a missing one is 0), and works the stats out again. |
| `perfect()` | Six IVs of 31. |
| `isIvs(dvs)` | Whether a `dvs` table is on IVs. |
| `isShiny(mon)`, `setShiny(mon, yes)` | The shiny mark, apart from the IVs. |
| `gender(mon)`, `setGender(mon, gender)` | The kept gender (`"male"`, `"female"`, `"unknown"`), within what the species allows; `setGender` answers what it wrote. |

Each call converts a Pokemon still on Crystal's DVs first, and takes the game's data as a last argument when called before the game is ready. A shiny female with six 31s: `set(mon, perfect())`, `setShiny(mon, true)`, `setGender(mon, "female")`.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
