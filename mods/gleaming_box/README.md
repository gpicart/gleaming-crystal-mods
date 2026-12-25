# Gleaming Box

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's PC boxes for the original Pokemon Gold, Silver and Crystal. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with.

Part of the [Modern UI Pack](../gleaming_pack_look/README.md).

## What it changes

- **PC BOXES** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It changes at once.
- With GLEAMING, BILL's PC's WITHDRAW, DEPOSIT and MOVE open one screen (DEPOSIT with the cursor on your party):
  - a dark bar on top with the box's tile (◀ the name ▶), how full it is ("16/20") and SELECT's mode on a pill;
  - the box as a grid of twenty cells, five by four, with Crystal's icons; an empty cell is a small dot;
  - your party as a strip of six under it, with how many you carry;
  - on the right, a card for the Pokemon under the cursor: its name and gender, its picture (with a gold star for a shiny), its types and level, its held item and its four moves. An Egg's card shows the Egg and how close it is to hatching. On the box's name, the card shows the box and how many it holds.
- Moving around: the arrows move the cursor over the grid, the party strip and the box's name; left and right on the name show the other boxes. Looking at another box does not change Crystal's current box: CHANGE BOX on the PC's menu still does that, with its save.
- **SELECT** changes the mode, shown on the pill and in the cursor's colour; the screen remembers the last one. Not while something is in hand.
  - **Menu** (red, the default): A opens the Pokemon's menu over the card. In the box: Withdraw (to the end of the party), Summary, Switch, Item, Release, Cancel; in the party, Deposit (to the end of the box shown) in place of Withdraw.
  - **Swap** (blue): A picks a Pokemon up at once.
  - **Item** (orange): the Pokemon holding nothing are dimmed; A picks up a Pokemon's held item and A on another Pokemon gives it, the two items swapping if it held one. An Egg holds nothing, and a letter (MAIL) only moves through the party's MAIL.
- Moving a Pokemon (Swap, or the menu's Switch): it floats over the cursor and the card stays on it; A puts it down. On another Pokemon the two swap places; on an empty place it goes there (at the end of the box or the party: Crystal's boxes have no gaps). It can go to another box by way of the name. B puts it back where it was; with nothing in hand, B leaves.
- **Summary** opens the summary (Crystal's, or Gleaming Party's with it installed) over the box or the party, left and right walking through it; the cursor comes back on the Pokemon it ended on.
- **Release** asks first, NO picked; an Egg is never released, nor the last Pokemon that can fight, nor a party Pokemon holding MAIL. Then the Pokemon's cry and the PC's goodbye.
- **Item** on a party Pokemon is Crystal's own GIVE / TAKE (or its MAIL); on a boxed one, Move (into the cursor's hand) and Bag (into the bag) when it holds something, or Give (the bag as a chooser; no key items, no MAIL in a box).
- **The box's menu**: A on the box's name opens Change, Rename and Colour.
  - **Change**: the fourteen boxes as a list; the grid shows the box under the list's cursor at once. A stays there, B goes back to the box that was shown. Crystal's current box (where caught Pokemon go) is still set by CHANGE BOX on the PC's menu, with its save.
  - **Rename**: Crystal's own naming screen for a box (eight letters); B or an empty name keeps the old one. With Gleaming Menus' NAMING GLEAMING the screen shows the box's name and its colour.
  - **Colour**: twelve colours for the box's tile (Green, Red, Orange, Yellow, Lime, Teal, Blue, Navy, Purple, Pink, Brown, Grey), shown as you move on the list. The colours are this mod's own data in your save; without the mod they are simply not used.
- The lines are Crystal's own, with the names in mixed case ("Took Miracleberry from Spinarak.").
- Crystal's rules stay, with Crystal's lines: the last Pokemon that can fight never leaves the party, a Pokemon holding MAIL never goes into a box, a box holds twenty and the party six. A Pokemon going into a box is healed and gets its PP back; one coming out is healed, as Crystal's WITHDRAW does.
- With CRYSTAL, Crystal's own lists are back.
- **FULL BOX** NEXT (the default) or CRYSTAL: with NEXT, a catch with a full party and a full current box goes to the next box with room (after Box 14, Box 1), which becomes the current box, and a line after "sent to BILL's PC" says so ("Box1 was full. It went to Box2."). A catch that fills the box moves the current box on at once ("Box3 is full now. Next: Box4."), so Bill never calls about a full box while another has room. The Bug-Catching Contest's catch and the box room scripts ask about follow the same box, and so do the gifts Gleaming Comforts' GIFTS TO PC sends to the PC with a full party (Bill's Eevee into Box2 when Box1 is full). With every box full, Crystal's "The POKéMON BOX is full" stays. CRYSTAL keeps Crystal's rule: no ball until a PC's CHANGE BOX.
- **START BOX** ON (the default) or OFF: a BOX row in START, under POKéGEAR (under POKéMON before you have the Pokégear), that opens the boxes anywhere, as in Gleaming Crystal. With PC BOXES CRYSTAL it opens Crystal's own Bill's PC. There is no row before you have a Pokemon, nor in the Bug-Catching Contest. With Gleaming Menus' phone it wears the phone's violet box icon. OFF keeps Crystal's rule: the boxes only at a PC.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has a Boxes card: the option, then four rows. **Sample boxes** fills box 1 with seventeen Pokemon that show every kind of cell and card (a shiny holding Leftovers, an Egg, two more holding items), box 2 with twenty and box 3 with one. **Open boxes** opens the screen on Crystal's current box and **Open on party** with the cursor on the party. **Colours** puts every box back to green.

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: the box grid, the party strip, the card, FULL BOX and START's BOX row. PC BOXES' and FULL BOX's second choice reads ORIGINAL there. Where this page says Crystal, read the game you play. Gleaming Comforts runs there too, so GIFTS TO PC and FULL BOX work together as on Crystal; Gleaming Debug is for Crystal only, so its tab is not on Gold and Silver.

## Installing

From gen1recomp's mod manager, or download `gleaming_box-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- The boxes are the engine's: Crystal's fourteen boxes of twenty, in the save as they always were. Removing the mod leaves every Pokemon where it is.
- It opens its screen from the PC's menu by wrapping `PcMenu:choose` (permission `engine_internals`) for the WITHDRAW, DEPOSIT and MOVE rows; any other row, one added by another mod included, is the engine's. The screen is the engine's `BoxMenu` with its own input and drawing, so the sounds, Crystal's lines and the message boxes are the engine's; the yes/no, the summary, the bag, GIVE / TAKE and MAIL are the engine's own screens.
- FULL BOX wraps `BattleState:currentBox` (the ball's gate, the catch and the "box just filled" test all ask it), `BattleState:sentToPcText`, `World:readVar` (BOXSPACE) and `BugContest.collectCaughtMon`.
- START's BOX row is added through the `ui.start_menu.items` hook, so other mods' rows stay.
- Another mod that changes Crystal's WITHDRAW, DEPOSIT or MOVE lists is not seen while PC BOXES is GLEAMING.

## For other mods

`exports.on()` says whether PC BOXES is GLEAMING now. `exports.open(game, { party = true })` opens the screen over the game (on the party with `party`). `exports.openAnywhere(game)` does what START's BOX row does.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/dex-dexnav-box-plan.md](../../docs/dev/dex-dexnav-box-plan.md).
