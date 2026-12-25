# Gleaming Menus

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's menus for the original Pokemon Gold, Silver and Crystal. It needs [Gleaming UI](../gleaming_ui/README.md), the base of every Gleaming UI mod.

The plan is [docs/dev/ui-plan.md](../../docs/dev/ui-plan.md) (gleaming_menus, 7 pull requests, all in: 1.0.0). The pockets and the sorting are in [docs/dev/helpers-plan.md](../../docs/dev/helpers-plan.md); the new game's screens in [docs/dev/screens-rest-plan.md](../../docs/dev/screens-rest-plan.md).

## What it changes

- **START MENU** PHONE (the default) or LIST, on the mod's own page under START > MODS (and in OPTIONS > Look). All nine of the mod's options sit there and take effect at once or on the next opening. A change shows the next time START opens.
- With PHONE, START opens a phone on the right of the screen, over the map:
  - a bar on top with the day and the game's clock (24-hour);
  - the name of the row under the cursor, and under it an icon for each row of Crystal's menu, three a row: Pokedex, Pokemon, Pack, Pokegear, your card, Save, Option, Mods and Quit. A row only shows once Crystal shows it (the Pokedex after Oak gives it, and so on);
  - the arrows move round the grid, A opens the row, B and START close the phone;
  - **SELECT** picks the icon under the cursor up (blue frame, "Move" at the bottom left); the arrows carry it, the others shift; SELECT or A puts it down, B puts everything back. The order is kept in your save for every START; a row that appears later lands at the end;
  - in the Bug Contest the phone shows what you caught and your balls over the icons, as Crystal's menu does;
  - QUIT asks YES/NO first, as Crystal's QUIT does.
- A row another mod adds to START gets a grey icon with its first letter, or its own drawing if that mod gives one (an `icon` field on the row: the name of one of this mod's drawings, or sixteen strings of sixteen characters, `#` for white). A `mixedLabel` field gives the title the phone shows over the grid ("DexNav"); without one, the label in mixed case.
- With LIST, START is Crystal's own menu, in Crystal's order.
- **BAG** GLEAMING (the default) or CRYSTAL, on the same page. It changes at once, even with the bag open.
- With GLEAMING the bag is a list of cards:
  - a dark bar on top with a tile for each of Crystal's pockets (Items, Balls, Key items, TM/HM); the open one is wider and says its name. Left and right change the pocket, as in Crystal;
  - a card for each item, five in view: the item's drawing on a slate tile, its name, how many you have at the right and its description in two lines under it. Crystal has no item pictures, so every item of Crystal's bag has a 16x16 drawing of its own after its icon in the modern games (the evolution stones with their element inside, the GS Ball gold with its letters), and so do the items the other Gleaming mods add (ZINC, FRESH MOCHI, ABILITY CAP and PATCH, BOTTLE and GOLD CAP, MACHO BRACE and the six Power items, CANDY JAR, TREE MALLET, Gleaming Unlocks' key items, Gleaming Items' twelve battle items); the items that exist only in Crystal, and the mods' own key items, are drawn in the same style. The machines keep a disc shaded in their move's type colour. An item of another mod gets the drawing of its kind on a coloured tile: medicine, Berry, TM, HM, key item, mail, evolution stone, held item, battle item (an arrow up), Repel, Apricorn, treasure, and a plain box for the rest;
  - a TM or HM shows the move, the machine's number (TM01, HM02) and the move's description;
  - the picked card is yellow, with the cursor; Crystal's submenu (USE, GIVE, TOSS, SEL, QUIT), its quantity box and its YES/NO open over the cards, and a message comes up in a box at the bottom;
  - no CANCEL row: B closes the bag. An empty pocket says "Empty";
  - the same cards in battle and when selling in a mart;
  - START > VIEW in the bag switches to the grid and back: six items a row, three rows in view, each with its drawing and how many you have on a small badge, the picked one outlined in orange, and under the grid its name, quantity and description. Up and down move a row, left and right a cell, and at a row's end change the pocket. The bag remembers the view;
  - Gleaming Comforts' CATCH RATE is a small dark tag on each ball's card and cell ("12%").
- **Sorting**, with either BAG: START in the bag opens a small menu in the box of Crystal's item submenu. **NAME** sorts the open pocket by name, **QTY** by how many you have (most first, then by name), **TYPE** (Items only) puts the evolution stones first, then the rest by name; **VIEW** (BAG GLEAMING only) switches the cards and the grid; **QUIT**. Each pocket has the rows that mean something there: Items all of them, Held items and Balls NAME, QTY, VIEW, Key items NAME, VIEW, TM/HM (in number order already) VIEW alone, so with BAG CRYSTAL START does nothing there (another mod can add a row, as Gleaming Unlocks' NEED in TM/HM). Sorting a pocket leaves the others' places as they were, and the cursor goes to the first row. In battle too.
- With CRYSTAL the bag is Crystal's pack, with its CANCEL row.
- **No pocket is ever full**, with either BAG: Items, Balls, Key items and TM/HM take as many different items as you find (Crystal holds 20 in Items, 12 in Balls, 25 in Key items). Crystal's PC keeps its 50.
- **A Held items pocket**, second, with either BAG: every item whose only use is to be held (Leftovers, Quick Claw, King's Rock, Metal Coat, Everstone, Lucky Egg, Amulet Coin, the type boosters...) is there and not in Items; a Berry stays in Items, as it is used from the bag too. Its tile on the bar is a blue pendant. GIVE from the party opens the bag on it. With BAG CRYSTAL it is a page of Crystal's pack, with the Items page's bag picture and a plaque reading "Held". SELECT moves an item among the rows of the pocket on the screen. Another mod's item goes there with a held effect and no use from the bag, or by saying `bagPocket = "HELD"` (anything else keeps it where it is).
- **MART** GLEAMING (the default) or CRYSTAL, on the same page:
  - BUY is a list of the bag's cards: a dark bar with the mart on a blue pill (Poke Mart, TM Corner, Herb Shop, Bargains, Pharmacy) and your money in gold; each card has the item's drawing, its name, how many you already have (a small blue bag and the count), its description and its price, red when you cannot pay it. A TM shows its move, its number and "Owned" when you have it; a bargain already bought says "Sold out". No CANCEL row: B leaves the list;
  - "how many" is a panel over the list: the item, its price each, the count between two arrows, the total and your money after. The most you can pick is what your money pays for (up to 99);
  - SELL is the bag's cards with what the clerk pays for one on a tag, and the same panel;
  - the top menu reads Buy, Sell and Quit, and the clerks name the item in mixed case with its plural ("3 Potions will be ¥900." for Crystal's "3 POTION(S)"); the rest of their words are Crystal's. With CRYSTAL the mart is Crystal's, with its CANCEL row.

- **OPTIONS** GLEAMING (the default) or CRYSTAL, on the same page:
  - every mod's rows are in OPTIONS too, on pages as in Gleaming Crystal: a **Gleaming** section first with **Challenge** (Gleaming Runs, Difficulty, AI, Scaling), **Battles** (Gleaming Split, Moveset, Abilities), **Exp.** (Gleaming Exp and Shiny), **Comfort** (pages **In battle**, **Walking** and **Menus and info**: Gleaming Comforts' rows by where they help, and Gleaming Unlocks' INFO), **World** (Gleaming Clock, Wild, House, Rockets, Celebi and Rematch, and a **Daily events** page for Gleaming Daily) and **Look** (Gleaming UI, Battle, Voxel's BATTLE FX, Card and Moments, and a page per screen: **Menus**, **Party**, **Pokegear**, **PC boxes**, **Pokedex** with the DexNav), a header over each mod's rows; then Crystal's own rows; then, under Other, a page for each other author's mod with options (the tree is `ModOptions.PAGES`, [docs/dev/options-tree-plan.md](../../docs/dev/options-tree-plan.md)). A page shows only when one of its mods is installed. The rows are the same ones as on each mod's page under START > MODS and change the same values; a row another mod holds shows a lock;
  - with GLEAMING every OPTIONS screen is Gleaming's list: a dark bar with the screen's tile, a tile before each row of the top level, the labels in sentence case ("Repel again", "Exp. rate"; Crystal's own rows keep their capitals), On and Off as a green switch, orange arrows on the picked value, an orange dot when a value is not its default, and under the list what the row does with "Default: X";
  - with CRYSTAL the screen is Crystal's OPTION screen, with the pages still there.

- **FILE CARD** GLEAMING (the default) or CRYSTAL, on the same page:
  - saving shows a dark "Save" bar and your file's card over the map: your picture (Chris or Kris), your name, where you are, Badges, Pokedex and Time, and your party's icons along the bottom. Under it one question, "Save the game?", with two buttons, A Save and B Cancel (left and right or up and down pick one); Crystal's second question about the file already there is gone, the file is always this game's own. When it is written, a green "Saved" pill;
  - the title menu: the bar with the game's day and time, the card as the CONTINUE row (lit with "A Play" when picked), the other rows as buttons in rows of three (New Game, Option, Exit Game, and any row another mod adds, as Gleaming Comforts' AUTOSAVE); left and right move along a row of buttons. CONTINUE goes in on one press: the card shows what Crystal's second panel did;
  - with CRYSTAL both screens are Crystal's.
- **MAIL** GLEAMING (the default) or CRYSTAL, on the same page; it changes at once:
  - a letter, read from the party or from the PC's MAILBOX, is a white sheet on its stationery's colour (Flower Mail pink, Surf Mail blue, Portrait Mail cream...) under a dark bar with a pink "Mail" tile and the stationery's name: the message on Crystal's two ruled lines, the mail's drawing at the bottom left, "From" and the author at the bottom right. Read from the party, the Pokemon holding it is named under the sheet with its icon. Crystal's stationery art is not in the game's data, so each is its own paper colour;
  - MAILBOX is a list of the bag's cards, five in view: the mail's drawing, the author and the start of the message, with "3/10" on the bar. Crystal's submenu (Read Mail, Put In Pack, Attach Mail, Cancel), its lines and its YES/NO open over the cards;
  - the names are in mixed case ("Lyra"); the letter's own words are as they were written;
  - with CRYSTAL both screens are Crystal's. Writing a letter has NAMING's keys.

- **NAMING** GLEAMING (the default) or CRYSTAL, on the same page, at once (the screens-rest plan, [docs/dev/screens-rest-plan.md](../../docs/dev/screens-rest-plan.md), PR 3):
  - the naming screen (your name, the rival's, a nickname, a box with Gleaming Box's RENAME) has a dark bar with a chip saying what is named ("Nickname", "Your name", "Rival's name", "Box name": red for a Pokemon, blue for a person, the box's own colour for a box) and, at the right, "SEL" and the board's case on an orange pill (ABC or abc);
  - under it the game's icon in a small white box (the Pokemon's, your walking self, the rival; a box for a box), the species with its gender and shiny star or the box's name, and how many letters of how many ("5/10"); then the entry in a white field: the letters typed, an orange line under the next slot, grey ones on the rest;
  - the board is Crystal's own, each key a white card and the picked one yellow with an orange outline. A blank cell of Crystal's board types a space, so it shows a short grey line;
  - Crystal's bottom row is three buttons with the button that does the same: "SEL Shift", "B Del" and a green "START OK";
  - the mail's keyboard (writing a letter when you give a mail) has the same bar with a pink "Mail" chip and the letter's count ("12/32"), the letter's two lines of sixteen on a card, Crystal's ten by five board as keys (its blanks type nothing, so they are empty keys) and the same three buttons;
  - what you press and what it does are Crystal's: the cursor's moves, SELECT, B, START, a full name parking the cursor on OK;
  - with CRYSTAL both screens are Crystal's.

- **PC** GLEAMING (the default) or CRYSTAL, on the same page (the screens-rest plan, PR 5): the PC and the screens beside it in the bag's look. Their keys, sounds and lines are Crystal's; the PC's own menus, the yes/no and the boxes of lines get Gleaming UI's MENUS:
  - the item PC's **Withdraw** and **Toss** lists as the bag's cards, four in view: the item's drawing, its name, how many and its description, Cancel last; the bar says Withdraw or Toss and how many of the 50 stacks are in use. The quantity box and the lines come up over the bottom, as in the bag;
  - **DECORATION** fills the screen with rows: each kind you own something of with a tile (coloured when something of it is set up), its name and how many you own, Exit last, and under the list what of that kind is in the room; a kind's list marks the piece set up "In room", ends with Put It Away and Cancel, and says under it what picking the row does. The dolls' side question and Mom's lines are boxes over the list;
  - the **Bank of Mom** as a panel over the room: what is saved and what you hold, the amount on six cells with the picked one between two arrows, and what both will be after; that line is red when it cannot happen (Mom then says no, as in Crystal);
  - the **elevator** fills the screen with every floor: its name on a pill, green for the one you are on ("Here"), and what is on it in the department stores (Storage, Service counter, Balls and medicine, Battle items, Vitamins, TMs, Vending machines; Celadon's Dolls and mail);
  - the **Day-Care**: while the man or the lady talks, a card at the top with the Pokemon in their care, each with its icon, name and gender, the level it came in at and the levels gained, who has it and the fee to take it back, and how the two get along when there are two (Crystal's own four answers);
  - with CRYSTAL all of them are Crystal's.

- **NEW GAME** GLEAMING (the default) or CRYSTAL, on the same page:
  - the clock at the start of a new game is one card under a dark "New game" bar: the hour and the minutes in four cells (24-hour), the pair being set lit with an arrow over and under it, and a pill under them that says Morning, Day or Night as the hour moves (the hours the world is lit by). Up and down set it and A goes on, as in Crystal;
  - when Elm asks whether the hour, and then the minutes, are right, Yes and No are two buttons on the card (left and right, or up and down, pick one; B is No, as in Crystal). His lines are Crystal's, in the box under the card, with a "???" tab;
  - Mom's weekday (when she hands over the Pokegear; with Gleaming Clock she no longer asks) is the same card over her room, the weekday in one cell, with Yes and No under it when she asks;
  - "Are you a boy? Or are you a girl?" (Crystal only) shows two cards with Crystal's two pictures, Boy and Girl, the picked one outlined in orange;
  - the hour, the minutes, the weekday and the choice are written as Crystal writes them; with CRYSTAL the three screens are Crystal's.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has a Menus card: the mod's options, then rows that open each screen over the menu. **Sample bag** puts an item of every kind the bag draws in the bag (balls, medicine, berries, an Apricorn, a stone, a treasure, held items, a Repel, an X item, mail, a key item, TMs and an HM). **Bag** opens the bag and **Bag view** switches its cards and grid; **Every item** puts one of every item of Crystal's Items pocket in the bag (more kinds than Crystal's 20, Held items among them) and **Mix the bag** turns the bag's order round, for the sort menu to sort; **Mart** and **TM Corner** open Cherrygrove's mart and Goldenrod's TM counter; **Options** opens OPTIONS; **Save screen** opens the save screen with a stand-in that writes nothing; **Title menu** opens the title menu with this game's card (any row closes it and changes nothing). **Nickname**, **Box name** and **Mail keys** open the naming screen for your first Pokemon, for box 1, and the mail's keyboard; what you write there is thrown away. **Item PC** opens the bedroom's PC (with DECORATION), **Bank of Mom** the bank's keypad (a deposit, nothing is kept) and **Elevator** Goldenrod's department store's from 1F.

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: the phone START menu, the bag, the marts, OPTIONS, the file card, the title menu, the naming screen, the mail's keyboard, the mail, the PC's screens and the new game's clock and weekday (Gold and Silver do not ask boy or girl). The file card shows Gold and Silver's own player picture, and the title menu's bar names the game. Every CRYSTAL choice reads ORIGINAL there, and OPTIONS' descriptions name the game you play. Where this page says Crystal, read the game you play. The Gleaming mods that are for Crystal only (Gleaming House, Gleaming Debug and others) have no rows there.

## Installing

From gen1recomp's mod manager, or download `gleaming_menus-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- It replaces the START menu's screen (`Gen2StartMenu`) with the engine's own menu wearing the phone, so the rows still come from the engine's `ui.start_menu.items` hook and every mod that adds a row there keeps working. It reads the engine's modules (permission `engine_internals`).
- With `pokegear_menu` (another author's START grid) installed the phone stands down: the START MENU row shows "LIST: OTHER MOD".
- If the phone ever fails to draw, START is Crystal's list for the rest of the session and the log says why; the same for the bag.
- The mart changes the engine's mart screen (`src/ui/gen2/MartMenu.lua`: its buy list, its row count without CANCEL, its quantity box, the quantity's ceiling) the same way; Gleaming Comforts' PAGE JUMP still turns pages of its buy list.
- OPTIONS adds its pages through the engine's `ui.options.rows` hook and draws the engine's OPTIONS screen (`src/ui/gen2/OptionsMenu.lua`: its panel, its scroll, its top level's order) through `engine_internals`; the rows are built by the engine's own mod manager (`ManagerState`), so a value set on a page is the one the Mods page shows and the mod hears `mod.options_changed`. If OPTIONS ever fails to draw, it is Crystal's for the rest of the session.
- The file card changes the engine's save screen and title menu (`src/ui/gen2/SaveMenu.lua`, `MainMenu.lua`: their panels, the save's first question, CONTINUE's second panel) through `engine_internals`; the write, the timings and the sounds stay Crystal's. If the card ever fails to draw, both screens are Crystal's for the rest of the session.
- The mail changes the engine's letter and MAILBOX (`src/ui/gen2/MailRead.lua`: its panel and wide screen, and who holds the letter; `MailboxMenu.lua`: its list, its text box and its scroll on five rows) through `engine_internals`; reading, the submenu, the questions and the save stay Crystal's. If the mail ever fails to draw, it is Crystal's for the rest of the session.
- The naming screen and the mail's keyboard change the engine's (`src/ui/gen2/NamingScreen.lua`, `MailCompose.lua`: `new`, `drawPanel`, `drawWidescreen`) through `engine_internals`; the boards, the cursor, the input and the callers stay the engine's, and another mod's board through the `ui.naming.grid` hook is drawn as keys too. A caller can pass `boxName` and `boxColour` to the naming screen (Gleaming Box does); the engine ignores them. If either screen ever fails to draw, both are Crystal's for the rest of the session.
- NEW GAME changes the engine's clock screens and the boy-or-girl question (`src/ui/gen2/InitClock.lua`: `drawPanel`, `drawBody`, `drawWidescreen`, and `update` for left and right on the yes / no; `src/ui/gen2/GenderSelect.lua`: `drawPanel`, `drawBody`, `drawWidescreen`) through `engine_internals`; the phases, the values, the lines, the sounds and the writes stay Crystal's. If they ever fail to draw, they are Crystal's for the rest of the session.
- The sort menu changes the engine's PACK (`PackMenu.update`: START; `chooseSubmenu` and `submenuLabel`: its rows) through `engine_internals`; it is the engine's own submenu, and the sort rewrites the bag's order as SELECT does.
- The pockets change the engine's bag and PACK (`src/inventory/Bag.lua`: `capacity` and `move`; `src/ui/gen2/PackMenu.lua`: its `POCKETS` table, `pocketOf`, `rebuild`, `new`; `src/ui/gen2/PackGfx.lua`: `draw`) through `engine_internals`. The Held pocket is the PACK's view: the items keep Crystal's ITEM pocket in the data and the save, so the PC, the marts and every other mod see them as before. Exporting a save to Crystal's own .sav keeps Crystal's limits there: a bag over 20 kinds of Items loses the rest in the .sav.
- The bag changes the engine's PACK screen (`src/ui/gen2/PackMenu.lua`: its panel, its row count without CANCEL) through `engine_internals`; the model, the actions and the sounds stay Crystal's.
- Another mod can put a short tag on an item's card and cell: `exports.addTag(function(id, menu) return text or nil end)` (Gleaming Comforts' CATCH RATE uses it). Gleaming Moveset's TMs 51 to 105 show on cards like the others.
- Another mod can add a row to the bag's START menu: `exports.addStartRow({ pocket = "TM_HM", label = "NEED", show = function(menu) return bool end, choose = function(menu) end })`, after the sorts and before VIEW, shown while `show` says so (Gleaming Unlocks' TM Radar uses it).

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

Not covered by it: the five Exp. Candy icons (`src/ItemArt.lua`) are traced from the official ones, which are the property of Nintendo, Creatures Inc. and GAME FREAK inc.
