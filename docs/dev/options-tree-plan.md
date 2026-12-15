# OPTIONS: every Gleaming mod inside the Gleaming section

Gleaming Menus puts every mod's rows in OPTIONS (docs/dev/ui-plan.md, PR 5). Its page list only named the mods of the first wave, so ten later mods with rows (Box, Card, Celebi, Clock, Daily, Dex, DexNav, Rematch, Rockets, Unlocks) each landed on a page of its own under Other, mixed with other authors' mods. This plan moves them inside the Gleaming section, with pages that a row opens where a page would be long. One pull request.

## Decisions

1. **Keep the four pages the player knows and add World** (the owner's pick over one page per pack: two packs would have had pages of two or three rows). The tree:
   - **Rules**: Difficulty, AI, Scaling, Split, Moveset, EVs, Abilities (unchanged). Split on 2026-12-15 by the packs: **Challenge** (Runs, Difficulty, AI, Scaling; id `gleaming.rules` kept) and **Battles** (Split, Moveset, Abilities, EVs; id `gleaming.battles`).
   - **Exp.**: Exp and Shiny (SHINY TRAINERS now has its description).
   - **Comfort**: three rows that open pages. **In battle**: LAST ITEM, EFFECTIVENESS, STAT TAGS, CATCH RATE, CRITICAL CATCH, RETRY BOSSES, CASUAL. **Walking**: REPEL AGAIN, RUN, RIDE MUSIC, FREE HMS, QUICK HEAL, GIFTS TO PC, AUTOSAVE. **Menus and info**: the rest of Comforts (PAGE JUMP, INSTANT TEXT, CAN EVOLVE, RELEARN, UNLIMITED TMS and any row added later), then Unlocks' INFO.
   - **World** (new, teal globe tile): Clock, a **Daily events** page (Daily's eight rows), House (moved from Comfort), Rockets, Celebi, Rematch.
   - **Look**: under a "Screens" header, pages **Menus**, **Party**, **Pokegear**, **PC boxes** and **Pokedex** (Dex and DexNav); then UI, Battle and Card rows.
2. **Other** is left for other authors' mods. Gleaming Debug stays out of OPTIONS (its Mods page only).
3. **The tree is data** (`ModOptions.PAGES`): a page's items are a mod's rows, some keys of a mod, or a sub-page. A mod's plain item holds the rows no `keys` item takes, so a row a mod adds later still shows. A page or sub-page shows only with a row in it.
4. **A sub-page is the engine's own sub screen** (the same `OptionsMenu` page the engine uses for its groups), opened by a row's `activate`, rebuilt on opening like the pages. Its bar takes its page's tile and colour. No engine change.
5. **Every row has its description** in two lines of the footer (the driver checks them in the real font).

## Tests

- `options_test.lua`: the tree (one home per mod, keys placed once, sub-pages described), the built pages with sub-pages, keys order and leftovers, headers, opening a sub-page from a page.
- Driver `tests/drivers/options.lua`: no Gleaming mod under Other, every page and sub-page opens with each row described, REPEL AGAIN steps from Comfort > Walking, the house on World.
