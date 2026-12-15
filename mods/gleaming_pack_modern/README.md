# Gleaming Pack: Modern Battles

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

One install for battles as in the later games in Pokemon Gold, Silver and Crystal: the physical/special split, newer moves and the Fairy type, abilities, natures, EVs, IVs and battle items. The pack has no code of its own. It asks for its members, and each member is still its own mod, switched on and off and updated on its own.

The plan is [docs/dev/packs-plan.md](../../docs/dev/packs-plan.md).

## Members

| Mod | What it does |
| --- | --- |
| [Gleaming Split](../gleaming_split/README.md) (`gleaming_split`) | The physical/special split for Pokemon Gold, Silver and Crystal: every move is physical or special by itself, with Counter, Mirror Coat, the AI and a category mark to match. |
| [Gleaming Moveset](../gleaming_moveset/README.md) (`gleaming_moveset`) | Gleaming Crystal's movesets for Pokemon Gold, Silver and Crystal: level-up, egg, TM and tutor lists written by role, and the newer moves they need. |
| [Gleaming Abilities](../gleaming_abilities/README.md) (`gleaming_abilities`) | The later games' abilities for Pokemon Gold, Silver and Crystal: each of the 251 Pokemon gets its abilities, hidden ones included. |
| [Gleaming Natures](../gleaming_natures/README.md) (`gleaming_natures`) | Natures for Pokemon Gold, Silver and Crystal: each Pokemon has one of the 25 natures of the modern games, which raises one stat by a tenth and lowers another. |
| [Gleaming EVs](../gleaming_evs/README.md) (`gleaming_evs`) | Modern EVs for Pokemon Gold, Silver and Crystal: 252 a stat and 510 in all in place of stat experience, Special Attack and Special Defense trained apart. |
| [Gleaming IVs](../gleaming_ivs/README.md) (`gleaming_ivs`) | Modern IVs for Pokemon Gold, Silver and Crystal: six individual values from 0 to 31 in place of the four DVs, HP and Special Defense with their own. |
| [Gleaming Items](../gleaming_items/README.md) (`gleaming_items`) | The modern battle items for Pokemon Gold, Silver and Crystal: Muscle Band, Wise Glasses, Expert Belt, Life Orb, the Choice items, Eviolite, Assault Vest, Focus Sash, Rocky Helmet and Shell Bell. |

## Gold and Silver

The pack installs on Pokemon Gold and Silver as on Crystal: all its members run there ([plan](../../docs/dev/gold-silver-ai-plan.md)).

## Installing

- **By hand:** download `gleaming_pack_modern-<version>.zip` from the [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and drop it on gen1recomp's launcher. The launcher opens its Dependency Resolver with every member; press **Pull All Available** and keep the window open until the downloads finish: closing it pauses them.
- **From the mod index:** install the pack, then open its actions in the mod manager and press **Check dependencies**, then **Pull All Available**. (gen1recomp 0.4.7 does not open that window by itself after an install from the index.)
- If a member is still missing afterwards, press **Check dependencies** again: the launcher lists what is left.

Every member comes from this repository's latest Release, the same zips as installing them one by one.

## Gold and Silver

The pack is for Crystal. Gleaming Abilities, Gleaming Natures, Gleaming EVs and Gleaming IVs also run on Pokemon Gold and Silver: there, install them one by one. A pack cannot ask for a member on Crystal only: gen1recomp 0.4.7's loader counts a dependency's games by generation, so on Gold a pack would still need the Crystal-only members and be left out.

## What it does not do

- It has no options and no save data, and it changes nothing in the game.
- Removing the pack leaves its members installed. Remove them one by one if you want them gone.
- Switching a member off is fine: the member stops, and the launcher marks the pack as needing it. The pack itself does nothing either way.
- A member's optional companions (another Gleaming mod it works with when present) are not part of the pack.
