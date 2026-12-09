# Gleaming Menus

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's menus for the original Pokemon Crystal. It needs [Gleaming UI](../gleaming_ui/README.md), the base of every Gleaming UI mod.

The plan is [docs/dev/ui-plan.md](../../docs/dev/ui-plan.md) (gleaming_menus, 7 pull requests; this is the first).

## What it changes

- **START MENU** PHONE (the default) or LIST, on the mod's own page under START > MODS. A change shows the next time START opens.
- With PHONE, START opens a phone on the right of the screen, over the map:
  - a bar on top with the day and the game's clock (24-hour);
  - the name of the row under the cursor, and under it an icon for each row of Crystal's menu, three a row: Pokedex, Pokemon, Pack, Pokegear, your card, Save, Option, Mods and Quit. A row only shows once Crystal shows it (the Pokedex after Oak gives it, and so on);
  - the arrows move round the grid, A opens the row, B and START close the phone;
  - **SELECT** picks the icon under the cursor up (blue frame, "Move" at the bottom left); the arrows carry it, the others shift; SELECT or A puts it down, B puts everything back. The order is kept in your save for every START; a row that appears later lands at the end;
  - in the Bug Contest the phone shows what you caught and your balls over the icons, as Crystal's menu does;
  - QUIT asks YES/NO first, as Crystal's QUIT does.
- A row another mod adds to START gets a grey icon with its first letter, or its own drawing if that mod gives one (an `icon` field on the row: the name of one of this mod's drawings, or sixteen strings of sixteen characters, `#` for white).
- With LIST, START is Crystal's own menu, in Crystal's order.

## Installing

From gen1recomp's mod manager, or download `gleaming_menus-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- It replaces the START menu's screen (`Gen2StartMenu`) with the engine's own menu wearing the phone, so the rows still come from the engine's `ui.start_menu.items` hook and every mod that adds a row there keeps working. It reads the engine's modules (permission `engine_internals`).
- With `pokegear_menu` (another author's START grid) installed the phone stands down: the START MENU row shows "LIST: OTHER MOD".
- If the phone ever fails to draw, START is Crystal's list for the rest of the session and the log says why.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
