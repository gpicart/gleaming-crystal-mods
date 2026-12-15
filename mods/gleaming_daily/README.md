# Gleaming Daily

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Things that change every day in the original Pokemon Crystal: an outbreak, the weather, an alpha Pokemon, a wandering trainer, the Champion's challenger, missions, an Underground market and a daily gift. Each day's are decided by the day and your trainer ID, so reloading never changes them and two players see different ones.

The plan is [docs/dev/events-plan.md](../../docs/dev/events-plan.md) (gleaming_daily, 9 pull requests). All nine done: 1, the day's rule and the options; 2, the outbreak; 3, the weather; 4, the alpha; 5, the wandering trainer; 6, the Champion's challenger; 7, the missions and their board; 8, the Underground market and the daily gift; 9, the debug tab, the AGENDA's rows and these docs.

## Options

Each event has its own ON/OFF row in the mod's OPTIONS page, all ON to start: OUTBREAK, DAILY WEATHER, ALPHA, WANDERER, CHALLENGER, MISSIONS, MARKET and DAILY GIFT. A row turned OFF counts at once.

## The outbreak

- Every day one Johto route with tall grass has an outbreak of a Pokemon that does not live there: about one wild Pokemon in five in that route's grass (Crystal's third grass slot), morning, day and night, at that slot's level. The next day the route is Crystal's again and another one has its outbreak.
- The Pokemon is one you can meet on land somewhere in Crystal (grass, caves, Headbutt trees, rocks), never a legendary, an Unown or a baby, and never one first met more than ten levels above the route's, and never an evolved Pokemon below the level it evolves at (no Arbok at level 3 on Route 29: an Ekans becomes Arbok at 22).
- After you enter the Hall of Fame, Kanto's routes can have it too.
- Oak's Pokemon Talk tells it: the first time you listen on a day, Oak names the outbreak and its route ("OAK: SENTRET / may be seen around / ROUTE 30."). The rest of the show is Crystal's.
- Crystal's phone swarms (Dunsparce, Yanma, Snubbull, Marill...) stay as they are.
- With Gleaming Wild's WILD on MIXED, a route's Gold and Silver Pokemon count as living there too, for the outbreak and the alpha.
- With Gleaming Scaling's WILD SCALING the outbreak's Pokemon is raised and evolves like any other of the route.
- OUTBREAK OFF: no outbreak, the radio is Crystal's.

## The daily weather

- Every day three Johto routes with tall grass (Kanto's too after the Hall of Fame) have a weather of the day: rain or harsh sunlight anywhere; snow on the cold routes (44, 45, 28), sandstorms on the rocky ones (26, 27, 45, 46; Kanto's 3, 4, 9, 10) and MIST on the forest, lake and marsh ones (29 to 32, 34, 38, 39, 43, Lake of Rage; Kanto's 2, 12 to 15, 24, 25).
- Rain falls on the map over a grey-blue shade; harsh sunlight gives the map a warm shade; snow drifts down in white flakes, sand blows across, MIST rolls by in slow fog banks. Both are drawn over the flat screen and over Gmarc's Gen 2 Voxel Mod's 3D, over the whole window at any shape (not only the 160 x 144 picture).
- Every battle on that route, wild or with a trainer, starts in the weather for the whole battle, with Crystal's line ("A downpour started!", "The sunlight got bright!"). Rain powers Water moves and weakens Fire moves, sunlight the other way round, as in Crystal; a move that sets another weather replaces it.
- Snow brings hail to its battles (with Gleaming Moveset, which has the move HAIL; without it, the snow is only on the map); sandstorm is Crystal's sandstorm. MIST works as the move Mist on both sides for the whole battle: no Pokemon's stats can be lowered by the other side (Growl, Screech, Intimidate), a Pokemon's own drops (Overheat) still happen, and a weather move ends it.
- On the map the weather covers the whole window, in 2D and in Gmarc's 3D, and stays behind a text box or a menu, as the map does.
- DAILY WEATHER OFF: Crystal's clear sky everywhere.

## The alpha

- Every day one wild Pokemon, far stronger than the others, stands in the tall grass of a route you have already walked (Johto; Kanto's too after the Hall of Fame). It is drawn with its party icon, as Crystal draws the Day-Care's Pokemon, and walks about one step round its spot.
- It is one of that route's grass Pokemon (any time of day), grown to the stage its level allows by level-up. Its level is the route's highest wild level + 8, all its DVs are 15 (with Gleaming IVs all its IVs are 31, and it can be shiny or female like any wild Pokemon) and it holds LEFTOVERS, its type's item, a MIRACLEBERRY or a GOLD_BERRY. With Gleaming Abilities it has its hidden ability when it has one.
- It never walks where it blocks a path or where you cannot reach it.
- Talk to it: "The wild ... looks far stronger than the others!", its cry, and a wild battle. Win, catch it or run, and it is gone until tomorrow's. Lose, and it waits for you.
- With Gleaming AI on IMPROVED or SHARP it fights like a trainer's boss instead of picking its moves at random, and never uses Explosion, Self-Destruct, Roar, Whirlwind or Teleport while it has another move.
- ALPHA OFF: no alpha.

## The wandering trainer

- From your second badge, every day one trainer waits on a route you have walked (never the alpha's), standing outside the grass where it blocks no path. It does not see you: talk to it to fight. One fight a day, won or lost.
- Ten of Crystal's classes (Cooltrainers, Black Belt, Psychic, Bird Keeper, Gentleman, Sage, Hiker, Beauty, Pokefan), each with its own team written by hand with Crystal's Pokemon: three Pokemon with two or three badges, four with four or five, five with six or seven, six from eight on.
- Its level is the strongest leader you have beaten's ace + 2. With Gleaming Scaling installed, that mod raises the team as it raises any trainer's.
- With Gleaming Difficulty on HARD or ULTRA the team has its written moves and held items and is trained like that mod's bosses; ULTRA brings six from your sixth badge on. On NORMAL, or without that mod, the Pokemon have Crystal's own moves for their level and hold nothing. With Gleaming Abilities each one has its written ability.
- Winning pays Crystal's money for the class and a small prize: a PP UP, a NUGGET, a RARE CANDY, a MAX REVIVE or a MAX ETHER.
- WANDERER OFF: no wanderer.

## The Champion's challenger

- Once you have beaten Red, every day one trainer waits in the Indigo Plateau's Pokemon Center to take your title. Talk to it to fight, once a day.
- You can lose without blacking out: no money lost, and your party is healed after the fight, won or lost.
- Your streak: every win adds one, a loss sets it back to 0, a day without a fight leaves it as it is. The best streak is kept too.
- Twenty-four teams of six, written by hand with Crystal's Pokemon, in four tiers by your streak: fully evolved Pokemon from 0, stronger ones from 5, with Dragonite or Tyranitar from 10, with a legendary bird or beast or Mewtwo from 20. They always have their written moves and held items; Gleaming Difficulty's HARD and ULTRA train them like that mod's bosses, and with Gleaming Abilities each has its written ability.
- Its level is the higher of 70 and your strongest Pokemon's, plus one for each defense in your streak, up to 100.
- Winning pays Crystal's money for the class and a NUGGET; every fifth win in a row adds a PP UP or a RARE CANDY, in turn.
- Crystal keeps no record of Red beaten, so this mod notes it: a save that beat Red before the mod was installed fights him again on Mt. Silver (he is always there).
- CHALLENGER OFF: no challenger.

## The missions

- Once you have the POKéGEAR, every day brings three missions, drawn from: beat 3 or 5 trainers, knock out 10 or 20 wild Pokemon, catch 2 or 3 Pokemon, catch a Pokemon of one type (a type living on the routes you have walked), hatch an Egg (when one is in your party), walk 1,000 or 2,000 steps, fish up 2 Pokemon (with a rod in your bag). A mission not finished is gone the next day.
- They are read on a cork board on the wall of every Pokemon Center, above the floor right of the counter: each mission with its progress.
- A mission done: at your next step, "Mission complete!" and its prize, a RARE CANDY, a PP UP, a NUGGET or one of Crystal's berries (an ABILITY CAP too with Gleaming Abilities installed; with Gleaming Exp installed and its CANDY JAR in your bag, an Exp. Candy too, into the jar: an S under 4 badges, an M under 8, then an M or an L), and ¥1000. A full pocket sends the item to your PC.
- MISSIONS OFF: no missions and no board.

## The Underground market

- A seller stands in Goldenrod's Underground, in the shops' corridor. Until the Radio Tower is free he waits for Team Rocket to leave town.
- Every day he sells five things, one of each, through Crystal's own bargain shop: drawn from the six evolution stones, RARE CANDY, PP UP, LEFTOVERS, AMULET COIN, SCOPE LENS, QUICK CLAW, KING'S ROCK and FOCUS BAND, nothing a mart sells. A row bought is sold out until tomorrow; Crystal's own bargain shop is not touched.
- MARKET OFF: no seller.

## The daily gift

- Your own PC (the one in your room) has a MYSTERY GIFT row after MAIL BOX, from the start of the game. Once a day it gives a gift: one day in ten a RARE CANDY, four in ten a decoration you do not own yet (sent home, as Mom's purchases are), otherwise a berry or an ETHER. A full pocket sends an item to your PC.
- A second visit the same day: "No new gift today."
- DAILY GIFT OFF: no row.

## The day

- With Gleaming Clock installed, the day is that mod's day: a short day of 72 minutes means a new outbreak every 72 minutes of play.
- Without it, the day is your computer's date, and the events change at your computer's midnight.
- A day only goes forward: putting the computer's clock back never gives you yesterday's events again.

## In the AGENDA

With Gleaming Frontier installed, the events pay Battle Points (BP), spent at its BP shop:

- a mission pays its item and 3 BP, in place of the ¥1000;
- the wanderer pays 3 BP on top of its money and prize;
- the challenger pays 3 BP on top of the rest, one more every five defenses in a row, 10 at most.

Without it, the money is as above.

With Gleaming Agenda installed:

- its **Today** page has a row for each of the day's events: the outbreak (once Oak has told it), the rain and the sunlight with their routes, the alpha, the wanderer and the challenger with where they wait (ticked once fought), the three missions with their progress, what is left at the market and whether the gift waits;
- its **You** page has the challenger's best streak, once you have beaten Red;
- the Pokegear's map marks the outbreak's, the weather's, the alpha's and the wanderer's routes; the news station reads the outbreak and the weather;
- its **GUIDE** has an entry for each event;
- the announcing calls tell you when the first wanderer, the first challenger and the market are there.

Without it, nothing changes.

## In the debug menu

With Gleaming Debug installed (a development tool, never in a Release), the Mods page has a Daily card: the eight ON/OFF rows, then **Day** (today's number), **Outbreak**, **Alpha**, **Wanderer** and **Challenger** (what is there today; A goes there), **Alpha again**, **Wanderer again** and **Challenger again** (today's back after a fight), **Red beaten** (A switches it), **Streak +5**, **Missions** (A finishes all three, paid at the next step), **Market** (A restocks it) and **Gift again**.

## For other mods

    local daily = mod.find("gleaming_daily")
    if daily then
      local e = daily.exports
      e.today()                 -- the day now, a whole number that only grows
      e.trainerId()             -- the save's trainer ID
      e.on("outbreak")          -- whether an event's row is ON
      e.roll(n, "my_mod")       -- 0 .. n-1 for today and this player ("my_mod" keeps your rolls apart)
      e.pick(list, "my_mod")    -- one entry of a list, the same way
      e.onNewDay(function(day, previous, reason) end) -- once per new day
      e.outbreak()              -- { map, species, day, level } or nil
      e.outbreakTold()          -- whether Oak has told it today
      e.weather()               -- { [map] = "rain" | "sun" } for today
      e.weatherHere()           -- the weather where the player stands, or nil
      e.alpha()                 -- { map, x, y, species, level, item, day } or nil
      e.alphaGone()             -- whether today's alpha was fought
      e.wanderer()              -- { map, x, y, classRow, name, ... } or nil
      e.wandererDone()          -- whether today's wanderer was fought
      e.redBeaten()             -- whether the player has beaten Red (this mod's note)
      e.challenger()            -- { map, x, y, streak, done, ... } or nil
      e.challengerRecord()      -- { streak, best }
      e.missions()              -- { day, rows = { { kind, n, type, item, done }, ... } } or nil
      e.missionProgress(row)    -- how far a mission is today
      e.market()                -- { day, rows = { { item, price }, ... }, sold } or nil
      e.giftWaiting()           -- whether today's gift waits in the room's PC
    end

The mod keeps the last day it saw in its own save data and hears a new day on loading a game, entering a map and on Crystal's `clock.day_changed`. The outbreak goes through `encounter.roll` (priority -5, inside Gleaming Scaling's link), and Oak's line through a wrap of the radio's `printLine` (permission `engine_internals`: no hook hands over a radio line). The weather is drawn on `render.hud` while no screen is open over the map, and set on the engine's battle at `battle.started`.

## Installing

From gen1recomp's mod manager, or download `gleaming_daily-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Works alone, and beside every other mod of this repository: Gleaming Clock sets the day, Gleaming Scaling raises the alpha and the wanderer, Gleaming Difficulty and Gleaming Abilities give the wanderer's and the challenger's teams their HARD sets and abilities, Gleaming Agenda shows the day's events, Gleaming Debug adds the Daily tab.
- Another mod that also adds people to the routes' grass, Goldenrod's Underground or the Pokemon Centers' top wall may stand on the same cell as this one's.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
