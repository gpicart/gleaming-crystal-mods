# Gleaming Box

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's PC boxes for the original Pokemon Crystal. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with.

The plan is [docs/dev/dex-dexnav-box-plan.md](../../docs/dev/dex-dexnav-box-plan.md) (gleaming_box, 4 pull requests; this is the first).

## What it changes

- **PC BOXES** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS. It changes at once.
- With GLEAMING, BILL's PC's WITHDRAW, DEPOSIT and MOVE open one screen (DEPOSIT with the cursor on your party):
  - a dark bar on top with the box's tile (◀ the name ▶) and how full it is ("16/20");
  - the box as a grid of twenty cells, five by four, with Crystal's icons; an empty cell is a small dot;
  - your party as a strip of six under it, with how many you carry;
  - on the right, a card for the Pokemon under the cursor: its name and gender, its picture (with a gold star for a shiny), its types and level, its held item and its four moves. An Egg's card shows the Egg and how close it is to hatching. On the box's name, the card shows the box and how many it holds.
- Moving around: the arrows move the cursor over the grid, the party strip and the box's name; left and right on the name show the other boxes. Looking at another box does not change Crystal's current box: CHANGE BOX on the PC's menu still does that, with its save.
- Moving a Pokemon: A picks it up (it floats over the cursor and the card stays on it), A again puts it down. On another Pokemon the two swap places; on an empty place it goes there (at the end of the box or the party: Crystal's boxes have no gaps). It can go to another box by way of the name. B puts it back where it was; with nothing in hand, B leaves.
- Crystal's rules stay, with Crystal's lines: the last Pokemon that can fight never leaves the party, a Pokemon holding MAIL never goes into a box, a box holds twenty and the party six. A Pokemon going into a box is healed and gets its PP back; one coming out is healed, as Crystal's WITHDRAW does.
- With CRYSTAL, Crystal's own lists are back.

Coming in the next pull requests: SELECT's modes (swap, item) and a Pokemon's menu (summary, release, item); the box's menu (change, rename, a colour per box).

## Installing

From gen1recomp's mod manager, or download `gleaming_box-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- The boxes are the engine's: Crystal's fourteen boxes of twenty, in the save as they always were. Removing the mod leaves every Pokemon where it is.
- It opens its screen from the PC's menu by wrapping `PcMenu:choose` (permission `engine_internals`) for the WITHDRAW, DEPOSIT and MOVE rows; any other row, one added by another mod included, is the engine's. The screen is the engine's `BoxMenu` with its own input and drawing, so the sounds, Crystal's lines and the message boxes are the engine's.
- Another mod that changes Crystal's WITHDRAW, DEPOSIT or MOVE lists is not seen while PC BOXES is GLEAMING.

## For other mods

`exports.on()` says whether PC BOXES is GLEAMING now. `exports.open(game, { party = true })` opens the screen over the game (on the party with `party`).
