# GleamingUI as mods: plan

Gleaming Crystal's visual overhaul (GleamingUI) for the ORIGINAL Pokemon
Crystal on gen1recomp, as five mods: one base and four areas of the game.

Status: gleaming_ui done (PR 1 the base: the kit, FRAME, every box as a
card; PR 2 the speaker's tab, the YES/NO highlight; PR 3 closing);
gleaming_battle done (PR 1 the two cards, BATTLE HUD; PR 2 the move box
and the weather; PR 3 INFO and the coloured buttons; PR 4 the level-up
card, closing);
gleaming_menus PR 1 (START as a phone, START MENU), PR 2 (the bag as
cards, BAG) and PR 3 (the bag's grid, CATCH RATE tags) PR 4 (the marts, MART) and PR 5 (OPTIONS with every mod's rows) and PR 6 (saving and the title menu, FILE CARD) in;
gleaming_pokegear done (PR 1 the title bar and the clock home with its
dock, POKEGEAR; PR 2 the phone list and a number's card, PHONE BOOK NO
LIMIT, PHONE OFFERS KEEP; PR 3 the map with the free cursor, MAP; PR 4
the radio's dial, then Chill and Battle Channel, EXTRA STATIONS; PR 5
closing);
gleaming_party done (PR 1 the party menu, PARTY MENU; PR 2 the summary's
Info and Stats, SUMMARY; PR 3 the summary's Moves; PR 4 the move lists;
PR 5 closing).

## What exists today

- In Gleaming Crystal the overhaul is `cart/runtime/ui/`, about 37,000
  lines. Almost every screen follows one pattern: the engine's menu keeps
  the model (cursor, scroll, actions, sounds) and a pure `*View` module
  answers a list of draws in pixels. The look is therefore portable; what
  is not portable is Polished Crystal's data under it.
- The shared pieces are few: a small font (seven pixels high), the card
  that replaces every bordered box, the Pokemon card's parts (type pills,
  HP bar, status badge, gender), the dark top bar with a tile per screen,
  and the icons drawn for the phone and the bag.
- Tied to Polished, and so not carried over as they are: the item icons
  (the ROM's; Crystal has none), a mini per species, the abilities,
  natures and IVs of the summary, the Pokedex (Polished's own model),
  Bill's PC as a grid of twenty boxes (the cart's own model), the sliding
  map sign (ROM tiles), the table of who speaks each story text.
- Not UI at all, and out of this plan: DexNav, the Agenda, the Guide, the
  house, the trophies, the EV editor.
- This repository already draws on Crystal's screens: `gleaming_comforts`
  (EFFECTIVENESS, STAT TAGS, CATCH RATE, CAN EVOLVE, in Crystal's font at
  tile coordinates), `gleaming_evs` (the stats screen) and
  `gleaming_split` (the category mark). On a new screen they have to be
  drawn another way, or they land in the wrong place.
- The mod index has `pokegear_menu`, a START menu as a three by three
  grid. Ours is made anyway, as RUN and FREE HMS were, and stands down
  when that mod is installed.

## Why five mods

A mod per screen would let a player mix a new bag with the old party
menu, the clash that made Gleaming redo the party menu. One mod for
everything gives no choice at all. Five mods split by area of the game:

| Mod | What it changes | Depends on |
| --- | --- | --- |
| `gleaming_ui` | Every box as a card, the speaker's tab, the yes/no highlight; the small font and the shared pieces for the others | nothing |
| `gleaming_battle` | The 3D battle's HUD as cards, the move box, the weather chip | `gleaming_ui`; the voxel mod to show anything |
| `gleaming_menus` | START as a phone, the bag, the marts, OPTIONS, saving and the title menu | `gleaming_ui` |
| `gleaming_party` | The party menu, the summary, the screens that learn and forget moves | `gleaming_ui` |
| `gleaming_pokegear` | The Pokegear as an app: clock home, phone, map, radio | `gleaming_ui` |

`gleaming_ui` is a hard dependency of the other four, declared as
`gleaming_difficulty` declares `gleaming_ai`. It exports the small font,
the card, the draw list and its drawer, the top bar and the palette, so
the four draw with one copy of each. The four do not depend on each
other.

Every screen has an OPTIONS row (the new look or Crystal's), in the mod's
own group, on by default. The base has FRAME: GLEAMING or CRYSTAL.

## The other mods' marks

The rule: the mod that owns a feature keeps drawing it, and asks whether
the UI mod that owns the screen is installed (`mod.find` at `game.ready`)
to choose how.

- `gleaming_comforts` draws its four rows as today on Crystal's screens.
  With `gleaming_battle` EFFECTIVENESS goes on the move box's card, and
  STAT TAGS leave the battle screen for an INFO panel on START (gpicart
  2026-12-09: pills by the cards covered big Pokemon); with `gleaming_menus`,
  CATCH RATE on the bag's card; with `gleaming_party`, CAN EVOLVE as a
  badge on the party's row.
- `gleaming_evs` and `gleaming_split` do the same on the summary (the EVs
  on the Stats tab, the category on a move's row) and in the move box.
- The pills, badges and small font come from `gleaming_ui`'s exports, so
  the marks match the screen. Each UI mod exports where its screen leaves
  room for them. All of these are optional dependencies, in both
  directions: nothing breaks when one side is missing.

## Decisions taken

1. **Battle cards in 3D and 2D.** The cards replace the HUD of the 3D
   battle (Gmarc's Voxel Gen 2 mod, the recommended way to play). Changed
   by gpicart on 2026-12-09: the flat screen has the cards and the move box
   too.
2. **Item icons.** Crystal has no item icons and Polished's cannot be
   shipped: a few drawings of our own, one per kind of item (ball,
   medicine, berry, machine, key item, mail and so on).
3. **The Pokegear's home.** Without the Agenda the dock has three apps
   (map, phone, radio). The clock card stays as it is in Gleaming, with
   Crystal's three periods and 12-hour clock, and no counts on the
   buttons (Crystal keeps no calls waiting).

## Pull requests

A mock painted over the real game, sent for approval, comes before every
pull request that changes a screen. Each one has a unit test of its view
and a driver on the Crystal ROM, and updates its mod's README and the
CHANGELOG.

**gleaming_ui (3)**
1. Skeleton, the kit (small font, card, draw list, bar, palette) with
   its exports, FRAME, and every box as a card.
2. The speaker's tab ("NAME: " at the start of a text, a trainer's class
   and name) and the yes/no highlight.
3. Closing: README, index listing, debug rows, docs.

**gleaming_battle (4)**
1. The two cards in the 3D battle (name, level, HP, experience, status
   badge, a trainer's balls), over the voxel mod's HUD.
2. The move box (type, PP, and the category with `gleaming_split`) and
   the weather chip.
3. An INFO panel on START at the battle menu: both sides' stat changes,
   weather, screens and other battle effects (mock first; gpicart picked a
   card per side with pills, the weather in the message box, a START chip
   and arrows by the cards' names).
4. The level-up box with the gains, closing.

**gleaming_menus (7)**
1. START as a phone (PHONE or LIST), with the icon order kept.
2. The bag as cards, with the item drawings.
3. The bag's grid view; `gleaming_comforts` draws CATCH RATE on the
   card.
4. The marts: the buy list and the "how many" panel.
5. OPTIONS, with every mod's rows.
6. Saving and the title menu with the file card.
7. Closing.

**gleaming_party (5)**
1. The party menu (list and the picked Pokemon's card);
   `gleaming_comforts` draws CAN EVOLVE as a badge.
2. The summary: Info and Stats (Crystal's DVs and stat experience, or
   `gleaming_evs`'s EVs).
3. The summary: Moves, with the category.
4. Learning a fifth move and the Move Deleter in the same look.
5. Closing.

**gleaming_pokegear (5)**
1. The frame and the clock home with the dock.
2. The phone list and a contact's card.
3. The map with the free cursor.
4. The radio dial.
5. Closing.

Order: `gleaming_ui` first, alone. Then `gleaming_battle` (it settles the
way the other mods' marks are drawn), and after its first pull request the
other three can run in parallel, since they share nothing but the base.

## Left out

The Pokedex and Bill's PC (new designs for Crystal, a plan of their own if
wanted), the map's name sign, evolution, hatching, trades, the Hall of
Fame, naming and mail (seen rarely), and everything that is an extra of
Gleaming and not a screen of Crystal.
