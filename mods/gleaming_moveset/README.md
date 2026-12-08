# Gleaming Moveset

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's movesets for the original Pokemon Crystal: level-up, egg, TM and tutor lists written by role, and the newer moves those lists need. Needs [Gleaming Split](../gleaming_split/README.md).

**Work in progress, not released yet.** The plan is [docs/dev/moveset-plan.md](../../docs/dev/moveset-plan.md). What it does so far:

- **Wave Crash**, the first new move: Water, physical, 120 power, 100 accuracy, 10 PP; the user takes a quarter of the damage back (Crystal's recoil). It plays Waterfall's animation until it has its own.
- **Hail** (Ice, 10 PP): a fourth weather beside rain, sun and sandstorm. For five turns every mon that is not Ice-type loses a sixteenth of its max HP at the end of each turn, and Blizzard never misses. Rain Dance, Sunny Day and Sandstorm replace it, and it replaces them. It plays Blizzard's animation for now.
- **Toxic Spikes** (Poison, 20 PP): up to two layers on the foe's side. A mon that walks in on one layer is poisoned, on two badly poisoned. Flying-types float over them, Steel-types and a side under Safeguard are not poisoned, and a Poison-type that walks in takes them all away. Rapid Spin blows them away too. It plays Spikes' animation for now.
- **Trick Room** (Psychic, 5 PP, goes last): for five turns, the turn it is used included, the slower mon moves first among moves of the same priority. Quick Claw still works. Using it again while it lasts ends it. It plays Barrier's animation for now.
- Trainers use these three where they help: hail when it only hurts the other side, Toxic Spikes while you have Pokemon left to send in (never a third layer), Trick Room when their mon is the slower one.
- **MOVESETS** option: `GLEAMING` (default) or `CRYSTAL`. With `GLEAMING`, Feraligatr learns Wave Crash at level 54; with `CRYSTAL`, every list is Crystal's own. It takes effect at once, no restart. The new moves exist either way.

- **Crystal's own moves on modern numbers** (with `GLEAMING`): the lists were written for the later games' numbers, so 40 of Crystal's moves take them.

  | Move | Now |
  | --- | --- |
  | Tackle | 40 power, 100% |
  | Vine Whip | 45 power, 25 PP |
  | Leech Life | 80 power, 10 PP |
  | Lick | 30 power |
  | Rock Smash | 40 power |
  | Rapid Spin | 50 power |
  | Fire Spin | 35 power, 85% |
  | Giga Drain | 75 power, 10 PP |
  | Dig | 80 power |
  | Pin Missile | 25 power, 95% |
  | Crabhammer | 100 power, 90% |
  | Hi Jump Kick | 130 power, 10 PP |
  | Outrage, Thrash, Petal Dance | 120 power, 10 PP |
  | Zap Cannon | 120 power |
  | Flamethrower, Ice Beam, Thunderbolt, Surf | 90 power |
  | Fire Blast, Blizzard, Thunder, Hydro Pump | 110 power |
  | Disable, Glare, Scary Face | 100% |
  | Toxic, Wrap, Thunder Wave | 90% |
  | Swagger | 85% |
  | Absorb | 25 PP |
  | Mega Drain | 15 PP |
  | Swords Dance, Barrier, Growth | 20 PP |
  | Waterfall | may make the foe flinch (20%) |
  | Crunch | may lower Defense (20%) instead of Special Defense |
  | Acid | may lower Special Defense (10%) instead of Defense |
  | String Shot | lowers Speed by two stages |

  Only numbers change: Growth still raises Special Attack alone, Rapid Spin does not raise Speed, Low Kick is not by weight, and the healing moves keep Crystal's PP. With `CRYSTAL`, every move has Crystal's numbers again. A Pokemon's PP follow at the next full heal.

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
