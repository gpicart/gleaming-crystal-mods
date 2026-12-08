# GleamingUI as mods: plan

Gleaming Crystal's visual overhaul (GleamingUI) for the ORIGINAL Pokemon
Crystal on gen1recomp, as five mods: one base and four areas of the game.

Status: plan. Nothing coded yet.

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
  `gleaming_split` (the category mark). A new screen has to take those
  over, or they land in the wrong place.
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
| `gleaming_battle` | The battle HUD as cards, the move box, the weather chip, the stat pills | `gleaming_ui` |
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

The rule: the mod that owns a feature keeps deciding whether it is on and
what it says; the UI mod that owns the screen draws it.

- `gleaming_comforts` exports, for each of its four rows, whether it is on
  and the value to show (the effectiveness of a move, the stat stages, a
  ball's catch chance, who can evolve). It skips its own drawing on a
  screen a UI mod has taken (asked through `mod.find` at `game.ready`).
- `gleaming_battle` draws EFFECTIVENESS and STAT TAGS as coloured pills;
  `gleaming_menus` draws CATCH RATE in the bag; `gleaming_party` draws
  CAN EVOLVE as a badge, the EVs of `gleaming_evs` on the summary's stats
  and the category of `gleaming_split` on the moves.
- All of these are optional dependencies: without the other mod the place
  stays empty.

## Decisions to confirm

1. **Battle cards in 2D.** Gleaming shows the cards only in the 3D battle
   and keeps the classic HUD on the flat screen. On Crystal most players
   are on the flat screen, so the cards are proposed there too, decided on
   a mock painted over the real battle.
2. **Item icons.** Crystal has no item icons and Polished's cannot be
   shipped. Proposed: about twelve drawings of our own, one per kind of
   item (ball, medicine, berry, machine, key item, mail and so on).
3. **The Pokegear's home.** Without the Agenda the dock has three apps
   (map, phone, radio). The clock card stays as it is in Gleaming.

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
1. The two cards on the flat screen (name, level, HP, experience,
   status badge, a trainer's balls). In 3D with the voxel mod too.
2. The move box (type, PP, and the category with `gleaming_split`) and
   the weather chip.
3. The comforts' marks as pills (EFFECTIVENESS, STAT TAGS) and the
   hand-over with `gleaming_comforts`.
4. The level-up box with the gains, closing.

**gleaming_menus (7)**
1. START as a phone (PHONE or LIST), with the icon order kept.
2. The bag as cards, with the item drawings.
3. The bag's grid view, CATCH RATE in the bag.
4. The marts: the buy list and the "how many" panel.
5. OPTIONS, with every mod's rows.
6. Saving and the title menu with the file card.
7. Closing.

**gleaming_party (5)**
1. The party menu (list and the picked Pokemon's card), CAN EVOLVE.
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
hand-over with `gleaming_comforts`), and after its first pull request the
other three can run in parallel, since they share nothing but the base.

## Left out

The Pokedex and Bill's PC (new designs for Crystal, a plan of their own if
wanted), the map's name sign, evolution, hatching, trades, the Hall of
Fame, naming and mail (seen rarely), and everything that is an extra of
Gleaming and not a screen of Crystal.
