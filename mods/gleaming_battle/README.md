# Gleaming Battle

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's battle HUD for the original Pokemon Gold, Silver and Crystal, on the flat screen and in the 3D battle of [Gmarc's Gen 2 Voxel Mod](https://github.com/gmarcmods/gmarcs_gen2_voxel_mod). It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with.

The cards are made for the 3D battle of the voxel mod, the way Gleaming Crystal is meant to be played, and the flat screen has them too.

Part of the [Modern UI Pack](../gleaming_pack_look/README.md).

## What it changes

- **BATTLE HUD** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It changes at once.
- With GLEAMING, in a battle the voxel mod stages in 3D, each Pokemon's HP box is a card:
  - a navy bar with the name (a species' own name in mixed case, "Sentret", with Crystal's lower-case letters; a nickname as you wrote it), the gender and, for a shiny Pokemon, a gold star;
  - the level and the HP bar under it, the bar in Crystal's green, yellow and red at Crystal's own thresholds, moving as Crystal's does;
  - on your Pokemon's card, its HP as numbers and a thin blue line of experience along the bottom;
  - a wild Pokemon you have caught before shows a small Poke Ball before its level;
  - the status (PSN, TOX, BRN, FRZ, PAR, SLP, and FNT at no HP) as a coloured badge over the card's top right corner. Crystal hides the level while a status is up; the card shows both.
- The foe's card is at the top left, yours at the right just over the menu, away from the foe.
- Before a trainer sends out its first Pokemon, its balls (and yours) sit on a short card of their own.
- On the flat screen the two cards stand in Crystal's HP boxes, as wide as those boxes so they keep off the Pokemon's pictures, even big ones like Onix or Lugia; the move box is no taller than Crystal's.
- The move box is a card at the bottom right, in place of the voxel mod's list and TYPE/ box, on the flat screen too:
  - each move with a stripe of its type's colour, the cursor, the name in mixed case ("Quick Attack") and its PP left; a move with no PP left or disabled is grey;
  - with [Gleaming Comforts](../gleaming_comforts/README.md)' EFFECTIVENESS on, its mark left of the PP (a green up arrow, a red down arrow, a grey x);
  - a navy tab over the card with the selected move's type as a pill, its power and its accuracy (`--` for none, and for a move that never misses), or "Disabled!"; on the flat screen the tab's line is a band across the card's top;
  - with [Gleaming Split](../gleaming_split/README.md) installed and SPLIT on, the move's category mark first on the tab (Gleaming Split and Gleaming Comforts then leave their own marks out of Crystal's box);
  - in 3D your card rises over the tab while the box is open.
- While the battle menu is up, a small square shows the weather: in 3D on the right side of the foe's card, beside its status; on the flat screen hanging under the right end of the foe's card, between the two Pokemon: rain, sun, sandstorm, the hail of [Gleaming Moveset](../gleaming_moveset/README.md) and the MIST of [Gleaming Daily](../gleaming_daily/README.md). The drawings are this mod's own; Crystal shows the weather only in its messages.
- The weather's animation plays on its line each turn ("Rain continues to fall."), as in the later games: Rain Dance's for rain, Sunny Day's for sun, Sandstorm's for the sand and, with Gleaming Moveset, Hail's. Also when a weather starts without a move (the day's weather of [Gleaming Daily](../gleaming_daily/README.md) at a battle's start, Drizzle); the day's MIST plays Mist's once, at the start, as it says nothing each turn. Cut to about a second, since it comes every turn; the sand's hits on each Pokemon no longer play Crystal's own sand animation on top. BATTLE SCENE OFF plays none. In 3D and on the flat screen.
- **INFO**: START on the battle menu (a "START Info" chip sits on the menu's edge) opens a panel over the battle, in 3D and on the flat screen. A card for each Pokemon shows its stat changes as pills ("Atk+2" on green, "Spd-1" on red; "No stat changes" when there are none) and the effects on it and on its side ("Confused", "Leech Seed", "Perish 2", "Reflect 3" with the turns left, "Spikes"...). The weather and its turns left are said in the message box: "Rain: 3 more turns." START, B or A closes it. It takes no turn.
- The battle menu is four coloured buttons, as in Gleaming Crystal: Fight (red), Pokémon (green), Pack (orange) and Run (blue), a gold outline round the picked one. In 3D they sit at the bottom right in place of the voxel mod's menu glass, with the "START Info" chip and, with Gleaming Comforts' LAST ITEM on, SELECT's item and how many are left ("Potion ×3") left of them. On the flat screen they fill the bottom in place of Crystal's boxes, the two chips on a row over them. A Contest's menu stays Crystal's on the flat screen.
- A small green arrow after a card's name says one of its stats is up, a red one that one is down; INFO tells which.
- **Level up**: after "grew to level", Crystal's box of the new stats is a card at the top right, in 3D and on the flat screen, in two pages as in Gleaming Crystal: first each stat (HP too, which Crystal's box leaves out) as it was with what it gained in green ("+2"), then, on A or B, the new stats; A or B again closes it. A jump of several levels at once shows the gains of them all.
- With [Gleaming Abilities](../gleaming_abilities/README.md) installed and ABILITIES on, when an ability's line comes up ("GYARADOS's Intimidate!") a purple tab with the ability's name hangs on that Pokemon's card (under the foe's card, over yours, at the left, away from the status badge) while the line and its effect are read; it is gone at the menu. INFO writes each Pokemon's ability on the right of its card's bar: yours always, the foe's once it has shown in this battle ("Ability ?" until then). In 3D and on the flat screen.
- The messages are still the voxel mod's (Crystal's on the flat screen).
- With CRYSTAL the voxel mod's own HUD is back.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has a Battle HUD card: the option, then rows that start a test battle as the debug menu's Battle page does (no black out, the world put back after it). **Wild battle** fights a shiny Sentret at your lead's level (the cards, the move box, the buttons, INFO); **Level-up** leaves your lead one point short of its next level against a level 2 Sentret, so one hit shows the level-up card; **Trainer battle** fights Falkner (a trainer's balls on the cards).

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal, in the 3D battle (Gmarc's Gen 2 Voxel Mod plays all three games) and on the flat screen. BATTLE HUD's second choice reads ORIGINAL there. Where this page says Crystal, read the game you play. Gleaming Abilities and Gleaming Split run on Gold and Silver too and show on the cards and the move box as on Crystal; Gleaming Comforts runs there too, so the move box shows effectiveness as on Crystal; Gleaming Debug is for Crystal only.

## Installing

From gen1recomp's mod manager, or download `gleaming_battle-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. Install Gmarc's Gen 2 Voxel Mod from the mod manager too, and turn its 3D on. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer; checked with Gmarc's Gen 2 Voxel Mod 1.0.19.
- It takes over the voxel mod's HUD drawing (its `lib/GoldBattleHud.lua`, reached through the library that mod exports; permission `engine_internals`). If a newer voxel mod moves it, this mod logs why and the voxel mod's own HUD stays. If anything goes wrong while drawing a card, the voxel mod's own HUD takes over for the rest of the session.
- Gleaming Comforts' EFFECTIVENESS is drawn on the move box's card; its STAT TAGS are left off the cards, which keep the Pokemon clear. In both cases it leaves its own out of Crystal's boxes while this mod draws the HUD.
- With Gleaming Abilities it reads the battle screen's queue as it advances (`advanceQueue` wrapped) to see the ability's line come up; nothing changes in what the screen does.
- On the flat screen it wraps the battle screen's `drawEnemyHud`, `drawPlayerHud` and `drawBottom` (the last while the move list or INFO is open, and for the chip at the menu), and the battle screen's `update` while INFO is open (nothing of the menu runs then). START comes in through the public `battle.menu_auxiliary` hook; SELECT stays Gleaming Comforts' LAST ITEM. With BATTLE HUD CRYSTAL, or after an error there (logged once), Crystal's box is back.
- The level-up card wraps the battle screen's `drawStatsBox` and `update` (the first A or B turns the page) and `Mon.gainExperience`, which keeps the stats from before the award in a table of its own, never on the Pokemon or in the save.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/ui-plan.md](../../docs/dev/ui-plan.md).
