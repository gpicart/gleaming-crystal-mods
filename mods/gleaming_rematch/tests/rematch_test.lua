-- Gleaming Rematch PR 1 (docs/dev/events-plan.md): REMATCH, the mod loaded
-- by gen1recomp's own loader as if Crystal were running (tests/modkit), and
-- an A press on a trainer through the engine's real World:interact, the
-- `world.talk` hook and the real script VM.
--
-- No ROM: the trainer, its class and its after-battle script are typed below
-- in the shape gen1recomp's import writes them.  The real game is the
-- driver's (tests/drivers/rematch.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
love = love or require("tests.love_stub")
local World = require("src.world.gen2.World")
local NPC = require("src.world.gen2.Npc")
local Vm = require("src.script.gen2.Vm")
local Rematch = require("mods.gleaming_rematch.src.Rematch")

local MOD = "mods/gleaming_rematch"

-- ---------------------------------------------------------- who is covered

T.check(Rematch.covers("YOUNGSTER", "ROUTE_30"), "a Youngster on a route is covered")
T.check(Rematch.covers("GRUNTM", "SLOWPOKE_WELL_B1F"), "a grunt is covered (only the executives are the story's)")
for _, class in ipairs({ "FALKNER", "CLAIR", "BLUE", "WILL", "CHAMPION", "RED", "RIVAL1", "RIVAL2",
    "EXECUTIVEM", "EXECUTIVEF" }) do
  local ok, why = Rematch.covers(class, "ROUTE_30")
  T.check(not ok and why == "story " .. class, class .. " is not covered: " .. tostring(why))
end
do
  local ok, why = Rematch.covers("YOUNGSTER", "TRAINER_HOUSE_B1F")
  T.check(not ok and why == "facility TRAINER_HOUSE_B1F", "nobody in the Trainer House: " .. tostring(why))
  T.check(not Rematch.covers(nil, "ROUTE_30"), "a class the roster does not know is not covered")
end

-- ---------------------------------------------------------- the script

do
  local rows = Rematch.script("AFTER")
  T.eq(rows[1].op, "faceplayer", "the trainer turns first")
  T.eq(rows[2].op .. ":" .. tostring(rows[2].script), "scall:AFTER", "then says their own line, as a call")
  local ops = {}
  for i = 3, #rows do ops[#ops + 1] = rows[i].op .. (rows[i].verb and ("(" .. rows[i].verb .. ")") or "") end
  T.eq(table.concat(ops, " "), "checkjustbattled iftrue opentext writetext yesorno closetext iffalse"
    .. " loadtemptrainer modcommand(gleaming_rematch:begin) startbattle modcommand(gleaming_rematch:done)"
    .. " reloadmapafterbattle end", "the question, then the struct's own battle between the two verbs")
  T.eq(Rematch.script(nil)[2].op, "checkjustbattled", "no after-battle script: straight to the question")
end

-- ---------------------------------------------------------- the real talk

local function fresh()
  local data = T.fixtures.fresh()
  data.trainers = { classes = {
    YOUNGSTER = { index = 3, name = "YOUNGSTER", trainers = { { id = "JOEY1", name = "JOEY", party = {} } } },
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
    id = id or "ROUTE_30", width = MAP_W, height = MAP_H,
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

-- A world with one trainer east of the player.  `opts.beaten` sets its
-- flag; `opts.answer` is the YES/NO; `opts.after` its after-battle script.
local function talkWorld(run, opts)
  local data = run.data
  local game = { data = data, save = { player = { name = "GOLD" }, party = {}, inventory = {} } }
  run.loader.events:emit("game.ready", { game = game })
  local world = World.new(game)
  game.world = world
  world.map = fakeMap(opts.map)
  world.maps = { [world.map.id] = world.map.def }
  world.player = { cellX = 4, cellY = 5, px = 64, py = 80, facing = "right", moving = false, turnArmed = true,
    update = function() return false end, setSprite = function() end }
  world.pollTimeOfDay = function() end
  local log = { text = {}, battles = {}, asked = 0 }
  world.showText = function(_, body, onDone)
    log.text[#log.text + 1] = body
    if onDone then onDone() end
  end
  local scripts = { AFTER = opts.after or {
    { op = "endifjustbattled" }, { op = "opentext" }, { op = "writetext", text = "AFTER_TEXT" },
    { op = "waitbutton" }, { op = "closetext" }, { op = "end" },
  } }
  local texts = data.gen2Text
  texts.AFTER_TEXT = "I lost again."
  world.vm = Vm.new(scripts, texts, world.events, {
    showText = function(body, onDone) world:showText(body, onDone) end,
    facePlayer = function() end, showEmote = function() end, encounterMusic = function() end,
    waitButton = function(done) done() end,
    yesorno = function(done) log.asked = log.asked + 1 done(opts.answer) end,
    lookupTrainer = function(class, member) return { class = class, member = member, party = {} } end,
    startBattle = function(trainer, _, onDone)
      log.battles[#log.battles + 1] = { trainer = trainer,
        active = run.loader.exports.gleaming_rematch.active() }
      onDone("win")
    end,
    reloadMap = function() end,
    commands = function(verb) return run.loader.content.commands:get(verb) end,
  })
  local flag = 1234
  local def = { index = 2, sprite = "SPRITE_YOUNGSTER",
    trainer = { class = opts.class or 3, member = 1, event = flag, scriptKey = "AFTER" } }
  if opts.beaten ~= false then world.events:set(flag, true) end
  local joey = npcAt(def, 5, 5, "left")
  world.npcs = { joey }
  world.entities = { world.player, joey }
  world:interact()
  for _ = 1, 3 do world:step() end
  return log, world
end

do
  local run = load(nil, fresh())
  local entry = run.mods.gleaming_rematch
  T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
  local ex = run.loader.exports.gleaming_rematch
  T.check(ex.on(), "REMATCH is ON by default")
  T.eq(run.data.gen2Text and run.data.gen2Text[Rematch.TEXT_ASK], nil, "no text before the game is ready")

  local log = talkWorld(run, { answer = true })
  T.eq(run.data.gen2Text[Rematch.TEXT_ASK], "Battle again?", "the question is in the text pool")
  T.eq(log.text[1], "I lost again.", "the beaten trainer says their own line first")
  T.eq(log.text[2], "Battle again?", "then asks")
  T.eq(log.asked, 1, "one YES/NO")
  T.eq(#log.battles, 1, "YES: a battle")
  local b = log.battles[1]
  T.eq(b and b.trainer.class .. "/" .. b.trainer.member, "3/1", "with the struct's own class and member")
  T.check(b and b.active, "and the rematch is marked while its team is built (Gleaming Scaling reads it)")
  T.check(not ex.active(), "the mark is gone after the battle")
end

do
  local run = load(nil, fresh())
  local log = talkWorld(run, { answer = false })
  T.eq(log.asked, 1, "NO: asked once")
  T.eq(#log.battles, 0, "NO: no battle")
  T.eq(#log.text, 2, "NO: the line and the question, nothing more")
end

do
  local run = load(nil, fresh())
  local log = talkWorld(run, { beaten = false, answer = true })
  T.eq(log.asked, 0, "a trainer not beaten yet: Crystal's own talk, no question")
  T.eq(#log.battles, 1, "Crystal's first battle")
  T.check(not log.battles[1].active, "not marked as a rematch")
end

do
  local run = load(nil, fresh())
  local log = talkWorld(run, { class = 1, answer = true })
  T.eq(log.asked, 0, "a leader's class: Crystal's own after-battle talk")
  T.eq(#log.battles, 0, "and no battle")
end

do
  local run = load(nil, fresh())
  local log = talkWorld(run, { map = "TRAINER_HOUSE_B1F", answer = true })
  T.eq(log.asked, 0, "on a facility's map: Crystal's own talk")
end

do
  local run = load(nil, fresh())
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_rematch = { rematch = false }
  local log = talkWorld(run, { answer = true })
  T.eq(log.asked, 0, "REMATCH OFF: Crystal's own talk")
  T.eq(log.text[1], "I lost again.", "the line only")
end

do
  -- A phone rematch: the after-battle script fights by itself (JOEY2 off
  -- JOEY1's object), so no question follows it.
  local run = load(nil, fresh())
  local log = talkWorld(run, { answer = true, after = {
    { op = "loadtrainer", class = 3, member = 2 }, { op = "startbattle" }, { op = "reloadmapafterbattle" },
    { op = "end" },
  } })
  T.eq(log.asked, 0, "their own battle: no question after it")
  T.eq(#log.battles, 1, "only their own battle")
  T.eq(log.battles[1].trainer.member, 2, "the phone's team")
  T.check(not log.battles[1].active, "not marked as a rematch")
end

-- ---------------------------------------------------------- the lock

do
  local run = load({ MOD .. "/tests/fixtures/trainer_rematch" }, fresh())
  local l = run.loader
  T.eq(l.mods.trainer_rematch and l.mods.trainer_rematch.state, "loaded", "a stand-in for trainer_rematch loaded")
  local log = talkWorld(run, { answer = true })
  local ex = l.exports.gleaming_rematch
  T.eq(ex.lockedBy(), "trainer_rematch", "REMATCH locked by trainer_rematch")
  T.check(not ex.on(), "and reads OFF")
  local row
  for _, r in ipairs(l.optionSchemas.gleaming_rematch) do if r.key == "rematch" then row = r end end
  T.eq(row and (row.type .. ":" .. row.choices[1][1] .. "/" .. tostring(row.choices[1][2]) .. "/" .. #row.choices),
    "choice:OFF: OTHER MOD/true/1", "the row shows OFF, one choice, the player's own value kept")
  T.eq(log.asked, 0, "the other mod answers the talk, not this one")
end

-- ---------------------------------------------------------- Gleaming Scaling

do
  -- The request this mod hands Gleaming Scaling: "all" only while a
  -- rematch's battle is on.  A stand-in with Scaling's `request` export.
  local data = fresh()
  local run = load({ MOD .. "/tests/fixtures/gleaming_scaling" }, data)
  run.loader.events:emit("game.ready", { game = { data = data, save = {} } })
  local asks = run.loader.exports.gleaming_scaling.asks
  T.eq(#asks, 1, "one request handed to Gleaming Scaling")
  local ask = asks[1] or function() return "missing" end
  local ex = run.loader.exports.gleaming_rematch
  T.eq(ask(), nil, "outside a rematch: nothing asked")
  run.loader.content.commands:get(Rematch.BEGIN)({})
  T.eq(ask(), "all", "during a rematch: ALL")
  T.check(ex.active(), "marked")
  run.loader.events:emit("battle.ended", { result = "lose" })
  T.eq(ask(), nil, "any battle's end clears it (a whiteout never reaches the second row)")
  run.release()
end

T.finish("gleaming_rematch")
