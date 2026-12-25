# Hard Mode Pack

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

One install for a harder game in Pokemon Gold, Silver and Crystal: a smarter trainer AI, HARD and ULTRA bosses, and trainers that rise to your level. The pack has no code of its own. It asks for its members, and each member is still its own mod, switched on and off and updated on its own.

## Members

| Mod | What it does |
| --- | --- |
| [Gleaming AI](../gleaming_ai/README.md) (`gleaming_ai`) | A trainer AI for Pokemon Gold, Silver and Crystal that plays better: the game's own, IMPROVED or SHARP in the options. |
| [Gleaming Difficulty](../gleaming_difficulty/README.md) (`gleaming_difficulty`) | Hard and Ultra for Pokemon Gold, Silver and Crystal: trained bosses and a sharper trainer AI. |
| [Gleaming Scaling](../gleaming_scaling/README.md) (`gleaming_scaling`) | Level scaling for Pokemon Gold, Silver and Crystal: the leaders', the rival's and, if you want, every trainer's Pokemon rise to your team's level. |
| [Gleaming Runs](../gleaming_runs/README.md) (`gleaming_runs`) | Run rules picked at NEW GAME and kept with the save: a Nuzlocke, a challenge, a randomizer and ANY STARTER, all off by default. |

It also needs Gleaming EVs ([`gleaming_evs`](../gleaming_evs/README.md)), which another member needs: the launcher can only offer the pack's own dependencies, one level, so the pack lists it too. It is not counted as a member.

## Gold and Silver

The pack installs on Pokemon Gold and Silver as on Crystal: all its members run there ([plan](../../docs/dev/gold-silver-ai-plan.md)). On Gold and Silver, Gleaming Difficulty's written teams keep their Crystal moves (see its README).

## Installing

- **By hand:** download `gleaming_pack_challenge-<version>.zip` from the [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and drop it on gen1recomp's launcher. The launcher opens its Dependency Resolver with every member; press **Pull All Available** and keep the window open until the downloads finish: closing it pauses them.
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
