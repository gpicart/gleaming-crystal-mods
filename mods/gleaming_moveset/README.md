# Gleaming Moveset

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's movesets for the original Pokemon Crystal: level-up, egg, TM and tutor lists written by role, and the newer moves those lists need. Needs [Gleaming Split](../gleaming_split/README.md).

**Work in progress, not released yet.** The plan is [docs/dev/moveset-plan.md](../../docs/dev/moveset-plan.md). What it does so far:

- **Wave Crash**, the first new move: Water, physical, 120 power, 100 accuracy, 10 PP; the user takes a quarter of the damage back (Crystal's recoil). It plays Waterfall's animation until it has its own.
- **Sixteen more of Gleaming Crystal's own moves**, each on an effect Crystal already has and with a Crystal move's animation until it has its own. No Pokemon learns them yet; the lists come in later versions.

  | Move | Type | Category | Power | Acc. | PP | Effect |
  |---|---|---|---|---|---|---|
  | Liquidation | Water | physical | 85 | 100 | 10 | 20% Defense down |
  | Lava Plume | Fire | special | 80 | 100 | 15 | 30% burn |
  | Mud Shot | Ground | special | 55 | 95 | 15 | lowers Speed |
  | Poison Fang | Poison | physical | 50 | 100 | 15 | 50% poison |
  | Discharge | Electric | special | 80 | 100 | 15 | 30% paralysis |
  | Leaf Blade | Grass | physical | 90 | 100 | 15 | high critical ratio, as Slash |
  | Shadow Sneak | Ghost | physical | 40 | 100 | 30 | goes first, as Quick Attack |
  | Dual Chop | Dragon | physical | 40 | 90 | 15 | hits twice |
  | Struggle Bug | Bug | special | 50 | 100 | 20 | lowers Sp. Atk |
  | Signal Beam | Bug | special | 75 | 100 | 15 | 10% confusion |
  | Snarl | Dark | special | 55 | 95 | 15 | lowers Sp. Atk |
  | Mirror Shot | Steel | special | 65 | 85 | 10 | 30% accuracy down |
  | Psycho Cut | Psychic | physical | 70 | 100 | 20 | high critical ratio, as Slash |
  | Vacuum Wave | Fighting | special | 40 | 100 | 30 | goes first, as Mach Punch |
  | Triple Axel | Ice | physical | 20 | 90 | 10 | Triple Kick's rule: one to three kicks, each harder (20, 40, 60) |
  | Phantom Force | Ghost | physical | 90 | 100 | 10 | vanishes on the first turn, strikes on the second; nothing reaches it in between, not even Gust or Thunder |

- **MOVESETS** option: `GLEAMING` (default) or `CRYSTAL`. With `GLEAMING`, Feraligatr learns Wave Crash at level 54; with `CRYSTAL`, every list is Crystal's own. It takes effect at once, no restart. The new moves exist either way.

## Saves

New moves are saved by name, like every move of gen1recomp, so a save made with this mod loads back the same, whatever other mods are installed.

If you remove the mod, the save still loads and nothing crashes, but a Pokemon that knows a new move keeps it as an empty slot: the move shows its name with no type or power, and choosing it in battle only says it has no move to use. Teach the Pokemon another move over it (or install the mod again) to get the slot back.

## Installing

From gen1recomp's mod manager, or download `gleaming_moveset-<version>.zip` and `gleaming_split-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip both into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Needs Gleaming Split 1.0.0 or newer: the lists are written for moves that are physical or special by themselves. With SPLIT turned off, the new moves follow their type like Crystal's.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
