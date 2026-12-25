# Postgame Content Pack

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

One install for more to do after the story in Pokemon Crystal: Trial Isle and its battle facilities, rematches and records. The pack has no code of its own. It asks for its members, and each member is still its own mod, switched on and off and updated on its own.

## Members

| Mod | What it does |
| --- | --- |
| [Gleaming Frontier](../gleaming_frontier/README.md) (`gleaming_frontier`) | Trial Isle for Pokemon Crystal: a tower of ten floors with bosses and a prize, the Battle Hall and the Battle Arcade. Battle Points won there and in Crystal's Battle Tower, spent in a BP shop on training items and what money cannot easily buy. |
| [Gleaming Rematch](../gleaming_rematch/README.md) (`gleaming_rematch`) | Rematches in Pokemon Crystal: a trainer you have beaten asks "Battle again?" and fights you again with the same team; after Red, the gym leaders fight again once a day. |
| [Gleaming Records](../gleaming_records/README.md) (`gleaming_records`) | Records for Pokemon Crystal: counters, marks, achievements with prizes and a COMPLETION page on the trainer card. |

## Installing

- **By hand:** download `gleaming_pack_postgame-<version>.zip` from the [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and drop it on gen1recomp's launcher. The launcher opens its Dependency Resolver with every member; press **Pull All Available** and keep the window open until the downloads finish: closing it pauses them.
- **From the mod index:** install the pack, then open its actions in the mod manager and press **Check dependencies**, then **Pull All Available**. (gen1recomp 0.4.7 does not open that window by itself after an install from the index.)
- If a member is still missing afterwards, press **Check dependencies** again: the launcher lists what is left.

Every member comes from this repository's latest Release, the same zips as installing them one by one.

## What it does not do

- It has no options and no save data, and it changes nothing in the game.
- Removing the pack leaves its members installed. Remove them one by one if you want them gone.
- Switching a member off is fine: the member stops, and the launcher marks the pack as needing it. The pack itself does nothing either way.
- A member's optional companions (another Gleaming mod it works with when present) are not part of the pack.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/packs-plan.md](../../docs/dev/packs-plan.md).
