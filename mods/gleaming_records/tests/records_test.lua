-- Gleaming Records PR 1 (docs/dev/events-plan.md): the counters, the mod
-- loaded by gen1recomp's own loader as if Crystal were running
-- (tests/modkit), and the notices shaped as the engine sends them.
--
-- No ROM: the game is the driver's (tests/drivers/counters.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Runtime = require("src.mods.Runtime")
local Counters = require("mods.gleaming_records.src.Counters")

local MOD = "mods/gleaming_records"

-- A store shaped as mod.save.
local function newStore()
  local bucket = {}
  return {
    bucket = bucket,
    get = function(_, k, default)
      if bucket[k] == nil then return default end
      return bucket[k]
    end,
    set = function(_, k, v) bucket[k] = v end,
  }
end

-- ---------------------------------------------------------- the counts

do
  local s = newStore()
  T.eq(Counters.get(s, "caught"), 0, "nothing counted yet reads 0")
  T.eq(Counters.add(s, "caught"), 1, "add counts one")
  T.eq(Counters.add(s, "caught", 4), 5, "or several")
  T.eq(Counters.add(s, "alphas"), nil, "a key that is not the mod's own is refused")
  T.eq(Counters.add(s, "playTime"), nil, "the play time is the save's, never counted")
  T.eq(Counters.set(s, "steps", Counters.MAX + 10), Counters.MAX, "a counter stops at seven digits")
  T.eq(Counters.add(s, "steps"), Counters.MAX, "and stays there")
  T.eq(Counters.set(s, "steps", -3), 0, "never below zero")
  T.eq(Counters.add(nil, "caught"), nil, "no game loaded: nothing to count in")
  T.eq(Counters.get(nil, "caught"), 0, "and nothing to read")
end

T.eq(Counters.playTime({ playTime = { hours = 12, minutes = 5 } }), "12:05", "the play time as H:MM")
T.eq(Counters.playTime({}), "0:00", "a save without one reads 0:00")

-- ---------------------------------------------------------- the rows

do
  local s = newStore()
  Counters.add(s, "trainerWins", 3)
  local rows = Counters.rows(s, { playTime = { hours = 1, minutes = 2 } })
  local keys = {}
  for i, r in ipairs(rows) do keys[i] = r.key .. "=" .. r.value end
  T.eq(table.concat(keys, ","),
    "trainerWins=3,wildKOs=0,caught=0,hatched=0,shiniesMet=0,steps=0,playTime=1:02", "the own rows, in order")
  T.check(not Counters.register({ key = "caught", label = "X", value = function() return 1 end }),
    "another mod cannot take an own key")
  T.check(not Counters.register({ key = "alphas", label = "Alphas" }), "a row needs a value")
  T.check(Counters.register({ key = "alphas", label = "Alphas", after = "shiniesMet",
    value = function() return 7 end }), "another mod's row, after Shinies")
  T.check(Counters.register({ key = "heists", label = "Heists", value = function() error("broken") end }),
    "another mod's row, last")
  T.check(Counters.register({ key = "alphas", label = "Alphas", after = "shiniesMet",
    value = function() return 8 end }), "registered again: replaced, not doubled")
  rows = Counters.rows(s, {})
  keys = {}
  for i, r in ipairs(rows) do keys[i] = r.key .. "=" .. r.value end
  T.eq(table.concat(keys, ","),
    "trainerWins=3,wildKOs=0,caught=0,hatched=0,shiniesMet=0,alphas=8,steps=0,playTime=0:00,heists=-",
    "other mods' rows in their places; a broken one shows -")
  Counters.extra = {}
end

-- ---------------------------------------------------------- the mod

local run = T.sdk.loadMods({ MOD }, { generation = 2 })
local entry = run.mods.gleaming_records
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_records

Runtime.emit("world.stepped", { mapId = "ROUTE_29", x = 1, y = 1 })
T.eq(exports.get("steps"), 0, "before a game is loaded nothing is counted")

local save = { playTime = { hours = 3, minutes = 7 } }
run.loader.events:emit("game.ready", { game = { save = save } })

-- The battle's own notice and then its screen's, as Crystal's battles send
-- them: { battle = core } and { battle = screen, screen.battle = core }.
local function battle(opts)
  local core = { wild = opts.wild, enemy = opts.enemy or {}, trainer = (not opts.wild) and { classId = 1 } or nil }
  local screen = { battle = core, tutorial = opts.tutorial, link = opts.link }
  Runtime.emit("battle.started", { battle = core, kind = opts.wild and "wild" or "trainer" })
  Runtime.emit("battle.started", { battle = screen, kind = opts.wild and "wild" or "trainer" })
  core.outcome = opts.result
  Runtime.emit("battle.ended", { battle = core, result = opts.result })
  Runtime.emit("battle.ended", { battle = screen, result = opts.result })
  -- A third notice from the same screen changes nothing either.
  Runtime.emit("battle.ended", { battle = screen, result = opts.result })
end

battle({ wild = true, result = "win" })
T.eq(exports.get("wildKOs"), 1, "a wild Pokemon knocked out counts once, not once per notice")
battle({ wild = true, result = "run" })
battle({ wild = true, result = "caught" })
T.eq(exports.get("wildKOs"), 1, "running or catching is no knock-out")
battle({ wild = false, result = "win" })
T.eq(exports.get("trainerWins"), 1, "a trainer battle won")
battle({ wild = false, result = "lose" })
T.eq(exports.get("trainerWins"), 1, "a lost one is not")
battle({ wild = false, result = "win", link = true })
T.eq(exports.get("trainerWins"), 1, "a link battle never counts")
battle({ wild = true, result = "win", tutorial = true, enemy = { shiny = true } })
T.eq(exports.get("wildKOs"), 1, "nor the catching tutorial")
T.eq(exports.get("shiniesMet"), 0, "not even its Pokemon")
battle({ wild = true, result = "run", enemy = { shiny = true } })
T.eq(exports.get("shiniesMet"), 1, "a shiny wild Pokemon met, fled from")
battle({ wild = false, result = "win", enemy = { shiny = true } })
T.eq(exports.get("shiniesMet"), 1, "a trainer's shiny is not met in the wild")

do
  local mon = { species = "PIDGEY" }
  Runtime.emit("pokemon.caught", { mon = mon, species = "PIDGEY", destination = "party" })
  Runtime.emit("pokemon.caught", { mon = mon, species = "PIDGEY", destination = "party" })
  T.eq(exports.get("caught"), 1, "a Pokemon caught counts once")
  Runtime.emit("pokemon.caught", { mon = { species = "RATTATA" }, destination = "box" })
  T.eq(exports.get("caught"), 2, "another one")
end

Runtime.emit("egg.hatched", { mon = {}, species = "TOGEPI", slot = 1 })
T.eq(exports.get("hatched"), 1, "an Egg hatched")
for _ = 1, 25 do Runtime.emit("world.stepped", { mapId = "ROUTE_29", x = 1, y = 1 }) end
T.eq(exports.get("steps"), 25, "steps walked")

do
  local by = {}
  for _, r in ipairs(exports.rows()) do by[r.key] = r.value end
  T.eq(by.playTime, "3:07", "the play time is read from the save")
  T.eq(by.caught, "2", "rows show the counts as text")
end

T.eq(save.counters, nil, "nothing written beside Crystal's fields")
T.eq(type(run.loader.modSave.gleaming_records), "table", "the counts are in the mod's own save data")
T.eq(run.loader.modSave.gleaming_records.counters.steps, 25, "under counters")

-- ---------------------------------------------------------- the card's page

local CardPage = require("mods.gleaming_records.src.CardPage")
do
  local list = CardPage.list({ { key = "trainerWins", label = "Trainers", value = "3" },
    { key = "playTime", label = "Time", value = "1:00" }, { key = "alphas", label = "Alphas", value = "2" } })
  T.eq(#list, 2, "the page leaves the play time out (page 1 shows it)")
  T.eq(list[1].label, "TRAINERS", "labels in Crystal's capitals")
  T.eq(CardPage.clamp(5, 7), 2, "seven rows: the top row stops at 2")
  T.eq(CardPage.clamp(0, 7), 1, "and never above the first")
  T.eq(CardPage.clamp(3, 4), 1, "rows that fit never scroll")
end

-- The real card's functions, wrapped: one page more, and the page drawn.
do
  local TrainerCard = require("src.ui.gen2.TrainerCard")
  local card = setmetatable({ save = { player = { kantoBadges = {} } }, page = 1, frames = 0 }, TrainerCard)
  T.eq(card:pages(), 5, "Crystal's two pages, RECORDS, RECORDS 2 and COMPLETION")
  card.save.player.kantoBadges = { BOULDER = true }
  T.eq(card:pages(), 6, "with Kanto's page: six")
  local pressed = {}
  card.game = { input = { wasPressed = function(_, b) return pressed[b] end } }
  card.page = 3
  pressed.right = true
  card:update(0)
  T.eq(card.page, 4, "RIGHT from Kanto's page: RECORDS")
  card:update(0)
  T.eq(card.page, 5, "RIGHT again: RECORDS 2")
  card:update(0)
  T.eq(card.page, 6, "RIGHT again: COMPLETION")
  card:update(0)
  T.eq(card.page, 1, "RIGHT from COMPLETION: back to the status page")
end

-- ---------------------------------------------------------- the marks

local Marks = require("mods.gleaming_records.src.Marks")
do
  local data = { pokemon = {} }
  for _, id in ipairs({ "PIDGEY", "RATTATA", "MEW", "CELEBI" }) do data.pokemon[id] = { baseStats = {} } end
  local sv = { player = { badges = {}, kantoBadges = {} }, pokedex = { caught = { PIDGEY = true } } }
  local m = Marks.compute(sv, { data = data })
  T.check(not m.dex and not m.champion and not m.badges and not m.red, "a new game: no mark")
  sv.pokedex.caught.RATTATA = true
  T.check(Marks.compute(sv, { data = data }).dex, "Pokedex: every species but Mew and Celebi")
  for i = 1, 8 do sv.player.badges[i] = true; sv.player.kantoBadges[i] = true end
  m = Marks.compute(sv, { data = data, hofEntered = true, red = true, shinyCaught = 1,
    event = function(name) return name == "EVENT_FOUGHT_SNORLAX" end })
  T.check(m.badges and m.champion and m.red and m.shiny, "16 badges, the Hall of Fame, Red, a shiny")
  T.check(m.snorlax and not m.sudowoodo, "an event flag: Snorlax fought, Sudowoodo not")
  sv.unownDex = {}
  for i = 1, 26 do sv.unownDex[i] = i end
  sv.battleTower = { best = 7 }
  for _, id in ipairs(Marks.BEASTS) do sv.pokedex.caught[id] = true end
  sv.boxes = { {}, { { level = 100 } } }
  m = Marks.compute(sv, { data = data })
  T.check(m.unown and m.tower and m.beasts and m.level100, "Unown, Tower, the beasts, a level 100 in a box")
  T.check(not m.eevee and not m.lugia, "Eeveelutions and Lugia not yet")
  T.check(Marks.register({ key = "hardHof", label = "Hard HoF", met = function() return true end, after = "champion" }),
    "another mod's mark, after Champion")
  T.check(not Marks.register({ key = "red", label = "X", met = function() return true end }), "never an own key")
  local rows = Marks.rows(sv, { data = data })
  T.eq(rows[2].key, "hardHof", "placed after Champion")
  T.check(rows[2].met and rows[2].done, "met, and done the same")
  T.eq(#rows, #Marks.LIST + 1, "every own mark and the other one")
  Marks.extra = {}
end

-- ---------------------------------------------------------- the achievements

local Achievements = require("mods.gleaming_records.src.Achievements")
do
  local s = newStore()
  local counts = { caught = 60, steps = 999 }
  local due = Achievements.due(s, function(k) return counts[k] or 0 end)
  T.eq(#due, 3, "Caught 60: three tiers due (10, 25, 50); Steps 999 none")
  T.eq(due[1].at .. "," .. due[3].at, "10,50", "in order")
  Achievements.markPaid(s, "caught", 1)
  Achievements.markPaid(s, "caught", 3)
  T.eq(Achievements.paid(s, "caught"), 1, "only the next tier is marked paid")
  T.eq(#Achievements.due(s, function(k) return counts[k] or 0 end), 2, "two left")
  local lines = Achievements.lines(due[3], function(id) return id:gsub("_", " ") end, "CHRIS", { false, true, false })
  T.eq(lines[1], "Achievement!\nCaught: 50", "the title box")
  T.eq(lines[2], "CHRIS received\nFAST BALL×2.", "an item box")
  T.eq(lines[3], "HEAVY BALL×2 went\nto your PC.", "a full pocket: the PC")
  T.eq(Achievements.number(100000), "100,000", "numbers with commas")
  for key, tiers in pairs(Achievements.TIERS) do
    for _, tier in ipairs(tiers) do
      for _, l in ipairs(Achievements.lines({ key = key, index = 1, at = tier.at, items = tier.items },
          function(id) return id:gsub("_", " ") end, "CHRISTY")) do
        for line in l:gmatch("[^\n]+") do
          T.check(#line:gsub("[\128-\191]", "") <= 18, "fits Crystal's box: " .. line)
        end
      end
    end
  end
end

-- ---------------------------------------------------------- the completion

local Completion = require("mods.gleaming_records.src.Completion")
do
  local data = {
    pokemon = { BULBASAUR = { baseStats = {} }, MEW = { baseStats = {} }, CELEBI = { baseStats = {} },
      LUGIA = { baseStats = {} }, EGG = { baseStats = {} } },
    gen2Constants = { eventFlagOrder = { [11] = "EVENT_BEAT_YOUNGSTER_JOEY", [12] = "EVENT_BEAT_X",
      [21] = "EVENT_ROUTE_30_ANTIDOTE" } },
    gen2Maps = { maps = {
      A = { objects = { { trainer = { event = 10 } }, { trainer = { event = 11 } }, { trainer = { event = 10 } },
        { trainer = { event = 65535 } }, { itemball = {}, eventFlag = 20 }, { itemball = {}, eventFlag = 65535 } } },
    } },
  }
  local f = Completion.flags(data)
  T.eq(#f.trainers, 2, "trainers by their own flag, each once, no flagless one")
  T.eq(#f.items, 1, "item balls by the flag that hides them")
  local set = { [10] = true, [20] = true }
  local mid = { pokedex = { caught = { BULBASAUR = true, MEW = true, LUGIA = true } },
    player = { badges = { ZEPHYR = true }, kantoBadges = {} }, unownDex = { 1, 2 } }
  local rows = Completion.rows(mid, { data = data, flag = function(id) return set[id] == true end,
    marks = { { done = true }, { done = false } }, prizes = { 5, 25 } })
  local by = {}
  for _, r in ipairs(rows) do by[r.key] = r end
  T.eq(by.dex.have .. "/" .. by.dex.all, "2/2", "the Pokedex leaves Mew, Celebi and the Egg out")
  T.eq(by.badges.have .. "/" .. by.badges.all, "1/16", "badges of both regions")
  T.eq(by.unown.have, 2, "Unown forms")
  T.eq(by.legends.have, 1, "Lugia is a legend")
  T.eq(by.trainers.have .. "/" .. by.trainers.all, "1/2", "trainers beaten")
  T.eq(by.items.have .. "/" .. by.items.all, "1/1", "item balls taken")
  T.eq(by.marks.have .. "/" .. by.marks.all, "1/2", "marks done")
  T.eq(by.prizes.have .. "/" .. by.prizes.all, "5/25", "prizes paid")
  T.eq(Completion.total({ { have = 1, all = 1 }, { have = 0, all = 2 }, { have = 0, all = 0 } }), 50,
    "the total: the mean of the rows' shares, empty rows left out")
  T.eq(Completion.total({ { have = 2, all = 3 } }), 66, "floored")
  T.eq(Completion.register({ key = "alphas", label = "Alphas", count = function() return 3, 4 end, after = "legends" }),
    true, "another mod's row")
  T.eq(Completion.register({ key = "dex", count = function() return 1, 1 end }), false, "never over an own row")
  rows = Completion.rows(mid, { data = data })
  T.eq(rows[5].key, "alphas", "the row after the one it names")
  Completion.extra = {}
  local counts = CardPage.counts({ { key = "dex", label = "Pokédex", have = 61, all = 249 } })
  T.eq(counts[1].value, "61/249", "have/all on the page")
end

-- ---------------------------------------------------------- the agenda

local Agenda = require("mods.gleaming_records.src.Agenda")
do
  local row = Agenda.completionRow(42)
  T.eq(row.title .. " " .. row.progress[1] .. "/" .. row.progress[2], "Completion 42/100", "the share over a bar")
  T.eq(row.done, nil, "no tick before 100")
  T.eq(Agenda.completionRow(100).done, true, "a tick at 100")
  local p = Agenda.prizeRow({ { key = "caught", label = "Caught", count = 18, at = 25 },
    { key = "steps", label = "Steps", count = 900, at = 1000 } })
  T.eq(p.detail .. " " .. p.progress[1] .. "/" .. p.progress[2], "Steps 900/1000", "the counter closest to its tier")
  T.eq(Agenda.prizeRow({}), nil, "no row once every tier is paid")
  local added = {}
  local a = { API = 1, add = function(spec) added[#added + 1] = spec; return true end }
  T.eq(Agenda.register(a, { total = function() return 7 end, nexts = function() return {} end }), 3,
    "two You rows and a GUIDE entry")
  T.eq(added[1].rows().progress[1], 7, "the Completion row reads the share")
  T.eq(added[2].rows(), nil, "the prize row hides with no tier left")
  for _, page in ipairs(added[3].pages) do T.check(#page > 0, "a GUIDE page") end
  T.eq(Agenda.register({ API = 2, add = a.add }, {}), 0, "another registry's version: nothing")
end

-- ---------------------------------------------------------- the debug tab

local Debug = require("mods.gleaming_records.src.Debug")
do
  local page, lists, numbers = nil, {}, {}
  local api = { addPage = function(p) page = p end, list = function(l) lists[#lists + 1] = l end,
    number = function(n) numbers[#numbers + 1] = n end }
  local counts, paidReset, red = { caught = 3 }, false, false
  Debug.register(api, {
    counters = function() return { { key = "caught", label = "Caught", count = counts.caught, at = 10 } } end,
    setCounter = function(k, n) counts[k] = n end,
    paid = function() return 2 end, all = 25, resetPaid = function() paidReset = true end,
    red = function() return red end, setRed = function(v) red = v end,
    marks = function() return { { label = "Red", done = true }, { label = "Shiny" } } end,
    completion = function() return { rows = { { label = "Badges", have = 1, all = 16 } }, total = 3 } end,
  })
  T.eq(page.id .. " " .. page.title, "gleaming_records Records", "the tab")
  local by = {}
  for _, r in ipairs(page.rows) do by[r.label] = r end
  local ctx = { touch = function() end, say = function() end }
  T.eq(by["Prizes paid"].value(), "2 / 25", "prizes paid of all")
  by["Prizes paid"].action(ctx)
  T.eq(paidReset, true, "A pays the tiers again")
  by["Red beaten"].action(ctx)
  T.eq(red, true, "A flips Red")
  T.eq(by.Marks.value(), "1 / 2", "marks done")
  T.eq(by.Completion.value(), "3%", "the share")
  by.Counters.action(ctx)
  local rows = lists[1].rows()
  T.eq(rows[1].value, "3 / 10", "a counter and its next tier")
  lists[1].onPick(rows[1])
  numbers[1].onSet(9, ctx)
  T.eq(counts.caught, 9, "a counter set")
  T.eq(Debug.counterText(5), "5", "no tier left: the count alone")
end

-- COMPLETION's prize at 8 badges (Gleaming Exp's candies).
do
  local BP = require("mods.gleaming_records.src.BadgePrize")
  local C = require("mods.gleaming_records.src.Completion")
  local save8 = { player = { badges = { ZEPHYR = true, HIVE = true, PLAIN = true, FOG = true, STORM = true,
    MINERAL = true, GLACIER = true }, kantoBadges = { BOULDER = true } } }
  T.eq(C.badges(save8), 8, "8 badges counted across Johto and Kanto")
  T.check(BP.due(false, 8, {}), "due at 8 with Gleaming Exp")
  T.check(not BP.due(false, 7, {}), "not at 7")
  T.check(not BP.due(true, 12, {}), "once a save")
  T.check(not BP.due(false, 16, nil), "not without Gleaming Exp")
  local boxes = BP.boxes(8, 16, { "KRIS received\n3 EXP.CANDY L." })
  T.eq(boxes[1], "COMPLETION!\nBadges: 8/16", "the heading box")
  T.eq(#boxes, 2, "then the candy line")
end

-- Event species counted by another mod (Gleaming Celebi counts Celebi
-- while its event is on).
do
  local EventOnly = require("mods.gleaming_records.src.EventOnly")
  local M = require("mods.gleaming_records.src.Marks")
  local C = require("mods.gleaming_records.src.Completion")
  local data = { pokemon = { PIDGEY = { baseStats = {} }, MEW = { baseStats = {} }, CELEBI = { baseStats = {} } } }
  local sv = { pokedex = { caught = { PIDGEY = true } } }
  local function dex()
    for _, r in ipairs(C.rows(sv, { data = data })) do
      if r.key == "dex" then return r.have .. "/" .. r.all end
    end
  end
  T.eq(dex(), "1/1", "Mew and Celebi left out by default")
  T.eq(EventOnly.count("PIDGEY", true), false, "only an event species can be counted")
  local on = true
  T.eq(EventOnly.count("CELEBI", function() return on end), true, "Celebi counted while the event is on")
  T.eq(dex(), "1/2", "COMPLETION asks for Celebi")
  local have, all = M.dexCount(sv, data)
  T.eq(have .. "/" .. all, "1/2", "the Pokedex mark too")
  T.check(not M.compute(sv, { data = data }).dex, "no Pokedex mark without Celebi")
  sv.pokedex.caught.CELEBI = true
  T.check(M.compute(sv, { data = data }).dex, "the mark with Celebi, Mew still out")
  on = false
  T.eq(dex(), "1/1", "the event off: Celebi left out again")
  EventOnly.counted = {}
end

T.finish("gleaming_records")
