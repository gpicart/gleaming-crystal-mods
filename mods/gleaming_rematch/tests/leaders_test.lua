-- Gleaming Rematch PR 2 (docs/dev/events-plan.md, decision 12): the leaders
-- fight again after Red, once a day, with the teams of src/LeaderTeams.lua.
-- The mod loaded by gen1recomp's own loader (tests/modkit) and an A press on
-- a leader through the engine's real World:interact, the `world.talk` hook
-- and the real script VM.  The teams' legality against the player's own
-- Crystal is the driver's (tests/drivers/leaders.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
love = love or require("tests.love_stub")
local World = require("src.world.gen2.World")
local NPC = require("src.world.gen2.Npc")
local Vm = require("src.script.gen2.Vm")
local Leaders = require("mods.gleaming_rematch.src.Leaders")
local Teams = require("mods.gleaming_rematch.src.LeaderTeams")

local MOD = "mods/gleaming_rematch"

-- ---------------------------------------------------------- the teams

do
  local LUCK = { BRIGHTPOWDER = true, QUICK_CLAW = true, KINGS_ROCK = true, SCOPE_LENS = true }
  local count = 0
  for _, row in ipairs(Leaders.LIST) do
    local class = row[1]
    local team = Teams[class]
    count = count + 1
    T.eq(team and #team, 6, class .. ": six Pokemon")
    local lines = Leaders.LINES[class]
    T.check(lines and lines[1] and lines[2], class .. ": a hello and a win line")
    for _, line in ipairs(lines or {}) do
      for part in (line .. "\n"):gmatch("([^\n\v]*)[\n\v]") do
        T.check(#part:gsub("[\128-\191]", "") <= 18, class .. ": a line fits 18 glyphs: " .. part)
      end
    end
    local seen, top = {}, 0
    for _, m in ipairs(team or {}) do
      T.check(not seen[m.species], class .. ": " .. m.species .. " once")
      seen[m.species] = true
      T.check(m.level >= 72 and m.level <= 80, class .. ": " .. m.species .. " Lv " .. m.level .. " in 72-80")
      T.check(#m.moves >= 1 and #m.moves <= 4, class .. ": " .. m.species .. " 1-4 moves")
      T.check(m.item and not LUCK[m.item], class .. ": " .. m.species .. " holds an item, not a luck one")
      if m.level > top then top = m.level end
    end
    T.eq(team and team[6].level, top, class .. ": the ace last, the highest")
  end
  T.eq(count, 16, "sixteen leaders")
  T.eq(Leaders.at("VIOLET_GYM", "SPRITE_FALKNER"), "FALKNER", "Falkner is found by gym and sprite")
  T.eq(Leaders.at("VIOLET_GYM", "SPRITE_YOUNGSTER"), nil, "not his trainers")
  T.eq(Leaders.at("AZALEA_GYM", "SPRITE_FALKNER"), nil, "nor in another gym")
end

-- ---------------------------------------------------------- HARD's teams

do
  local Hard = require("mods.gleaming_rematch.src.LeaderTeamsHard")
  local LUCK = { BRIGHTPOWDER = true, QUICK_CLAW = true, KINGS_ROCK = true, SCOPE_LENS = true }
  for _, row in ipairs(Leaders.LIST) do
    local class = row[1]
    local team, normal = Hard[class], Teams[class]
    T.eq(team and #team, 6, class .. " HARD: six Pokemon")
    local differs = false
    for i, m in ipairs(team or {}) do
      local n = normal[i]
      T.eq(m.species .. " " .. m.level, n.species .. " " .. n.level, class .. " HARD: slot " .. i .. " as NORMAL's")
      T.check(m.item and not LUCK[m.item], class .. " HARD: " .. m.species .. " holds an item, not a luck one")
      T.check(#m.moves == 4, class .. " HARD: " .. m.species .. " four moves")
      if table.concat(m.moves, ",") ~= table.concat(n.moves, ",") or m.item ~= n.item then differs = true end
    end
    T.check(differs, class .. " HARD: a different team from NORMAL's")
  end
end

-- ---------------------------------------------------------- abilities

do
  local Abilities = require("mods.gleaming_rematch.src.LeaderAbilities")
  for class, team in pairs(Teams) do
    for _, m in ipairs(team) do
      T.check(type(Abilities[m.species]) == "string", class .. ": " .. m.species .. " has an ability")
    end
  end
  local set = {}
  local ab = {
    list = function(species)
      if species == "SKARMORY" then return { "KEEN_EYE", "STURDY", "WEAK_ARMOR" } end
      if species == "PIDGEOT" then return { "KEEN_EYE", "TANGLED_FEET", "BIG_PECKS" } end
    end,
    setSlot = function(mon, slot) set[mon.species] = slot return true end,
  }
  local party = { { species = "SKARMORY" }, { species = "PIDGEOT" }, { species = "MEW" } }
  T.eq(Leaders.giveAbilities(party, ab, Abilities), 2, "two abilities set")
  T.eq(set.SKARMORY, 2, "Skarmory: Sturdy, slot 2")
  T.eq(set.PIDGEOT, 1, "Pidgeot: Keen Eye, slot 1")
  T.eq(Leaders.giveAbilities(party, nil, Abilities), 0, "without Gleaming Abilities: nothing")
  T.check(Leaders.isRematch("FALKNER_REMATCH") and not Leaders.isRematch("FALKNER1"), "a second team's id")
end

-- ---------------------------------------------------------- the day

do
  T.eq(Leaders.today(7), 7, "Gleaming Clock's day counts first")
  local t = os.time({ year = 2026, month = 12, day = 9, hour = 1 })
  local u = os.time({ year = 2026, month = 12, day = 9, hour = 23 })
  local v = os.time({ year = 2026, month = 12, day = 10, hour = 0, min = 5 })
  T.eq(Leaders.pcDay(t), Leaders.pcDay(u), "the same date is the same day")
  T.eq(Leaders.pcDay(v), Leaders.pcDay(u) + 1, "midnight starts the next")
  T.check(Leaders.foughtToday({ BROCK = 5 }, "BROCK", 5), "fought today")
  T.check(not Leaders.foughtToday({ BROCK = 4 }, "BROCK", 5), "fought yesterday: not today")
  T.check(not Leaders.foughtToday(nil, "BROCK", 5), "never fought")
end

-- ---------------------------------------------------------- the roster

do
  local trainers = { classes = {
    FALKNER = { index = 1, trainers = { { id = "FALKNER1", name = "FALKNER", party = {} } } },
  } }
  local members = Leaders.install(trainers, Teams)
  T.eq(members.FALKNER, 2, "Falkner's second team is member 2")
  T.eq(members.BUGSY, nil, "a class the roster lacks is skipped")
  local row = trainers.classes.FALKNER.trainers[2]
  T.eq(row.id .. "/" .. row.name .. "/" .. row.trainerType, "FALKNER_REMATCH/FALKNER/TRAINERTYPE_ITEM_MOVES",
    "the row's id, name and type")
  T.eq(#row.party, 6, "six Pokemon")
  T.eq(row.party[6].species .. "/" .. row.party[6].item, "PIDGEOT/SHARP_BEAK", "his ace")
  row.party[1].moves[1] = "SPLASH"
  T.check(Teams.FALKNER[1].moves[1] ~= "SPLASH", "the roster holds a copy")
  Leaders.install(trainers, Teams)
  T.eq(#trainers.classes.FALKNER.trainers, 2, "installing again adds nothing")
end

-- ---------------------------------------------------------- the real talk

local function fresh()
  local data = T.fixtures.fresh()
  data.trainers = { classes = {
    FALKNER = { index = 1, name = "FALKNER", trainers = { { id = "FALKNER1", name = "FALKNER", party = {} } } },
  } }
  return data
end

local function load(extra, data)
  local paths = { MOD }
  for _, p in ipairs(extra or {}) do paths[#paths + 1] = p end
  return T.sdk.loadMods(paths, { data = data, generation = 2 })
end

local MAP_W, MAP_H = 10, 10
local function fakeMap(id)
  return {
    id = id, width = MAP_W, height = MAP_H,
    def = { bgEvents = {}, objects = {}, width = MAP_W, height = MAP_H },
    cellCollision = function() return 0 end,
    inBounds = function(_, x, y) return x >= 0 and y >= 0 and x < MAP_W * 2 and y < MAP_H * 2 end,
    isWalkable = function() return true end,
    warpAt = function() return nil end,
  }
end

local function npcAt(def, x, y, facing)
  return setmetatable({
    def = def, id = "npc_" .. tostring(def.index), cellX = x, cellY = y, homeX = x, homeY = y,
    px = x * 16, py = y * 16, facing = facing, moving = false, progress = 0, stepFlip = false,
    frozen = false, kind = "stand", roamDirs = { "up", "down", "left", "right" },
    radiusX = 0, radiusY = 0, spinLo = 1, spinHi = 1, timer = 1,
  }, NPC)
end

-- The game, ready once per run.
local function ready(run)
  local game = { data = run.data, save = { player = { name = "GOLD" }, party = {}, inventory = {} } }
  run.loader.events:emit("game.ready", { game = game })
  return game
end

-- A press on Falkner (or `opts.sprite`) east of the player in `opts.map`.
-- `opts.result` is the battle's.
local function talk(run, game, opts)
  opts = opts or {}
  local data = run.data
  local world = World.new(game)
  game.world = world
  world.map = fakeMap(opts.map or "VIOLET_GYM")
  world.maps = { [world.map.id] = world.map.def }
  world.player = { cellX = 4, cellY = 5, px = 64, py = 80, facing = "right", moving = false, turnArmed = true,
    update = function() return false end, setSprite = function() end }
  world.pollTimeOfDay = function() end
  local log = { text = {}, battles = {}, crystal = 0 }
  world.showText = function(_, body, onDone)
    log.text[#log.text + 1] = body
    if onDone then onDone() end
  end
  local scripts = { CRYSTAL_FALKNER = { { op = "opentext" }, { op = "writetext", text = "FALKNER_TEXT" },
    { op = "waitbutton" }, { op = "closetext" }, { op = "end" } } }
  data.gen2Text.FALKNER_TEXT = "Crystal's Falkner."
  world.vm = Vm.new(scripts, data.gen2Text, world.events, {
    showText = function(body, onDone) world:showText(body, onDone) end,
    facePlayer = function() end, showEmote = function() end, encounterMusic = function() end,
    waitButton = function(done) done() end,
    lookupTrainer = function(class, member)
      local c = data.trainers.classes.FALKNER
      return class == c.index and c.trainers[member] or nil
    end,
    startBattle = function(trainer, _, onDone)
      log.battles[#log.battles + 1] = { trainer = trainer, win = world.vm.winTextOverride }
      local result = opts.result or "win"
      run.loader.events:emit("battle.ended", { result = result, battle = { trainer = { classId = "FALKNER" } } })
      onDone(result)
    end,
    reloadMap = function() end,
    commands = function(verb) return run.loader.content.commands:get(verb) end,
  })
  local def = { index = 1, sprite = opts.sprite or "SPRITE_FALKNER", scriptKey = "CRYSTAL_FALKNER" }
  local falkner = npcAt(def, 5, 5, "left")
  world.npcs = { falkner }
  world.entities = { world.player, falkner }
  world:interact()
  for _ = 1, 3 do world:step() end
  return log
end

local function beatRed(run)
  run.loader.events:emit("battle.ended", { result = "win", battle = { trainer = { classId = "RED" } } })
end

do
  local run = load(nil, fresh())
  local ex = run.loader.exports.gleaming_rematch
  local game = ready(run)
  T.check(not ex.leadersOpen(), "before Red: closed")
  local log = talk(run, game)
  T.eq(log.text[1], "Crystal's Falkner.", "before Red: Crystal's Falkner")
  T.eq(#log.battles, 0, "and no battle")

  run.loader.events:emit("battle.ended", { result = "lose", battle = { trainer = { classId = "RED" } } })
  T.check(not ex.redBeaten(), "losing to Red opens nothing")
  beatRed(run)
  T.check(ex.redBeaten() and ex.leadersOpen(), "Red beaten: open")

  log = talk(run, game)
  T.eq(log.text[1], Leaders.LINES.FALKNER[1], "his hello")
  T.eq(#log.battles, 1, "a battle")
  local b = log.battles[1]
  local t = b and b.trainer or {}
  T.eq(t.id, "FALKNER_REMATCH", "with the second team")
  T.eq(b and b.win, Leaders.textKey("FALKNER", "win"), "his own win line")
  T.eq(log.text[#log.text], Leaders.TOMORROW, "then: tomorrow")
  T.check(ex.leadersBeaten().FALKNER, "kept among the leaders beaten")
  T.eq(ex.leaderDays().FALKNER, ex.today(), "and the day")

  log = talk(run, game)
  T.eq(#log.battles, 0, "the same day: no battle")
  T.eq(table.concat(log.text, "|"), Leaders.TOMORROW, "only the tomorrow line")
end

do
  -- A loss: the day is not marked (the whiteout unwinds the list).
  local run = load(nil, fresh())
  local ex = run.loader.exports.gleaming_rematch
  local game = ready(run)
  beatRed(run)
  local log = talk(run, game, { result = "lose" })
  T.eq(#log.battles, 1, "a battle")
  T.eq(ex.leaderDays().FALKNER, nil, "lost: the day is not marked")
  T.check(not ex.leadersBeaten().FALKNER, "nor the leader")
end

do
  local run = load(nil, fresh())
  local game = ready(run)
  beatRed(run)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_rematch = { leaders = false }
  local log = talk(run, game)
  T.eq(log.text[1], "Crystal's Falkner.", "GYM REMATCHES OFF: Crystal's Falkner")
  T.eq(#log.battles, 0, "no battle")
end

do
  local run = load(nil, fresh())
  local game = ready(run)
  beatRed(run)
  local log = talk(run, game, { sprite = "SPRITE_YOUNGSTER" })
  T.eq(log.text[1], "Crystal's Falkner.", "another object in the gym: Crystal's")
  log = talk(run, game, { map = "AZALEA_GYM" })
  T.eq(#log.battles, 0, "a leader's sprite elsewhere: Crystal's")
end

do
  -- With Gleaming Clock: its day, not the computer's.
  local run = load({ MOD .. "/tests/fixtures/gleaming_clock" }, fresh())
  local ex = run.loader.exports.gleaming_rematch
  local clock = run.loader.exports.gleaming_clock
  local game = ready(run)
  beatRed(run)
  T.eq(ex.today(), 100, "today is the clock's day")
  talk(run, game)
  T.eq(ex.leaderDays().FALKNER, 100, "marked on the clock's day")
  T.eq(#talk(run, game).battles, 0, "the same clock day: no battle")
  clock.setDay(101)
  T.eq(#talk(run, game).battles, 1, "the clock's next day: again")
end

do
  -- With Gleaming Difficulty on HARD or ULTRA: the HARD team.
  local data = fresh()
  local run = load({ MOD .. "/tests/fixtures/gleaming_difficulty" }, data)
  local ex = run.loader.exports.gleaming_rematch
  local diff = run.loader.exports.gleaming_difficulty
  local game = ready(run)
  beatRed(run)
  T.eq(data.trainers.classes.FALKNER.trainers[3].id, "FALKNER_REMATCH_HARD", "the HARD team is member 3")
  T.check(ex.hard(), "HARD: the HARD teams")
  local log = talk(run, game)
  T.eq(log.battles[1] and log.battles[1].trainer.id, "FALKNER_REMATCH_HARD", "HARD: his HARD team")
  diff.set("normal")
  T.check(not ex.hard(), "NORMAL: the NORMAL teams")
  diff.set("ultra")
  T.check(ex.hard(), "ULTRA: the HARD teams")
  T.check(Leaders.isRematch("FALKNER_REMATCH_HARD"), "the HARD team's id is a second team's")
  run.release()
end

T.finish("gleaming_rematch_leaders")
