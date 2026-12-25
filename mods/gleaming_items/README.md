# Gleaming Items

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The modern battle items for the original Pokemon Gold, Silver and Crystal, with Gleaming Crystal's numbers. Installing the mod is the switch: there is no option.

Part of the [Modern Battle Mechanics Pack](../gleaming_pack_modern/README.md).

## What it changes

Twelve new held items. Each has its own name, words in the bag and price, and works on Gold, Silver and Crystal.

- **MUSCLE BAND**: physical moves deal 10% more.
- **WISE GLASSES**: special moves deal 10% more.
- **EXPERT BELT**: super effective moves deal 20% more.
- **LIFE ORB**: damaging moves deal 30% more; after a move that dealt damage, the holder loses a tenth of its max HP ("lost some of its HP!"). Magic Guard (Gleaming Abilities) spares it.
- **CHOICE BAND**: physical moves deal 50% more.
- **CHOICE SPECS**: special moves deal 50% more.
- **CHOICE SCARF**: Speed x1.5 in battle.
- **EVIOLITE**: Defense and Special Defense x1.5 while the holder can still evolve.
- **ASSAULT VEST**: special moves deal a third less to the holder.
- **FOCUS SASH**: at full HP, a hit that would knock the holder out leaves it 1 HP ("hung on using its FOCUS SASH!"). Used up, and back on the holder when the battle ends. Not through a substitute or Endure.
- **ROCKY HELMET**: a contact move that hits the holder costs the attacker a sixth of its max HP. Magic Guard spares it.
- **SHELL BELL**: after a move that dealt damage, the holder gets back an eighth of it.

The Choice items lock the holder on the first move it uses until it leaves the field; the battle menu refuses the others ("The CHOICE BAND allows only one move!") and, with every other move locked or out of PP, it Struggles. The Assault Vest refuses status moves the same way. Trainers' Pokemon follow the same rules: the AI only sees the moves they can use.

Physical or special is the move's category with Gleaming Split, its type's without. With Gleaming Menus, each has its own drawing in the bag, after its icon in the modern games; without it, Crystal's plain item icon.

## Where to buy them

- **HARD and ULTRA** (Gleaming Difficulty): the marts, by badges. From 3 badges MUSCLE BAND, WISE GLASSES, SHELL BELL (¥4,000) and EVIOLITE (¥2,000) at every general mart but Violet's and Azalea's; from 6 badges the other eight (¥4,000) at Goldenrod 3F, Celadon 5F and the Indigo Plateau; Laser phones to tell you (Elm without Gleaming Rivals).
- **Any difficulty** (Gleaming Frontier): the Battle Tower clerk's TRAINING shelf, 24 BP each.

With Gleaming Debug installed (a development tool), an Items tab on the debug menu's Mods page: All battle items (one of each in the bag) and No battle items.

## Installing

From gen1recomp's mod manager, or download `gleaming_items-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp, v0.4.7 or newer.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/items-plan.md](../../docs/dev/items-plan.md).
