# Gleaming IVs

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Modern individual values (IVs) for the original Pokemon Crystal: six IVs from 0 to 31 in place of Crystal's four DVs from 0 to 15, with HP and Special Defense getting their own.

> **Status: in progress.** This first part puts the IVs in place and converts your Pokemon. Until the next parts arrive, new Pokemon are still made with Crystal's DVs (and converted when you save), and the shiny, the gender, Unown's letter, Hidden Power and breeding still follow Crystal's DVs.

The plan is [docs/dev/ivs-plan.md](../../docs/dev/ivs-plan.md) (8 pull requests).

## What changes, said plainly

- **Strength barely moves.** An IV adds what twice the DV added: a DV of 15 is worth 30 points at level 100, an IV of 31 is worth 31.
- **HP has its own IV.** Crystal builds the HP DV from the low bits of the other four.
- **Special Attack and Special Defense have one each.** Crystal's one Special DV fed both.
- **Your Pokemon are converted** the first time the game is loaded or saved with the mod: each IV is the DV x 2 + 1 (15 becomes 31, 0 becomes 1), HP from Crystal's HP DV and the Special DV to both special stats. No stat goes down; most go up a point. Shininess, gender and Unown's letter stay what they were.
- **Enemy trainers, the Battle Tower and link opponents are not touched**: their DVs are read with Crystal's formula, as before.

## Removing the mod

The IVs are kept inside the Pokemon's DVs: Crystal's four DVs hold the top part of the Attack, Defense, Speed and Special Attack IVs, and the rest sits beside them where Crystal does not look. Without the mod a Pokemon reads those four as its DVs, so it loses at most a point or two in a stat, and HP and Special Defense go back to Crystal's rule.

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

The shiny mark and the kept gender (`isShiny`, `setShiny`, `gender`, `setGender`) come in the next pull request.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
