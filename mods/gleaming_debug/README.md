# Gleaming Debug

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

**A development tool. It changes your save, and it is not published:** it is never part of a Release and has no entry in the mod index. Install it only to test mods by hand, on a save you can lose. The first debug change of a session copies your save slot beside itself (`<slot>.lua.pre-debug`, never overwritten), so you can go back to the save as it was before the first change: delete the slot's file and rename the copy.

A debug menu for the original Pokemon Crystal, to test the mods of this repository by hand. The plan is [docs/dev/debug-plan.md](../../docs/dev/debug-plan.md).

## What it does

DEBUG is the last row of the START menu. It opens the menu's root page:

- **Warp to map**: every map of the game, a tab per region (Johto, Kanto, Other; SELECT steps through them), towns and routes first. A place with several maps opens them. The player lands at the map's fly spot, or beside its first door, on foot and facing down. The menus close on the warp.
- **Party**: a page per Pokemon. Species (any, Kanto and Johto tabs; the moves become the new species' level-up moves), level (1 to 100, the stats and experience follow, the moves stay), the four moves (what the species learns, or any move the game has on the All tab, new moves of other mods included; Remove empties a slot), "Level-up moves" to reset them, held item, shiny (Crystal's shininess is the DVs, so this changes them), the four DVs (HP follows them), the five stat experience values, happiness, move to first, remove. "Add a Pokemon" adds one at level 5. "Copy a trainer's team" picks a trainer (the Bosses and Trainers tabs of Battle) and the party becomes that battle's team, as the battle would build it now, healed, the player's own.
- **Items**: a tab a pocket (Items, Balls, Key, TM/HM) with every item the game has and how many the bag holds; A sets the count (a key item or a TM is on or off). The TM/HM tab starts with "Give every TM and HM", new TMs of other mods included. The game's own bag does the adding, so a full pocket says so.
- **Money**: 0 to 999999, a thousand at a time (left and right: a hundred thousand).
- **Badges**: the sixteen, each on or off, or all at once.
- **Battle**: three tabs. **Bosses** (the gym leaders, the Elite Four, the Champion, the rival, the Rocket executives, Red, Cal and Eusine) and **Trainers** (every other class) list the game's trainers in its own order; a class with one battle fights at once, one with more opens them ("Lv 19, 4 mons"). **Wild** sets the species, the level, the moves (the ones it knows at that level, or up to four chosen, new moves of other mods included) and shiny, then "Fight". The battle is built as the game's own scripts build it, so another mod that changes trainers' teams changes this one too. A loss does not black out: the player stays where they stood. After the battle, win or lose, the money, Mom's savings and what she bought, and every event flag are as before; "Party after: As before" (the default) also puts the party (HP, PP, experience, items) and the bag back, keeping a Pokemon caught in the battle. "Keeps changes" leaves the party and bag as the battle did.
- **Switches**: no wild encounters (a roaming beast included), walk through walls (and water and people, inside the map; its edge still leads on), trainers do not see you (talking to one still fights). All three are off again every time the game starts.
- **Heal party**: as a Pokemon Center does.
- **Mods**: a card for every other installed mod with something to change, two columns of them, with the value of the mod's first row ("Split: On"); the pad moves card by card and A opens the mod's page. There its toggle and choice options (SPLIT, MOVESETS) change in place with A, as the mod manager's options screen would change them, and the rows the mod added itself come after them.

Up and down move, left and right turn a page, A runs a row, B goes back. The menu has its own small font and look, the one Gleaming Crystal's debug menu has.

## Building it

`tools/release.sh` leaves it out; `tools/release.sh --dev <dir>` builds `gleaming_debug-<version>.zip` alone. Unzip it into gen1recomp's `mods/` folder.

## For other mods

A mod that wants its own debug rows keeps them in its own folder (`src/Debug.lua`) and adds them when the game is ready, only when the debug mod is there. It does not name `gleaming_debug` in its manifest, not even under `optional_dependencies`: the launcher would show players a mod they cannot get. By `game.ready` every mod has run, whatever the load order:

    mod.events:on("game.ready", function()
      local debug = mod.find("gleaming_debug")
      if not debug then return end
      local api = debug.exports
      api.addRow({ order = 20, label = "Party", value = function(ctx) return "6 Pokemon" end,
        action = function(ctx) ctx.touch() --[[ change something ]] ctx.say("Done") end })
      api.addPage({ id = "my_mod", title = "Mine", rows = {
        { label = "Test battle", action = function(ctx) ... end },
      } })
    end)

`addPage` with the same id replaces the page, so a second `game.ready` adds nothing twice. (`addRow` does add again: a mod that adds root rows keeps a flag.)

| Call | What it does |
| --- | --- |
| `addRow{ order, label, value, action }` | A row on the root page, sorted by `order` (the warp is 10, the party 20, the items 30, the money 40, the badges 45, the battle 50, the switches 60, the heal 90, the Mods page 95). `value` is text or a function answering it; `action(ctx)` runs on A. |
| `addPage{ id, title, rows }` | The mod's page on the Mods page (its card opens it), after its options. `id` is the mod's id; `rows` is a list or a function(ctx) answering one. |
| `list{ title, tabs, rows, onPick }` | Opens a list page. `rows` is a list or a function(tab, ctx); `onPick(row, ctx, index)` runs on A (a row with its own `action` runs that instead). |
| `number{ title, label, min, max, value, onSet }` | Opens a number page: up and down one, left and right ten; `onSet(value, ctx)` on A. |
| `battle{ wild = { species, level, moves, shiny, edit } }` or `battle{ trainer = { class, member } }` | A test battle from where the player stands, as the Battle page starts it: the menus close, a loss does not black out, the world is put back after it. `moves` is a list of move ids (default: the level-up ones); `edit(mon)` changes the wild Pokemon before the battle (Gleaming Abilities writes its slot); `class` is the class id (`"FALKNER"`) or its number. `keepParty = true` leaves the party and bag as the battle does; `onOver(outcome)` runs after it ("win" or "lose"). Answers true, or nil and why. |
| `touch()` | Marks the save as changed by debug: the backup, once a session. Call it before changing the save. |
| `monRow{ replaces or after, label, value, action }` | A row of the party editor's Pokemon page in place of the menu's own one named `replaces`, for a mod that changes what it edits (Gleaming EVs gives "EVs" for "Stat exp"). `value(mon, ctx)` and `action(mon, ctx)` get the Pokemon. With `after` (a row's label) in place of `replaces` the row is a new one, put after that row (Gleaming Abilities adds "Ability" after "Shiny"). |

The context `ctx` an action gets: `ctx.game`, `ctx.list` (the page), `ctx.say(text)` (the page's footer for a moment) and `ctx.touch()`. A row that fails says so on the footer; the menu stays open. `list` and `number` work while the menu is open.

A mod tests its rows with a small stand-in for this API in its own `tests/`: a mod's tests never use another mod's folder.
