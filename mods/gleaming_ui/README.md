# Gleaming UI

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's look for the original Pokemon Gold, Silver and Crystal, the base. Nine more mods stand on it, each needing this one: [Menus](../gleaming_menus/README.md), [Party](../gleaming_party/README.md), [Box](../gleaming_box/README.md), [Dex](../gleaming_dex/README.md), [DexNav](../gleaming_dexnav/README.md), [Pokegear](../gleaming_pokegear/README.md), [Battle](../gleaming_battle/README.md), [Card](../gleaming_card/README.md) and [Moments](../gleaming_moments/README.md).

Part of the [Modern UI Pack](../gleaming_pack_look/README.md).

## What it changes

- **FRAME** GLEAMING (the default) or CRYSTAL, on the mod's own page under START > MODS.
- With GLEAMING every box Crystal draws with a frame is a card: white, with rounded corners, a thin navy outline and a soft shadow, inside the box's own place, with the world showing at the corners. That is the dialogue box, YES/NO, START, the marts and their lists, the PC, the battle's boxes and every other framed box.
- The dialogue box's "more" arrow is a small blue triangle inside the card, blinking as Crystal's does.
- A screen that tints its boxes keeps its colour: a box over the Pokegear stays on the Pokegear's cream paper. With the OPTION screen's grey colour modes the card takes the screen's own shades.
- With CRYSTAL the boxes are Crystal's, in whichever frame the OPTION screen's FRAME picked. The change shows at once, with no restart.
- The battle's HP boxes are not framed boxes and do not change here.
- With GLEAMING the picked answer of a YES/NO box sits on a soft yellow highlight, under Crystal's cursor, and the answers are written in mixed case (Yes and No, Heal and Cancel), like Gleaming.
- **SPEAKER TAB** (on by default): who speaks shows on a small dark tab over the dialogue box's top edge. About 290 of Crystal's lines start with a name and a colon ("ELM: ", "BUENA: ", your own name): the name moves to the tab and leaves the line, page by page, so a page where no one is named has no tab. A trainer who talks to you shows their class and name (YOUNGSTER MIKEY). Everyone else, Crystal never names, so they get no tab. Off, the names stay in the text as in Crystal. The tab shows with either FRAME.
- **MENUS** GLEAMING (the default) or CRYSTAL. With GLEAMING every menu in a box gets the YES/NO's soft yellow highlight on the row the cursor is on, under Crystal's cursor, and its rows in mixed case, every word with a capital (Withdraw Item, Bill's PC, Soda Pop  ¥300, Turn Off). PC, HP, PP, TM, HM, ID and OT stay in capitals, a word with a digit (B1F) or with small letters already stays as it is, and PKMN reads Pokémon where the box has room for it (Withdraw Pokémon; Move PKMN W/O Mail keeps Crystal's PKMN). The player's and the rival's names are in the rows already written, so they change too (Chris's PC). That is a script's menu (the vending machines, the Game Corner's counters, Earl's blackboard), the Pokemon Center's PC and every menu of Bill's PC, the item PC and the MAILBOX, GIVE / TAKE, the mail's menu, Buena's password and prizes, the elevator, DECORATION, and the YES/NO boxes of the Day-Care, the trades, the Bug-Catching Contest and the move deleter. A box with no cursor is drawn as it came: the game's lines are not touched, and the Battle Tower's level picker, a single row with arrows, stays Crystal's. CRYSTAL draws them all as Crystal does. The change shows at once.
- The other Gleaming mods' scrolling menus on the right (Gleaming Natures' tea, Gleaming IVs' Hyper Trainer, Gleaming Exp's candy sizes without FRAME GLEAMING, Gleaming Moveset's egg-move tutor, Gleaming House's Nora, advisor, counters, Day-Care and pen) are this mod's kit.ListBox when it is installed, drawn as the box menus above; without it each mod draws its own copy, as Crystal would.
- **SIGN** GLEAMING (the default) or CRYSTAL, on Crystal only (Gold and Silver have no sign). When you walk into a new place, Crystal's wooden board at the bottom of the screen becomes a small white card that slides up from the bottom: a chip in the colour of the kind of place with its little drawing (orange with a house for a town, green with a tree for a route, brown with a mountain for a cave, purple with a building for a tower or the ruins, blue with waves for the sea's routes 19, 20, 21, 40 and 41) and the name in mixed case (Route 29, Lake of Rage). Ilex Forest, a cave to the game, is green. The sign shows in the same places and for the same time as Crystal's, and a dialogue box hides it as it hides the board. With Gmarc's Gen 2 Voxel Mod the card shows over the 3D view too. CRYSTAL keeps the board. The change shows at once.

## For other mods

The other Gleaming UI mods draw with the pieces this mod exports, and so do the marks other mods add to Crystal's screens when they want to match:

    local ui = mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if kit then
      local Draw, Palette = kit.Draw, kit.Palette
      local list = {}
      Draw.card(list, 8, 8, 64, 24)                      -- a card in pixels
      Draw.pill(list, "Fire", 12, 12, Palette.type("FIRE"))
      Draw.hpBar(list, 12, 26, 48, 30, 52)
      Draw.list(list)                                     -- in love.draw
    end

- `kit.SmallFont`: the small font, seven pixels high (`width`, `fit`, `print`).
- `kit.Palette`: the colours (`COL`, `STATUS`, `TYPES`, `type(t)`, `hp(frac)`, `inkOn(c)`, `tint(c, parts)`).
- `kit.Card`: the card (`drawPixels(x, y, w, h, colours)`, `drawTiles(tx, ty, tw, th, colours)`).
- `kit.Draw`: the draw list and its pieces: `card`, `pill`, `typePill`, `badge`, `hpBar`, `bar` (the dark top bar), `button`, `fit`, `gender`, `statusKey`, and `list` to draw it.
- `kit.frameOn()`: whether FRAME is GLEAMING now.
- `kit.tabOn()`: whether SPEAKER TAB is on now.
- `kit.menusOn()`: whether MENUS is GLEAMING now.
- `kit.ListBox`: the scrolling menu on the right of the screen, over the text box: `ListBox.new(game, { labels, money, start, visible, onDone = function(index) end })`, or `ListBox.ask(game, S, vm, text, labels, opts)` from a script's mod command (the question in the text box, the row chosen back, 0 on B). Drawn as the box menus while MENUS is GLEAMING. A mod keeps its own copy for when this one is missing.
- `kit.Menus.style(Patch, Class, method, on)`: a screen of another mod drawn with Chrome's boxes, prints and cursor goes through the box menus' look (`method` defaults to "draw"); `kit.Menus.label(text, room)` is a row's label in mixed case.
- `kit.Speaker.as(name, fn, ...)`: runs `fn(...)` with the tab armed with `name` for the dialogue box it opens, for a mod's own lines (a line that starts with "NAME: " needs nothing).
- `kit.KIT`: the kit's version, 2 (2 added `menusOn`, `ListBox` and `Menus`).

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has a UI card: the options, then rows that open a real dialogue box over the menu: **Named line** (ELM's line, with his tab), **Page by page** (the player named on some pages only), **Trainer** (the longest trainer tab Crystal has, PKMN TRAINER RED) and **YES/NO** (a question, to see the highlight); **Map sign** closes the menu and puts up the sign of the place you are in (Crystal only). **Names found** counts the paragraphs of your ROM's texts that start with a name, **Kit** shows the kit's version.

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: the cards, the YES/NO highlight and the speaker tab (Gold and Silver's lines name their speaker the same way, ELM: and the rest; BUENA is Crystal's only). FRAME's second choice reads ORIGINAL there, and keeps the game's own frame. Where this page says Crystal, read the game you play. Gleaming Debug is for Crystal only, so there is no UI tab in its menu on Gold and Silver.

## Installing

From gen1recomp's mod manager, or download `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- It changes how the engine's `Font.drawBox`, `Chrome.paletteBox`, the dialogue box (`TextBox.new` and its drawing) and the YES/NO box's drawing work (permission `engine_internals`: no hook reaches them); the trainers' tab rides the public `script.command` hook. Another mod that redraws the boxes the same way: use one or the other.
- [Gmarc's Gen 2 Voxel Mod](https://github.com/gmarcmods/gmarcs_gen2_voxel_mod): in 3D that mod draws its own frame and skips the end of the engine's world draw, so a Pokemon's picture window (the starters on Elm's table), the map's name sign, the poison step's flash and a script's fade did not show. With this mod installed they are drawn over the 3D frame, as in 2D. In 2D, or without the voxel mod, nothing changes.
- Every other mod of this repository works beside it. Gleaming Comforts' marks are drawn in Crystal's font, as before.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/ui-plan.md](../../docs/dev/ui-plan.md), [docs/dev/screens-rest-plan.md](../../docs/dev/screens-rest-plan.md).
