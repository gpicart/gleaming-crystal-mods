# Gleaming Agenda

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's AGENDA for the original Pokemon Crystal: what is on today and this week, in one place. It needs [Gleaming UI](../gleaming_ui/README.md), whose pieces it draws with.

The plan is [docs/dev/events-plan.md](../../docs/dev/events-plan.md) (gleaming_agenda, 7 pull requests). **Done (1.0.0)**: the registry, Crystal's own weekly life, the AGENDA card with its Today, You, Week and GUIDE pages, the map's marks, the announcing calls, the news station and the debug tab. The plan's neighbour is Kris in [Gleaming Rivals](../gleaming_rivals/README.md).

## What it changes

- **The AGENDA card in the Pokegear.** With [Gleaming Pokegear](../gleaming_pokegear/README.md) it is a fourth button of the dock, an orange calendar after the radio; with Crystal's Pokegear (or without that mod) it is a fifth card after the radio, a calendar in Crystal's icon strip.
- Four pages, **Today**, **You**, **Week** and the **GUIDE** (a small book), at the right of the title bar. A head card says the weekday and the time, and on Today the week's Lucky Number, on You how many things are left (`4 to do`, `All done`). Under it, five rows at a time: each has its own coloured icon, a title in mixed case, a line under it (the place, the names) and at the right a tick once done, a count, or `n/of` over a bar.
- **Week**: the seven days, Monday first, in the head card, today's name in blue, the chosen day on a yellow plate, a dot under each day for each thing on it (up to three). Under them the chosen day's name, when it is (`Today`, `Tomorrow`, `In 3 days`) and its lines: the place and, when it matters, the time of day.
- **TO DO**: SELECT on Today or You hides what is done; the head says `To do only` (or what is left) in green. SELECT again shows all. Kept in the mod's save.
- **The map's marks**: the Pokegear's map shows what is on today, each thing of Today with a place and not done yet as a small drawing on a white plate beside its place (above and to the right, or the next free spot when that covers another town or mark; two at a place at most). Other mods add theirs through the registry's `mark` kind.
- **The GUIDE**: right from Week's Sunday. Each mod's entries (the AGENDA's own first), a book icon, the title and the first words. A opens one: its text in the small font, a screen at a time (the head says `1/3`); right or A turn the screen, left goes back, A on the last screen or B closes it.
- **The calls**: with [Gleaming Rivals](../gleaming_rivals/README.md) installed and Kris's number held, Kris calls when something another mod announces opens (the leaders' rematches after Red, the first wanderer...): once for each, only while you are outside (a town or a route), never twice in a row without a walk between. Once you hold Laser's number too, Laser makes three of them instead (the wanderer, the Rocket squads, the leaders' rematches). Without Gleaming Rivals, or before the number, nobody calls; the AGENDA and the GUIDE still show it all.
- **The news**: a station of the Pokegear's radio, GLEAMING NEWS at 17.5, between Oak's talk and the music. To Oak's show's tune it says the day and the part of the day and reads today's news, a line at a time: Crystal's own (the contest, the swarms...) and what the other mods add (the outbreak and the weather, Team Rocket...), then starts again. On a quiet day: `Nothing new today.`
- **Debug**: with [Gleaming Debug](../gleaming_debug/README.md), an Agenda tab: today's day and part of the day, how many rows each page has, the GUIDE's entries, the news lines, who calls; Calls lists every announcing call (told, due or later) and rings any of them now; Calls again lets them all ring once more.
- **A on a row** with a place opens the map with the cursor there, when the place is in the region you are in.
- Up and down move the cursor (the list scrolls, with arrows when there is more); right turns the page (Today, You, Week, GUIDE), left turns back and, from Today, goes to the radio; on Week left and right pick the day, left from Monday goes back to You and right from Sunday goes on to the GUIDE. Right from the radio comes to the AGENDA. B goes back home (Gleaming Pokegear) or to the icon strip (Crystal's).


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
| `call` | `when(ctx)`, `lines` (a list of texts, or a function of ctx answering one) | A phone call, once in a save, when `when` first answers true and the player is outside. |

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
- It wraps the engine's Pokegear (`src/ui/gen2/Pokegear.lua`: `visibleCards`, `update`, `drawClock`, `drawStrip`, and `drawPlayerIcon` on the map card to draw the marks under the player's icon, `stations` and `tuneRadio` for the news station on 17.5; permission `engine_internals`; it counts the logic steps through the public `input.step` hook) and changes nothing else in the game; it keeps the maps you enter in its own save data.
- With Gleaming Pokegear, it is that mod's app (Gleaming Pokegear's `exports.addApp`); without it, or with POKEGEAR CRYSTAL, its own card. A drawing error leaves the AGENDA out for the rest of the session and logs it.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
