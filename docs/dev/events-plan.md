# Gleaming Crystal's events as mods: plan

The things that happen in Gleaming Crystal's world, for the ORIGINAL
Pokemon Crystal on gen1recomp: its own clock, its daily events, Team
Rocket's heists, the rematches, the AGENDA that lists them and the
records that count them. The earlier plans carried over the rules, the
options and the screens; this one carries over what is on today.

Status: plan, nothing coded.

## What exists today

**In gen1recomp (v0.4.7), for Crystal**

- Crystal's clock as the cartridge keeps it: the computer's clock read
  through the hour and the weekday the player gave at the start. The time
  of day the world is in goes through a public hook (`world.tod`), and a
  change of day is announced (`clock.day_changed`).
- Crystal's own weekly life: the Bug-Catching Contest, the weekday
  siblings, the Lucky Number, the phone's rematches and gifts, the swarms,
  Kurt's balls, the Day-Care's Egg, Buena's password, the Dept. Store's
  rooftop sale, Mt. Moon Square, Union Cave's Lapras.
- Public hooks for what an event needs: the wild table and the species of
  an encounter, a trainer's party before a battle, talking to somebody,
  objects appearing and disappearing, a map being entered, a script's
  commands, an incoming phone call and the contact list, a radio channel,
  the rows of the START menu and of OPTIONS.
- Gleaming Moveset already places item balls and people on Crystal's
  maps, and Gleaming Pokegear already adds radio stations, so both
  techniques are proven on the real game.

**In Gleaming Crystal**

- A clock of its own (DAY LENGTH), the bed that sleeps until a period, a
  slow dusk.
- Things that follow the day and the trainer ID: the outbreak, the
  weather, the alpha, the wandering trainer, the Champion's challenger,
  the missions, the Underground market, the daily Mystery Gift.
- Team Rocket's heists and hand-written Rocket teams.
- REMATCH for any beaten trainer and the leaders' daily rematches after
  Red.
- The AGENDA card of the Pokegear, the GUIDE, the calls that announce
  what opens, the day's icons on the map, a news station.
- RECORDS, counters, achievements with prizes and the COMPLETION page.
- And the large pieces: a house, a weekly cup, Trial Isle with its Battle
  Hall and Battle Arcade, two more rivals with a story of their own.

**Not in Crystal, so not carried over as they are**

- Polished's species, forms and items. Rocket teams, the wanderer's and
  the challenger's teams are written again with Crystal's 251, and prizes
  are Crystal's items (an item of another Gleaming mod joins the prizes
  when that mod is installed).
- Hail and a fourth time of day. The daily weather is rain or sun, and
  the bed offers morning, day and night.
- Abilities: the alpha's hidden ability exists only with Gleaming
  Abilities installed.
- Battle Points, planting Berries, Polished's tilesets: what the house,
  the cup and Trial Isle are built on. See "Left out".
- The Orange Islands, Super Fly's regions, the Frontier's brains and the
  hints for Polished's hidden events: they are about maps and people
  Crystal does not have.

**In the mod index**

- `trainer_rematch` (widely used): a beaten trainer offers a rematch.
  The REMATCH row of `gleaming_rematch` stands down when it is installed,
  as Gleaming Comforts does with the running mods; the leaders' rematches
  stay.
- `recomp_achievements`: the achievement lists RetroAchievements
  publishes. `gleaming_records` is another thing (the trainer card's
  pages, counters, completion) and both can be installed.
- `gmarcs_gen2_celebi_time_travel`: the GS Ball event. Not repeated here.
- `indigo_conference` (a tournament circuit) and `battle_factory_recomp`:
  close to the cup and the facilities that this plan leaves out.
- Nothing for a clock of the game's own, daily events, Rocket heists,
  leaders' rematches or an agenda.

## Six mods

| Mod | What it adds | Depends on |
| --- | --- | --- |
| `gleaming_clock` | The game's own clock (DAY LENGTH), the bed, the slow dusk | nothing |
| `gleaming_agenda` | The AGENDA in the Pokegear, the GUIDE, the announcing calls, the map's day icons, the news station | `gleaming_ui` |
| `gleaming_daily` | Outbreak, weather, alpha, wandering trainer, Champion's challenger, missions, market, daily gift | nothing |
| `gleaming_rockets` | Team Rocket's heists and their teams | nothing |
| `gleaming_rematch` | REMATCH and the leaders' daily rematches after Red | nothing |
| `gleaming_records` | RECORDS, counters, achievements, COMPLETION | nothing |

Six and not one: each is a thing a player may want alone (a short day
without any event, heists without an agenda), and each has one line to
say in the index. None needs another to work. When others are installed
they find each other at start-up, as the other Gleaming mods do.

## Decisions

1. **One meaning of "today".** With `gleaming_clock` installed, the day
   is its day counter. Without it, the day is the computer's date. Every
   daily thing follows from the day and the trainer ID, so a reload does
   not change it and two players see different ones. Each mod carries its
   own small copy of this rule (a mod's tests never use another mod's
   folder).
2. **The clock is the mod's, the periods are Crystal's.** DAY LENGTH is
   72 MIN (the default: installing the mod means wanting it), 3 H, 24 MIN
   or PC CLOCK. It runs while a save is loaded and stops on the title
   screen. Morning, day and night keep Crystal's hours. Timers that are
   timers stay in real time (the Bug-Catching Contest's twenty minutes,
   the phone's waits). Removing the mod gives the computer's clock back,
   and the save is not touched in a way the engine cannot read.
3. **A new game with the clock** starts on the hour the player sets, on a
   Monday, and Mom does not ask about the weekday or daylight saving.
4. **The bed** in the player's room asks "Sleep until" MORNING, DAY or
   NIGHT and moves the clock forward. It does not heal. It works on PC
   CLOCK too (the mod keeps the offset).
5. **Every event has its own ON/OFF row.** There is no single EXTRAS
   switch across mods. All start ON: installing the mod is asking for
   them.
6. **The AGENDA is a list other mods add to.** `gleaming_agenda` exports
   a small registry: a mod gives a row (icon, text, page, done or not),
   an entry of the GUIDE, a mark on the map, a line of news, and a thing
   to announce by phone. Alone, the AGENDA lists Crystal's own weekly
   life, which is already worth a card. It is a fourth card of Crystal's
   Pokegear, and an app of the dock with Gleaming Pokegear.
7. **Who calls.** Crystal has no Lyra. The announcing calls are Mom's
   (she is in the phone from the start): once for each thing that opens,
   only while the player is outside, never twice.
8. **The outbreak and Crystal's swarms are two things.** The outbreak is
   one species a day in a route's grass that does not live there; the
   phone's swarms stay as they are. Oak's talk or the news station tells
   it; until then the map does not mark it.
9. **The alpha, the wanderer and the challenger** stand only where the
   player can walk to and never block a path. Their teams and species are
   Crystal's. With Gleaming Scaling, Gleaming AI and Gleaming Difficulty
   installed they follow those mods' options; alone, they use Crystal's
   levels raised by a simple rule of their own and Crystal's AI.
10. **The heists start once the Radio Tower is free**, three days a
    place, never the same twice in a row: the Slowpoke Well, Goldenrod's
    Underground, the hideout under Mahogany's shop, the Radio Tower and
    Union Cave, and Kanto places after the Hall of Fame. Three grunts and
    an executive, Team Rocket's song until the executive falls, a prize
    for driving them out.
11. **Rocket teams.** The story's Rocket battles get hand-written teams
    with the 251, same number of Pokemon and same levels, behind a ROCKET
    TEAMS row (GLEAMING or CRYSTAL). The executives keep Crystal's class
    names; the later games' names are not Crystal's.
12. **The leaders' rematches** open once Red is beaten: each of the
    sixteen leaders, in their gym, once a day, with a second team written
    by hand. Money is paid; the badge and the TM are not given again.
13. **A rematch's team** is the trainer's own. With Gleaming Scaling
    installed it is raised to the player's level by that mod's rule.
14. **Records are the mod's own save data**, counted from the day it is
    installed (what the engine's save already knows, such as badges, the
    Pokedex and the play time, is read from it and so counts from the
    start). Achievements pay Crystal's items, once each.
15. **COMPLETION counts Crystal**: badges, the Pokedex, the Unown, the
    trainers beaten, the item balls taken, the legendaries, the phone's
    numbers, the decorations; and a row for each installed events mod.

## Pull requests

A picture of how it will look, painted over the real game and sent for
approval, comes before every pull request that changes a screen or a
map. Each one has unit tests and a driver on the Crystal ROM, and updates
its mod's README and the CHANGELOG. The last pull request of each mod
adds its Gleaming Debug tab, its rows in the AGENDA's registry and the
closing docs.

**gleaming_clock (4)**
1. Skeleton, the clock and the day counter, DAY LENGTH, the exports the
   other mods read.
2. The new game's start and the bed.
3. The slow dusk, on the flat screen and with Gmarc's Gen 2 Voxel Mod.
4. Closing.

**gleaming_agenda (6)**
1. Skeleton, the registry, and the rows of Crystal's own weekly life as
   data, with tests against the game's events. No screen yet.
2. The AGENDA card: Today and You, in Crystal's Pokegear and in Gleaming
   Pokegear's dock.
3. The Week page and the TO DO filter.
4. The day's icons on the Pokegear's map.
5. The GUIDE and Mom's announcing calls.
6. The news station, closing.

**gleaming_daily (9)**
1. Skeleton, the day's rule, the option rows.
2. The outbreak.
3. The daily weather: rain on the map, and the battle starting in it.
4. The alpha.
5. The wandering trainer.
6. The Champion's challenger.
7. The missions and their board in the Pokemon Centers.
8. The Underground market and the daily gift at the room's PC.
9. Closing.

**gleaming_rockets (5)**
1. Skeleton and the rotation: which place, which day, what ends it.
2. The squads in the five Johto places, the song, the prize.
3. The Radio Tower taken whole, and the Kanto places.
4. ROCKET TEAMS: the story's teams written again.
5. Closing.

**gleaming_rematch (3)**
1. Skeleton and REMATCH, standing down for `trainer_rematch`.
2. The leaders' rematches after Red and their second teams.
3. Closing.

**gleaming_records (5)**
1. Skeleton and the counters.
2. The RECORDS pages on the trainer card.
3. The achievements and their prizes.
4. The COMPLETION page.
5. Closing.

Order: the six are independent, since each looks for the others only at
start-up, so their first pull requests can run in parallel. Within the
family, `gleaming_clock` and `gleaming_agenda` go first when a choice has
to be made: the clock gives the others short days to test with, and the
agenda's registry is what the closing pull requests of the rest write to.

## What Lyra would cost

Decision 7 gives the announcing calls to Mom because Crystal has no Lyra:
she is a character of the later games, and neither her sprite nor her
lines are in the ROM. Bringing her in can be done at three sizes.

| Size | What the player gets | Cost |
| --- | --- | --- |
| A voice on the phone | LYRA is a number of the phone from the start (her first call says Prof. Elm gave her yours), and the announcing calls are hers | No pull request more: it is `gleaming_agenda` pull request 5 with another name on the calls. Mom's and Lyra's lines are written either way |
| A neighbour | The same, and she lives in the player's neighbour's house in New Bark Town, a house Crystal already has: she introduces herself there, gives her number, and says a line that follows the story when visited | One pull request more in `gleaming_agenda` (7 in all), with a picture first. Her overworld sprite is the cost: see below |
| A character | The same, and she battles and walks into the story as in Gleaming Crystal | A plan of its own, the size of the extra rivals': a trainer picture, teams, scenes on many maps. Not part of this plan |

**Her sprite.** Two ways, both without anything taken from another
project:

- Crystal's own second protagonist, read from the player's ROM: the game
  has her walking sprite whichever protagonist is played, so it costs
  nothing to draw. Played as the girl, the neighbour would look like the
  player, so she takes another palette.
- A sprite of Lyra drawn for the mod, in code as the other Gleaming mods
  draw their icons: standing and walking in three directions. It is the
  one piece of this plan that is art and not code, sent as a picture for
  approval before anything else.

With Gleaming Pokegear the phone list shows a sprite beside each number,
so even the first size needs one of the two.

**What does not change.** The registry of `gleaming_agenda` names no
caller: a mod says what to announce and the agenda picks who says it. So
the caller can change later without touching the other five mods, and the
pull requests already started do not depend on this choice.

Recommended: the neighbour, with Crystal's own sprite. Until the owner
picks, decision 7 stands.

## Left out

- **A house, the weekly cup, Trial Isle with the Battle Hall and the
  Battle Arcade.** In Gleaming they stand on Polished's tilesets, Berry
  planting and Battle Points. On Crystal they are new work, not a port: a
  brainstorm and a plan each, later. The trophy case and the guest book
  go with the house.
- **The two extra rivals and their story.** Content with scenes on many
  maps; a plan of its own if wanted.
- **The Orange Islands, Super Fly, the Frontier's brains, the hints for
  Polished's hidden events.** They need maps and people Crystal does not
  have. The GS Ball event already has a mod in the index.
- **Shiny trainers**: a row for Gleaming Shiny, not an event.
- **The evolution, trade and Hall of Fame screens**: part of the
  GleamingUI family, not events.
- **Challenges, the Nuzlocke, the randomizer, any starter**: rules of a
  run, and the index has mods for most of them.
- **A second round of the Elite Four**, the map's count of trainers and
  item balls per place: can come later if wanted.
