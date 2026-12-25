# Gleaming Party

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's party menu, summary and move lists for the original Pokemon Gold, Silver and Crystal. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with.

Part of the [Modern UI Pack](../gleaming_pack_look/README.md).

## What it changes

- **PARTY MENU** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It changes at once.
- With GLEAMING the party list is one screen of its own:
  - a dark bar on top with a red PARTY chip and the question at its right ("Choose a Pokémon", "Use on which Pokémon?", "Move to where?");
  - your six Pokemon as rows: Crystal's icon, the name and gender, the status as a coloured badge (PSN, PAR, SLP, BRN, FRZ, FNT), the HP bar in Crystal's colours and the HP in numbers. The row under the cursor is lit, the one SWITCH holds is outlined, a fainted one is grey;
  - on the right, a card for the Pokemon under the cursor: its picture (with a gold star for a shiny), its types, its level, its held item and its four moves. An Egg's card shows the Egg and how close it is to hatching;
  - teaching a TM or HM, each row shows Able, Not able or Learned (it already knows the move) on a coloured label in place of the HP numbers.
- There is no CANCEL row: B leaves, as in the bag. With no Pokemon, A leaves too.
- The menu on a Pokemon (Stats, Switch, Move, Item, the field moves) and the messages are Crystal's boxes, cards with Gleaming UI's FRAME, over the card on the right.
- Every party list uses it: the field's, the bag's, a TM's, the battle's, the Day-Care's, the Move Tutor's.
- With CRYSTAL Crystal's own party list is back, CANCEL row included.
- **SUMMARY** GLEAMING (the default) or CRYSTAL, on the same page. With GLEAMING a Pokemon's STATS open a summary in the same look:
  - three tabs on the left, Info, Stats and Moves, in that order (left and right move between them); the open tab is wider and the bar on top carries the name and the level;
  - the Pokemon's picture on a card, with its status and Pokerus as badges;
  - **Info**: the name, gender and a gold star for a shiny, the species and its number, the types, the original trainer and the ID (with [Gleaming Natures](../gleaming_natures/README.md) installed, the nature under them, the stat it raises in red and the one it lowers in blue: "Adamant +Atk -SpA"), where, when and at what level it was met (hatched from an Egg, or met in a trade), the experience points and a bar of how far it is to the next level;
  - **Stats**: the five stats (with Gleaming Natures, the one the nature raises in red and the one it lowers in blue) with their DVs (a 15 in gold; with [Gleaming IVs](../gleaming_ivs/README.md) installed an IV column, a 31 in gold), Hidden Power's type (with Gleaming IVs installed, the one its IVs give), and a third column: Crystal's stat experience, or with [Gleaming EVs](../gleaming_evs/README.md) installed the six EVs and their total out of 510; under them the held item and what it does. With [Gleaming Abilities](../gleaming_abilities/README.md) installed and ABILITIES ON, the ability takes that place, as in Gleaming Crystal: its name, a purple Hidden pill for a hidden one, and its line (the held item is still on the Moves page);
  - **Moves**: the four moves, each with a stripe of its type, its name and PP, its type, power and accuracy, and with [Gleaming Split](../gleaming_split/README.md) installed its category's mark (as in battle); under them the move's description and the held item. A (or SELECT) puts a cursor on the moves: A picks one up and A again swaps it with the one under the cursor, B takes the cursor away. Left and right go to the next Pokemon while the cursor is on, as in Crystal;
  - the party menu's MOVE opens this page with its cursor, and B goes back to the party;
  - an Egg shows its picture and how close it is to hatching;
  - with [Gleaming Dex](../gleaming_dex/README.md) installed, the foot of Info and Stats says `START Dex` whenever START opens the species' Pokedex entry (that mod's helper; the item's description keeps two lines then).
- With CRYSTAL Crystal's summary is back, pages in Crystal's order.
- With SUMMARY GLEAMING the move lists look like the Moves page too, over the whole screen:
  - **learning a fifth move**, on the field and in battle: a green Learn tile, "Forget which?", the four moves and the new one on a green row with a "+" under them, the picked move's description;
  - **the Move Deleter** in Blackthorn: a red Forget tile, "Which move?", "A Forget";
  - **an Ether's or a PP Up's pick**: a blue PP tile, "Restore which?", "A Restore".
  The questions before and after them are Crystal's boxes, and the buttons are Crystal's.
- Names are written in mixed case, in the game's own font: the Pokemon, their moves and items, the trainer, and the menu on a Pokemon ("Stats", "Switch", "Cut"). A name you typed with lower case stays as you typed it.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has a Party card: the two options, then rows that open each screen over the menu. **Sample party** puts six Pokemon in the party that show every kind of row (a shiny, a poisoned one with Pokerus and an item, a sleeping one, a fainted one, one with four moves, an Egg). **Party menu** and **Summary** open those screens; **Learn a move** has the first Pokemon learn a move it does not know (the forget list, with four moves); **Move Deleter** and **PP pick** open those lists for it (nothing is deleted or restored).

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: the party list, the summary and the move screens. Which Pokemon can learn a TM is the game's own, read from the ROM. PARTY MENU's and SUMMARY's second choice reads ORIGINAL there. Where this page says Crystal, read the game you play. Gleaming Comforts runs there too, so RELEARN and CAN EVOLVE are there as on Crystal; Gleaming Debug is for Crystal only, so the debug tab is not.

## Installing

From gen1recomp's mod manager, or download `gleaming_party-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- It draws the engine's party list in place of Crystal's (`PartyMenu:drawPanel`, `count` and `isCancel`; permission `engine_internals`). Another mod that draws on that screen through the same function is not seen while PARTY MENU is GLEAMING. If anything goes wrong while drawing, Crystal's screen is drawn instead and the reason is logged.
- The summary draws the engine's `SummaryMenu:drawPanel` in place of Crystal's and changes the page order in `turnPage`; A and SELECT on the Moves page open the move cursor (`update`); the cursor, the swap and B are the engine's own. The move lists draw `MoveDeleter:draw` and, in battle, `ForgetMoveList.draw` in place of Crystal's; which list is which is told by wrapping `Game2:learnMoveOn`, `World:chooseMoveToDelete` and `MoveDeleter.new`. With Gleaming EVs, its own EV view on the blue page (SELECT) is not needed: the Stats page shows the EVs. In the 3D battle of Gmarc's Gen 2 Voxel Mod, which lays the battle's bottom on glass and cuts its white out, the battle's forget list is drawn after `BattleState:drawWidescreen` (wrapped at `game.ready`, outside the voxel mod's wrap), over the whole screen, with the HP boxes and the message box hidden for that frame.
- Gleaming Comforts' RELEARN list is drawn in this mod's look (a blue Remind tile, five rows, a "3/9" counter) while SUMMARY is GLEAMING; its input stays Comforts'.
- Gleaming Comforts' CAN EVOLVE shows as a small orange arrow after the name, where the row has room.
- With [Gleaming Unlocks](../gleaming_unlocks/README.md) installed, the Stats page keeps back the IV/DV and EV columns and the EV total until you have its STAT SCOPE, and Hidden Power's type (a grey ??? pill) until its TYPE PRISM.

## For other mods

A mod that marks a row draws its mark itself, at the place this one leaves after the name:

```lua
local party = mod.find("gleaming_party")
if party and party.exports.addRowMark then
  party.exports.addRowMark(function(place)
    -- place = { slot, mon, menu, x, y, room }, in pixels of the 160x144 screen
  end)
end
```

`exports.on()` says whether PARTY MENU is GLEAMING now, `exports.summaryOn()` whether SUMMARY is.

A mod with a list of moves of its own (a move reminder) can have it drawn the same way while `exports.movesScreenOn()` is true, from its screen's draw, over the 160x144 screen:

```lua
party.exports.drawMoveList({
  mode = "reminder", mon = mon,
  moves = { "EMBER", "LEER", ... },  -- every move of the list, by id
  cursor = 3,                        -- the picked one, 1-based in the list
  offset = 0,                        -- the first row shown, 0-based
})
```

It shows `exports.movesRows` (5) rows at a time, with each move's full PP, a "3/9" counter and arrows where there is more.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/ui-plan.md](../../docs/dev/ui-plan.md).
