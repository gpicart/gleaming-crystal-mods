# Gleaming Agenda

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's AGENDA for the original Pokemon Crystal: what is on today and this week, in one place. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it will draw with.

The plan is [docs/dev/events-plan.md](../../docs/dev/events-plan.md) (gleaming_agenda, 6 pull requests). **In progress**: pull request 1 is in (the registry and Crystal's own weekly life as data); the AGENDA card comes with pull request 2, so for now the mod shows nothing.

## What it knows

Alone, the AGENDA lists Crystal's own weekly life, each thing only once the player can know about it:

- **Every week**: the Bug-Catching Contest (Tuesday, Thursday, Saturday), the seven weekday siblings once met (Monica on Monday, Tuscany on Tuesday...), Lapras in Union Cave on Friday once Surf is had, the Clefairy's dance at Mt. Moon Square on Monday night after the League, the Goldenrod Underground's bargains (Monday morning), haircuts and herb shop once seen, the Dept. Store's TM gift on Sunday, the rival at the Indigo Plateau (Monday, Wednesday) and in the Dragon's Den (Tuesday, Thursday), and the S.S. Aqua's days with the S.S. Ticket.
- **Today**: the above for today, ticked once done (the contest entered, Lapras met, the Clefairy seen); the swarms on now (Dunsparce, Yanma, Qwilfish, Remoraid); the Dept. Store's rooftop sale; the week's Lucky Number, ticked once checked; Buena's password once heard today, ticked once played.
- **You**: the trainers who want a rematch and the gifts the phone's trainers keep for you, Kurt's Ball (ready, or ready tomorrow), the Day-Care's Egg.

Each weekly thing's days are checked against the game itself: the test drives the real Crystal and walks, for each weekday, the script where Crystal decides who stands where.

"Today" is Gleaming Clock's day when it is installed, otherwise the computer's date.

## For other mods: the registry

Other mods add their own rows, weekday lines, GUIDE entries, map marks, news and announcing calls to the AGENDA. Find the mod at `game.ready` and add entries; with the mod missing, add nothing.

```lua
mod.events:on("game.ready", function()
  local agenda = mod.find and mod.find("gleaming_agenda")
  local a = agenda and agenda.exports
  if not (a and a.API == 1) then return end
  a.add({ id = "gleaming_daily.outbreak", kind = "row", page = "today",
    rows = function(ctx)
      return { icon = "outbreak", title = "Outbreak", detail = "Yanma - Route 35", map = "ROUTE_35" }
    end })
end)
```

`a.add(spec)` answers `true`, or `nil` and the reason. Adding the same `id` again replaces the entry in its place; `a.remove(id)` takes it out. Use ids of the form `<your mod id>.<name>`. Every spec has `id`, `kind` and, optionally, `order` (a number, smaller first; 100 by default; Crystal's own entries are 10). The kinds:

| kind | fields | what it is |
| --- | --- | --- |
| `row` | `page` (`"today"` or `"you"`), `rows(ctx)` | Rows of a page. `rows` answers one row, a list of rows or nil, each time the page is built. |
| `week` | `title`, `days` (weekdays, 0 Sunday to 6 Saturday), `icon`, `map`, `where`, `period` (`"morn"`, `"day"` or `"nite"`), `note`, `shown(ctx)` | A line of the Week page, on each of its days, once `shown` says so (always without it). |
| `guide` | `title`, `pages` (a list of texts, or a function of ctx answering one), `shown(ctx)` | An entry of the GUIDE. |
| `mark` | `marks(ctx)` answering `{ { map = "ROUTE_35", icon = "outbreak" }, ... }` | Marks on the Pokegear's map for today. |
| `news` | `lines(ctx)` answering a text or a list of texts | Lines of the news station. |
| `call` | `when(ctx)`, `lines` (a list of texts, or a function of ctx answering one) | A call from Mom, once in a save, when `when` first answers true and the player is outside. |

A row is `{ icon, title, detail, names, map, done, count, progress }`: `title` (required) and `detail` are texts in mixed case; `names` a list shown as the detail, cut to the room with "+N"; `map` the map id the row is about (A opens the map there); `done` true for a tick; `count` a number at the right; `progress` `{ n, of }` for "n/of" over a bar.

The context `ctx` every function gets:

| field | |
| --- | --- |
| `day` | today's number: Gleaming Clock's day counter, or the computer's date as days since 1970-01-01 |
| `weekday`, `hour`, `minute` | the game's clock (0 Sunday) |
| `period` | `"morn"` (4 to 9), `"day"` (10 to 17) or `"nite"`, Crystal's hours |
| `event(name)`, `flag(name)` | whether Crystal's `EVENT_*` flag or `ENGINE_*` flag is set |
| `item(name)` | whether the bag holds the item |
| `visited(map)` | whether the player has entered the map since the mod was installed |
| `place(map)`, `species(id)` | the place's and the species' names in mixed case |
| `game`, `save`, `data` | the engine's own |

A function that fails is left out for the rest of the session and logged once; the others go on. Functions are called while a page is built, so keep them quick and do not change the game from them.

Readers, for the screens and the other mods: `a.rows(page)`, `a.week(weekday)`, `a.guide()`, `a.marks()`, `a.news()`, `a.calls(told)`, `a.context()` and `a.today()`.

## Installing

From gen1recomp's mod manager, or download `gleaming_agenda-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- It changes nothing in the game yet; it keeps the maps you enter in its own save data.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
