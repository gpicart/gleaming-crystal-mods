# Gleaming Battle

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's battle HUD for the original Pokemon Crystal, in the 3D battle of [Gmarc's Gen 2 Voxel Mod](https://github.com/gmarcmods/gmarcs_gen2_voxel_mod). It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with.

**It does nothing without the voxel mod.** The cards are made for the 3D battle, the way Gleaming Crystal is meant to be played; on the flat screen the battle keeps Crystal's own HUD.

The plan is [docs/dev/ui-plan.md](../../docs/dev/ui-plan.md) (gleaming_battle, 4 pull requests; this is the first).

## What it changes

- **BATTLE HUD** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It changes at once.
- With GLEAMING, in a battle the voxel mod stages in 3D, each Pokemon's HP box is a card:
  - a navy bar with the name, the gender and, for a shiny Pokemon, a gold star;
  - the level and the HP bar under it, the bar in Crystal's green, yellow and red at Crystal's own thresholds, moving as Crystal's does;
  - on your Pokemon's card, its HP as numbers and a thin blue line of experience along the bottom;
  - a wild Pokemon you have caught before shows a small Poke Ball before its level;
  - the status (PSN, TOX, BRN, FRZ, PAR, SLP, and FNT at no HP) as a coloured badge over the card's top right corner. Crystal hides the level while a status is up; the card shows both.
- The foe's card is at the top left, yours at the right just over the menu, away from the foe.
- Before a trainer sends out its first Pokemon, its balls (and yours) sit on a short card of their own.
- The menu, the messages and the move box are still the voxel mod's for now.
- With CRYSTAL the voxel mod's own HUD is back.

## Installing

From gen1recomp's mod manager, or download `gleaming_battle-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. Install Gmarc's Gen 2 Voxel Mod from the mod manager too, and turn its 3D on. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer; checked with Gmarc's Gen 2 Voxel Mod 1.0.19.
- It takes over the voxel mod's HUD drawing (its `lib/GoldBattleHud.lua`, reached through the library that mod exports; permission `engine_internals`). If a newer voxel mod moves it, this mod logs why and the voxel mod's own HUD stays. If anything goes wrong while drawing a card, the voxel mod's own HUD takes over for the rest of the session.
- Gleaming Comforts' STAT TAGS for the foe are not shown on the cards yet (a later pull request draws them as pills); its other marks are unchanged.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
