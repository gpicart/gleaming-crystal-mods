# Modern UI Pack

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

One install for Gleaming Crystal's look in Pokemon Gold, Silver and Crystal: the text boxes, menus, party, PC boxes, Pokedex, Pokegear, battle HUD, trainer card, the evolution and the hatching. The pack has no code of its own. It asks for its members, and each member is still its own mod, switched on and off and updated on its own.

## Members

| Mod | What it does |
| --- | --- |
| [Gleaming UI](../gleaming_ui/README.md) (`gleaming_ui`) | Gleaming Crystal's look for Pokemon Gold, Silver and Crystal, the base: every box as a white card with rounded corners, the speaker's name on a tab, a highlighted YES/NO, and the pieces the other Gleaming UI mods draw with. |
| [Gleaming Menus](../gleaming_menus/README.md) (`gleaming_menus`) | Gleaming Crystal's menus for Pokemon Gold, Silver and Crystal: START opens a phone with an icon for each row, and the bag is a list of cards. |
| [Gleaming Party](../gleaming_party/README.md) (`gleaming_party`) | Gleaming Crystal's party menu for Pokemon Gold, Silver and Crystal: rows with icon, HP bar and status badge, a card for the picked Pokemon, and a summary with Info, Stats and Moves tabs. |
| [Gleaming Box](../gleaming_box/README.md) (`gleaming_box`) | Gleaming Crystal's PC boxes for Pokemon Gold, Silver and Crystal: the box as a grid with your party under it and a card for the picked Pokemon; pick a Pokemon up and put it down anywhere. Crystal's fourteen boxes stay. |
| [Gleaming Dex](../gleaming_dex/README.md) (`gleaming_dex`) | Gleaming Crystal's Pokedex for Pokemon Gold, Silver and Crystal: the list as rows with Crystal's icon, the number, the name and a ball once caught, and a card for the picked species. |
| [Gleaming Pokegear](../gleaming_pokegear/README.md) (`gleaming_pokegear`) | Gleaming Crystal's Pokegear for Pokemon Gold, Silver and Crystal, as an app: a clock home with the sky of the time of day and a dock for the map, the phone and the radio. |
| [Gleaming Battle](../gleaming_battle/README.md) (`gleaming_battle`) | Gleaming Crystal's battle HUD for Pokemon Gold, Silver and Crystal, on the flat screen and in the 3D battle of Gmarc's Gen 2 Voxel Mod: a card for each Pokemon, the moves and the weather, an INFO panel and the menu as coloured buttons. |
| [Gleaming Card](../gleaming_card/README.md) (`gleaming_card`) | Gleaming Crystal's trainer card for Pokemon Gold, Silver and Crystal: a licence with your picture, four rank stars and a band in the rank's colour, and the Badges card with Kanto's badges drawn; Records and Stats with Gleaming Records. |
| [Gleaming Moments](../gleaming_moments/README.md) (`gleaming_moments`) | Gleaming Crystal's story moments for Pokemon Gold, Silver and Crystal: an evolution and an egg hatching play Crystal's animation on a stage under a bar and close on a card of the new Pokemon. |
| [Gleaming Voxel](../gleaming_voxel/README.md) (`gleaming_voxel`) | Fixes for Gmarc's Gen 2 Voxel Mod on Pokemon Gold, Silver and Crystal: the 3 key, the labs' bookcases, Fly, seats and doors, and in 3D battles the move effects, Surf's water and a level arena. Without the voxel mod, only CUT's animation, which works in 2D too. |

## Gold and Silver

The pack and all ten members run on Pokemon Gold and Silver as on Crystal, so the pack installs there the same way. Gleaming Card's Records and Stats need Gleaming Records, which is for Crystal only.

## Installing

- **By hand:** download `gleaming_pack_look-<version>.zip` from the [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and drop it on gen1recomp's launcher. The launcher opens its Dependency Resolver with every member; press **Pull All Available** and keep the window open until the downloads finish: closing it pauses them.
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
