# Gleaming Moveset

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's movesets for the original Pokemon Crystal: level-up, egg, TM and tutor lists written by role, and the newer moves those lists need. Needs [Gleaming Split](../gleaming_split/README.md).

**Work in progress, not released yet.** The plan is [docs/dev/moveset-plan.md](../../docs/dev/moveset-plan.md). What it does so far:

- **Wave Crash**, the first new move: Water, physical, 120 power, 100 accuracy, 10 PP; the user takes a quarter of the damage back (Crystal's recoil). It plays Waterfall's animation until it has its own.
- **Six moves with rules of their own** (no list teaches them yet; the lists come later). Each plays a Crystal move's animation until it has its own.
  - **U-turn** (Bug, physical, 70) and **Volt Switch** (Electric, special, 70): hit, then the user goes back if someone can take its place. Yours is replaced by your first able Pokemon in party order (there is no menu in the middle of a turn); a trainer sends in one that resists your Pokemon if it has one. No switch if the target fainted, the hit missed or did not affect, or the user is wild.
  - **Knock Off** (Dark, physical, 65): knocks away the target's held item, and hits 1.5 times as hard while it holds one. Not through a Substitute; Mail stays.
  - **Trick** (Psychic, status): swaps held items with the target. Fails if neither holds anything, against a Substitute, or with Mail.
  - **Bug Bite** (Bug, physical, 60): eats the target's Berry and gets what it does (HP, a cure, PP). Berry Juice is not a Berry.
  - **Sucker Punch** (Dark, physical, 70, 5 PP): moves first (like Quick Attack), but fails unless the target picked an attack this turn and has not moved yet.
  - Items your Pokemon lose to Knock Off or Trick are back when the battle ends. Your own Trick on a wild Pokemon is a real trade. A Berry eaten by Bug Bite is gone, as one its holder eats.
  - Trainers know when these are worth it: a Trick that would fail is never used, Knock Off and Bug Bite are favoured against an item or a Berry, Sucker Punch after an attack, and U-turn when your Pokemon have the upper hand.
- **Hail** (Ice, 10 PP): a fourth weather beside rain, sun and sandstorm. For five turns every mon that is not Ice-type loses a sixteenth of its max HP at the end of each turn, and Blizzard never misses. Rain Dance, Sunny Day and Sandstorm replace it, and it replaces them. It plays Blizzard's animation for now.
- **Toxic Spikes** (Poison, 20 PP): up to two layers on the foe's side. A mon that walks in on one layer is poisoned, on two badly poisoned. Flying-types float over them, Steel-types and a side under Safeguard are not poisoned, and a Poison-type that walks in takes them all away. Rapid Spin blows them away too. It plays Spikes' animation for now.
- **Trick Room** (Psychic, 5 PP, goes last): for five turns, the turn it is used included, the slower mon moves first among moves of the same priority. Quick Claw still works. Using it again while it lasts ends it. It plays Barrier's animation for now.
- Trainers use these three where they help: hail when it only hurts the other side, Toxic Spikes while you have Pokemon left to send in (never a third layer), Trick Room when their mon is the slower one.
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
