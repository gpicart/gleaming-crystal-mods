# gleaming_debug: plan

A debug menu for the ORIGINAL Pokemon Crystal on gen1recomp, as its own mod:
warp, edit the party, give items, start a chosen battle, flip the other mods'
switches. It exists to test the mods of this repository by hand, and it grows
with them: every mod adds its own debug rows.

Status: pull requests 1 to 3 coded. Pull request 1 took most of 2 (asked
for while it was open): the party and the bag; pull request 3 took the rest
of 2, copying a trainer's team, with the battles and the switches. Pull
request 4, the mods' own rows: `gleaming_split`'s and `gleaming_moveset`'s
coded. Mods to come add theirs in their own plans (`gleaming_scaling`'s:
its PR 4; `gleaming_ai`'s: its PR 5).

## Decisions taken in the brainstorm

- **Its own mod**, `mods/gleaming_debug/`, id `gleaming_debug`, no
  dependencies. No other mod depends on it.
- **Development only.** The code lives in this repository, but the mod is not
  part of a Release and has no entry in the mod index. `tools/release.sh`
  skips it; `tools/release.sh --dev` builds its zip alone.
- **It opens from START**: a DEBUG row at the end of the START menu, through
  the engine's `ui.start_menu.items` hook. No button combination and no typed
  console. Installing the mod is the gate.
- **Its own look**, the one Gleaming Crystal's debug menu has: a small font
  of its own, eight rows a screen, a title bar that says DEV MOD, a footer
  with the keys. Tabs switch with SELECT (the pad has no shoulder keys).
- **The save is protected.** The first debug change in a session copies the
  save slot beside itself (`<slot>.pre-debug`) before anything is written.
- **Jumping to a point of the story is out** of this first version.

## What comes from Gleaming Crystal and what is new

Gleaming Crystal's debug menu (`cart/debug/`, about 3000 lines) is this
project's own work. Its frame is reused: the page stack, the list page, the
number page, the small font. Its party editor, battle page and warp list are
tied to Gleaming's data (abilities, natures, forms, its regions) and are
written again here for Crystal's own records, shorter.

Nothing is typed by hand that the game already knows: maps, species, moves,
items and trainers are read from the engine's registries at run time, so what
another mod registers (new moves, TM51 and up) shows up by itself.

## How other mods add their rows

The debug mod knows nothing about the other mods. It gives them a small API
through `mod.find("gleaming_debug").exports`:

| Call | What it does |
| --- | --- |
| `addRow{ order, label, value, action }` | A row on the root page. `value` is a function for the text on the right; `action(ctx)` runs on A. |
| `addPage{ id, title, rows }` | A card of the Mods page, one per mod, that opens that mod's rows. |
| `list{ title, tabs, rows, onPick }` | Opens a list page (pick a move, a species, a map). |
| `number{ title, min, max, value, onSet }` | Opens a number page. |
| `battle{ wild = {species, level, moves}, party = ... }` | Starts a test battle and puts the party back after it. |
| `touch()` | Marks the save as changed by debug (makes the backup once). |
| `monRow{ replaces, label, value, action }` | A row of the party editor's Pokemon page in place of the menu's own one named `replaces`, for a mod that changes what it edits (Gleaming EVs gives "EVs" for "Stat exp"). `value(mon, ctx)` and `action(mon, ctx)` get the Pokemon. |

A mod that wants rows:

- does not name `gleaming_debug` in its manifest (not even under
  `optional_dependencies`: the launcher would list it to players, who cannot
  get it), and adds its rows on `game.ready`, when every mod has run;
- keeps its rows in its own folder (`src/Debug.lua`), and calls them only
  when `mod.find("gleaming_debug")` answers;
- tests them with a small fake of this API in its own `tests/`, since a mod's
  tests never use another mod's folder.

Without any of that, a mod still shows on the Mods page: the page lists the
toggle and choice options every installed mod declared with
`mod.options:define` (SPLIT, MOVESETS) and changes them in place.

## Pull requests

Each one sends pictures of its screens before it merges.

1. **Frame.** Manifest, DEBUG row in START, page stack, list and number
   pages, small font, the save backup, the API above, **Heal party**,
   **Warp to map** (every map of the game, grouped by region, towns first),
   the **Mods** page. `release.sh` skips the mod and `--dev` builds it;
   `public_check.sh` and CI treat it as any other mod. Unit tests on LuaJIT
   and a driver that opens the menu, warps and heals.
2. **Party and bag.** Party: species, level, the four moves (any move the
   game has, new ones included), level-up moves again, held item, DVs, stat
   experience, shiny, happiness, add and remove, copy a trainer's team.
   Bag: any item by pocket, every TM and HM in one row, money, badges.
3. **Battle and switches.** Battle a chosen wild Pokemon (species, level,
   moves) or any trainer; the party, money and flags are put back after it
   unless asked otherwise. Switches: no wild encounters, walk through walls,
   trainers do not see you.
4. **The mods' own rows** (one small pull request per mod, in that mod's
   folder). `gleaming_split`: the category of any move; a test battle with a
   physical wall and a special wall; Counter and Mirror Coat. `gleaming_moveset`:
   teach any new move, give the new TMs, a test battle per new mechanic.

Pull requests 2 and 3 are independent after 1 and can be coded in parallel.
Later mods add their rows in their own pull requests, as part of their plan.

## Rules

The repository's own (CONTRIBUTING.md): English, public hooks first and
`Patch.wrap` only where no hook exists, no ROM data, no screenshots in the
tree, one squashed commit per pull request. The mod's README says in its
first lines that it is a development tool that changes the save, and that it
is not published.
