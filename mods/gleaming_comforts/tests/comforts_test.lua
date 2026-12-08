-- Gleaming Comforts PR 1 (docs/dev/options-plan.md): the OPTIONS group,
-- REPEL AGAIN, QUICK HEAL and RIDE MUSIC.  The rules on their own, then the
-- mod loaded by gen1recomp's own loader (tests/modkit) with its engine
-- patches called as the engine calls them.
--
-- No ROM: the nurse's list below is a made-up list in the shape the cart's
-- script pool has (keys, texts and special numbers are invented).  The real
-- game is the driver's (tests/drivers/comforts.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local World = require("src.world.gen2.World")
local RepelAgain = require("mods.gleaming_comforts.src.RepelAgain")
local QuickHeal = require("mods.gleaming_comforts.src.QuickHeal")
local Run = require("mods.gleaming_comforts.src.Run")
local FreeHms = require("mods.gleaming_comforts.src.FreeHms")
local Runtime = require("src.mods.Runtime")
local FieldMoves = require("src.world.gen2.FieldMoves")

local MOD = "mods/gleaming_comforts"

-- ---------------------------------------------------------- REPEL AGAIN rules

do
  local save = { inventory = { REPEL = 2, SUPER_REPEL = 1, MAX_REPEL = 4 } }
  T.eq(RepelAgain.pick(save, "SUPER_REPEL"), "SUPER_REPEL", "the kind used last while the bag holds one")
  save.inventory.SUPER_REPEL = nil
  T.eq(RepelAgain.pick(save, "SUPER_REPEL"), "REPEL", "none of it left: the weakest the bag holds")
  save.inventory.REPEL = 0
  T.eq(RepelAgain.pick(save, nil), "MAX_REPEL", "a count of 0 is none")
  T.eq(RepelAgain.pick({ inventory = {} }, "REPEL"), nil, "an empty bag: nothing to offer")
  T.eq(RepelAgain.pick({ inventory = { POTION = 3 } }, "POTION"), nil, "only a Repel is offered")
  T.eq(RepelAgain.question({ items = { MAX_REPEL = { name = "MAX REPEL" } } }, "MAX_REPEL"), "Use another\nMAX REPEL?",
    "the question names the kind, as the bag does")
  T.eq(RepelAgain.name({}, "SUPER_REPEL"), "SUPER REPEL", "no item record: the id, readable")
end

-- ---------------------------------------------------------- QUICK HEAL rules

-- Specials by number, as the cart's rows carry them.
local SPECIALS = { [3] = "StubbedHealings", [7] = "HealParty", [8] = "HealMachineAnim", [9] = "RestartMapMusic",
  [11] = "CheckPokerus" }
local function nameOf(id) return SPECIALS[id] end
local function ending(text)
  return { { op = "farwritetext", text = text }, { op = "waitbutton" }, { op = "closetext" }, { op = "end" } }
end
local function nurseScripts()
  return {
    ["n:start"] = {
      { op = "opentext" },
      { op = "farwritetext", text = "t:hello" },
      { op = "promptbutton" },
      { op = "sjump", script = "n:ask" },
    },
    ["n:ask"] = {
      { op = "farwritetext", text = "t:ask" },
      { op = "yesorno" },
      { op = "iffalse", script = "n:bye" },
      { op = "farwritetext", text = "t:take" },
      { op = "pause", frames = 20 },
      { op = "special", id = 3 },
      { op = "turnobject", object = 254, facing = 2 },
      { op = "pause", frames = 10 },
      { op = "special", id = 7 },
      { op = "playmusic", id = 0 },
      { op = "special", id = 8 },
      { op = "pause", frames = 30 },
      { op = "special", id = 9 },
      { op = "turnobject", object = 254, facing = 0 },
      { op = "pause", frames = 10 },
      { op = "checkphonecall" },
      { op = "iftrue", script = "n:back" },
      { op = "checkflag", flag = 13 },
      { op = "iftrue", script = "n:back" },
      { op = "special", id = 11 },
      { op = "iftrue", script = "n:pokerus" },
      { op = "farwritetext", text = "t:back" },
      { op = "pause", frames = 20 },
      { op = "farwritetext", text = "t:bye" },
      { op = "waitbutton" },
      { op = "closetext" },
      { op = "end" },
    },
    ["n:bye"] = ending("t:bye"),
    ["n:back"] = ending("t:back"),
    ["n:pokerus"] = ending("t:rus"),
  }
end
local TEXT = { ["t:back"] = "Thanks for\nthe wait.\012Your team is\nall better.{DONE}" }

do
  local scripts = nurseScripts()
  local quick = QuickHeal.build(scripts, "n:start", nameOf, TEXT)
  T.check(quick ~= nil, "the short list is built from the nurse's list")
  local ops = {}
  for _, row in ipairs(quick or {}) do ops[#ops + 1] = row.op end
  T.eq(table.concat(ops, " "), "opentext turnobject pause special playmusic special pause special turnobject pause "
    .. "checkphonecall iftrue checkflag iftrue special iftrue farwritetext waitbutton closetext end",
    "the turn, the heal, the jingle, the turn back, the Pokerus check, one line")
  T.eq(quick[4].op .. quick[4].id, "special7", "HealParty is the cart's own row")
  T.eq(quick[12].script, QuickHeal.TAIL, "an Elm call already due: the short tail")
  T.eq(quick[14].script, QuickHeal.TAIL, "Pokerus already found: the short tail")
  T.eq(quick[16].script, "n:pokerus", "Pokerus now: the cart's own talk")
  T.eq(quick[17].text, QuickHeal.TEXT, "the line is the mod's text key")
  T.eq(QuickHeal.lastPage(TEXT["t:back"]), "Your team is\nall better.{DONE}",
    "the line: the last page of the cart's text")
  T.eq(QuickHeal.lastPage("One page."), "One page.{DONE}", "a one-page text, closed")

  local text = {}
  T.check(QuickHeal.install(scripts, "n:start", nameOf, text), "installed")
  T.eq(scripts["n:start"][1].op .. " " .. scripts["n:start"][1].verb, "modcommand " .. QuickHeal.VERB,
    "the std key starts with the mod's command")
  T.eq(scripts["n:start"][2].script, QuickHeal.QUICK, "on: the short list")
  T.eq(scripts["n:start"][3].script, QuickHeal.CRYSTAL, "off: the cart's list")
  T.eq(scripts[QuickHeal.CRYSTAL][2].text, "t:hello", "the cart's list moved, untouched")
  T.eq(text[QuickHeal.TEXT], QuickHeal.FALLBACK_LINE, "no cart text: the mod's own line")
  T.check(QuickHeal.install(scripts, "n:start", nameOf, text), "a second install is a no-op")
  T.eq(scripts[QuickHeal.CRYSTAL][2].text, "t:hello", "and does not wrap the dispatcher in itself")

  local odd = { ["x"] = { { op = "opentext" }, { op = "special", id = 7 }, { op = "end" } } }
  T.check(not QuickHeal.install(odd, "x", nameOf, {}), "a list not shaped as the cart's is left alone")
  T.eq(odd.x[2].id, 7, "untouched")
end

-- ------------------------------------------------------------------ RUN rules

do
  local function input(b) return { isDown = function(_, btn) return b and btn == "b" end } end
  T.eq(Run.frames(Run.OFF, 16, { input = input(true) }), 16, "OFF: Crystal's pace, B or not")
  T.eq(Run.frames(Run.HOLD, 16, { input = input(true) }), 8, "HOLD B: B held runs, a step in half the frames")
  T.eq(Run.frames(Run.HOLD, 16, { input = input(false) }), 16, "HOLD B: B up walks")
  T.eq(Run.frames(Run.ALWAYS, 16, { input = input(false) }), 8, "ALWAYS: runs with B up")
  T.eq(Run.frames(Run.ALWAYS, 16, { input = input(true) }), 16, "ALWAYS: B held walks")
  T.eq(Run.frames(Run.HOLD, 8, { input = input(true), onBike = true }), 8, "never on the bike")
  T.eq(Run.frames(Run.ALWAYS, 16, { input = input(false), surfing = true }), 16, "never on the water")
  T.eq(Run.frames(Run.ALWAYS, 4, { input = input(false), downhill = true }), 4, "nor downhill on the Cycling Road")
  T.eq(Run.frames(Run.ALWAYS, 1, {}), 1, "never under one frame")
  T.eq(Run.frames(Run.HOLD, 16, {}), 16, "no input: walks")
end

-- ------------------------------------------------------------- FREE HMS rules

do
  local lead = { species = "SENTRET", moves = { { id = "TACKLE" } } }
  local egg = { species = "TOGEPI", isEgg = true, moves = {} }
  local save = { inventory = { HM_CUT = 1, TM_ROCK_SMASH = 1, HM_FLY = 0 }, party = { egg, lead } }
  T.eq(FreeHms.user(nil, "CUT", save), lead, "the machine in the bag: the first Pokemon that is not an Egg uses it")
  T.eq(FreeHms.user(nil, "ROCK_SMASH", save), lead, "ROCK SMASH with its TM")
  T.eq(FreeHms.user(nil, "MOVE_CUT", save), lead, "a move id with the MOVE_ prefix")
  T.eq(FreeHms.user(nil, "FLY", save), nil, "a count of 0 is no machine")
  T.eq(FreeHms.user(nil, "SURF", save), nil, "no machine, nobody")
  T.eq(FreeHms.user(nil, "HEADBUTT", { inventory = { TM_HEADBUTT = 1 }, party = { lead } }), nil,
    "HEADBUTT still needs a Pokemon that knows it")
  local knower = { species = "FARFETCH_D" }
  T.eq(FreeHms.user(knower, "CUT", save), knower, "a Pokemon that knows it comes first")
  T.eq(FreeHms.user(nil, "CUT", { inventory = { HM_CUT = 1 }, party = { egg } }), nil, "only Eggs: nobody")

  local function rows(list)
    local out = {}
    for _, r in ipairs(list) do out[#out + 1] = r.id end
    return table.concat(out, " ")
  end
  local base = { { id = "STATS" }, { id = "SWITCH" }, { id = "MOVE" }, { id = "ITEM" }, { id = "CANCEL" } }
  local bag = { inventory = { HM_FLY = 1, HM_FLASH = 1 } }
  local all = function() return true end
  T.eq(rows(FreeHms.submenu(base, lead, bag, all)), "FLY FLASH STATS SWITCH MOVE ITEM CANCEL",
    "FLY and FLASH in the menu, before STATS")
  T.eq(rows(base), "STATS SWITCH MOVE ITEM CANCEL", "the engine's list is not changed in place")
  T.eq(rows(FreeHms.submenu(base, lead, bag, function(id) return id == "FLASH" end)),
    "FLASH STATS SWITCH MOVE ITEM CANCEL", "only with the badge")
  T.eq(rows(FreeHms.submenu(base, lead, { inventory = { HM_FLY = 1 } }, all)),
    "FLY STATS SWITCH MOVE ITEM CANCEL", "only with the machine")
  local own = { { id = "CUT", fieldMove = true }, { id = "SURF", fieldMove = true }, { id = "STATS" },
    { id = "SWITCH" }, { id = "MOVE" }, { id = "ITEM" }, { id = "CANCEL" } }
  T.eq(rows(FreeHms.submenu(own, lead, bag, all)), "CUT FLY SURF FLASH STATS SWITCH MOVE ITEM",
    "in Crystal's order among the Pokemon's own; CANCEL gives way at eight rows")
  local flyer = { moves = { { id = "FLY" } } }
  local hasFly = { { id = "FLY", fieldMove = true }, { id = "STATS" }, { id = "SWITCH" }, { id = "MOVE" },
    { id = "ITEM" }, { id = "CANCEL" } }
  T.eq(rows(FreeHms.submenu(hasFly, flyer, bag, all)), "FLY FLASH STATS SWITCH MOVE ITEM CANCEL",
    "a Pokemon that knows FLY keeps its own row, once")
  local full = { { id = "CUT", fieldMove = true }, { id = "SURF", fieldMove = true },
    { id = "STRENGTH", fieldMove = true }, { id = "WHIRLPOOL", fieldMove = true }, { id = "STATS" }, { id = "SWITCH" },
    { id = "MOVE" }, { id = "ITEM" } }
  T.eq(rows(FreeHms.submenu(full, lead, bag, all)), rows(full), "a full menu takes nothing more")
  T.eq(rows(FreeHms.submenu(base, egg, bag, all)), rows(base), "an Egg's menu: nothing")
end

-- ---------------------------------------------------------- the mod, loaded

local data = T.fixtures.fresh()
data.items = data.items or {}
data.items.REPEL = { id = "REPEL", name = "REPEL" }
data.items.SUPER_REPEL = { id = "SUPER_REPEL", name = "SUPER REPEL" }
data.gen2Scripts = nurseScripts()
data.gen2Text = { ["t:back"] = TEXT["t:back"] }
data.gen2StdScripts = { scripts = { PokecenterNurseScript = { id = "PokecenterNurseScript", key = "n:start" } } }
data.gen2Constants = { specialOrder = {} }
for id, name in pairs(SPECIALS) do data.gen2Constants.specialOrder[id + 1] = name end

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_comforts
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local loader = run.loader
local exports = loader.exports.gleaming_comforts

local function setOption(key, value)
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
  loader.modOptions.gleaming_comforts[key] = value
end

-- The OPTIONS group: this pull request's rows, Crystal's own comforts on.
-- Each row is looked up by itself, so the other pull requests' rows can come
-- in any order.
do
  local rows = loader.optionSchemas and loader.optionSchemas.gleaming_comforts or {}
  local seen = {}
  for _, row in ipairs(rows) do seen[row.label] = row.default end
  T.eq(seen["REPEL AGAIN"], true, "REPEL AGAIN starts ON")
  T.eq(seen["QUICK HEAL"], false, "QUICK HEAL starts OFF (it skips what the player reads)")
  T.eq(seen["RIDE MUSIC"], true, "RIDE MUSIC starts ON")
  T.eq(seen["RUN"], "hold", "RUN starts on HOLD B (B does nothing on Crystal's map)")
  T.eq(seen["FREE HMS"], false, "FREE HMS starts OFF (it changes what the game asks of the party)")
end

local save = { inventory = { REPEL = 2, SUPER_REPEL = 1 }, repelSteps = 0 }
local game = { data = data, save = save }
loader.events:emit("game.ready", { game = game })
T.check(exports.quickHealReady(), "the nurse's short list is in place on game.ready")
T.eq(data.gen2Text[QuickHeal.TEXT], "Your team is\nall better.{DONE}", "with the cart's own words")

-- The command the dispatcher asks.
do
  local fn = loader.content.commands:get(QuickHeal.VERB)
  fn = type(fn) == "table" and fn.fn or fn
  T.check(type(fn) == "function", "the dispatcher's command is registered")
  local vm = { scriptVar = 7 }
  fn({ vm = vm })
  T.eq(vm.scriptVar, 0, "QUICK HEAL off: wScriptVar 0 (the cart's nurse)")
  setOption("quickHeal", true)
  fn({ vm = vm })
  T.eq(vm.scriptVar, 1, "on: 1 (the short list)")
end

-- A stand-in for the world, with what World:repelWoreOff and useRepel use:
-- the boxes are recorded and answered at once.
local function fakeWorld(answer)
  local w = { game = game, shown = {}, asked = 0 }
  function w:showText(body, onDone) self.shown[#self.shown + 1] = body; if onDone then onDone() end end
  function w:askYesNo(onChoose) self.asked = self.asked + 1; onChoose(answer) end
  w.romLine = function(_, label, arg) return label .. (arg and (":" .. arg) or "") end
  w.busy = function() return false end
  w.useRepel = World.useRepel
  return w
end

-- useRepel remembers the kind.
do
  local w = fakeWorld(true)
  T.eq(World.useRepel(w, "SUPER_REPEL"), "repel_used", "the engine's own useRepel runs")
  T.eq(save.repelSteps, 200, "with its steps")
  T.eq(save.inventory.SUPER_REPEL, nil, "and takes it from the bag")
end

-- Worn off with REPEL AGAIN on: the bag's REPEL (no SUPER REPEL left), YES.
do
  save.repelSteps = 0
  local w = fakeWorld(true)
  World.repelWoreOff(w)
  T.eq(w.shown[1], "_RepelWoreOffText", "Crystal's line first")
  T.eq(w.shown[2], "Use another\nREPEL?", "then the question, for the weakest left")
  T.eq(w.asked, 1, "with YES/NO")
  T.eq(w.shown[3], "_ItemUsedText:REPEL", "YES: the bag's line")
  T.eq(save.repelSteps .. "," .. tostring(save.inventory.REPEL), "100,1", "a REPEL's steps, one taken")
end

-- NO: nothing used.
do
  save.repelSteps = 0
  local w = fakeWorld(false)
  World.repelWoreOff(w)
  T.eq(w.asked, 1, "asked")
  T.eq(#w.shown, 2, "no line after NO")
  T.eq(save.repelSteps .. "," .. tostring(save.inventory.REPEL), "0,1", "nothing used")
end

-- The kind used last, when the bag holds it.
do
  save.inventory.SUPER_REPEL = 2
  save.repelSteps = 0
  local w = fakeWorld(true)
  World.useRepel(w, "SUPER_REPEL")
  save.repelSteps = 0
  World.repelWoreOff(w)
  T.eq(w.shown[2], "Use another\nSUPER REPEL?", "the kind used last")
  T.eq(save.repelSteps, 200, "and its steps")
end

-- An empty bag, or the option off: Crystal's line alone.
do
  local inv = save.inventory
  save.inventory = {}
  save.repelSteps = 0
  local w = fakeWorld(true)
  World.repelWoreOff(w)
  T.eq(#w.shown .. "," .. w.asked, "1,0", "an empty bag: Crystal's line, no question")
  save.inventory = inv
  setOption("repelAgain", false)
  w = fakeWorld(true)
  World.repelWoreOff(w)
  T.eq(#w.shown .. "," .. w.asked, "1,0", "REPEL AGAIN off: Crystal's line, no question")
  setOption("repelAgain", true)
end

-- RIDE MUSIC: the bike's song is refused with the row off.
do
  local w = { game = { data = { audio = { runtime = true, songs = {} } } } }
  T.eq(World.playBikeMusic(w), false, "on, with no bike song in the data: the engine's own false")
  setOption("rideMusic", false)
  local called = false
  local Bike = require("src.world.gen2.Bike")
  w.game.data.audio.songs[Bike.MUSIC_BICYCLE] = {}
  local Music = require("src.core.Music")
  local stop = Music.stop
  Music.stop = function() called = true end
  T.eq(World.playBikeMusic(w), false, "off: no bike song")
  T.check(not called, "and the map's song is not stopped")
  Music.stop = stop
  setOption("rideMusic", true)
end

-- RUN, through the engine's movement.speed chain.
do
  local held = false
  local ctx = { input = { isDown = function(_, b) return held and b == "b" end } }
  local function step() return Runtime.call("movement.speed", function(f) return f end, 16, ctx) end
  held = true
  T.eq(step(), 8, "RUN on HOLD B by default: B held runs")
  held = false
  T.eq(step(), 16, "B up walks")
  setOption("run", Run.ALWAYS)
  T.eq(step(), 8, "ALWAYS: runs")
  setOption("run", Run.OFF)
  held = true
  T.eq(step(), 16, "OFF: Crystal's pace")
  setOption("run", nil)
end

-- FREE HMS, through the engine's own CheckPartyMove and its OW paths.
do
  local lead = { species = "CHIKORITA", moves = { { id = "TACKLE" } } }
  local hmSave = { inventory = { HM_CUT = 1, HM_FLY = 1, HM_FLASH = 1 }, party = { lead },
    player = { badges = { HIVE = true, ZEPHYR = true } } }
  T.eq(FieldMoves.partyMoveUser(hmSave.party, "CUT", { save = hmSave }), nil, "FREE HMS off by default: nobody")
  setOption("freeHms", true)
  T.eq(FieldMoves.partyMoveUser(hmSave.party, "CUT", { save = hmSave }), lead, "on: the lead uses the machine")
  T.eq(FieldMoves.partyMoveUser(hmSave.party, "SURF", { save = hmSave }), nil, "no HM_SURF in the bag: nobody")
  local cut = FieldMoves.tryCutOW({ party = hmSave.party, save = hmSave })
  T.check(cut.ok ~= false or cut.text ~= FieldMoves.TEXT.CAN_CUT, "a tree: the badge and the machine are enough")
  hmSave.player.badges.HIVE = nil
  cut = FieldMoves.tryCutOW({ party = hmSave.party, save = hmSave })
  T.eq(cut.text, FieldMoves.TEXT.CAN_CUT, "without the badge Crystal still says no")
  local items = { { id = "STATS" }, { id = "SWITCH" }, { id = "MOVE" }, { id = "ITEM" }, { id = "CANCEL" } }
  local g = { save = hmSave, data = data }
  local function menu(ctx)
    local out = {}
    for _, r in ipairs(Runtime.call("ui.party.submenu", function(_, list) return list end, g, items, lead, ctx)) do
      out[#out + 1] = r.id
    end
    return table.concat(out, " ")
  end
  T.eq(menu({ battle = false }), "FLASH STATS SWITCH MOVE ITEM CANCEL", "the menu: FLASH (ZEPHYR), no FLY (no STORM)")
  T.eq(menu({ battle = true }), "STATS SWITCH MOVE ITEM CANCEL", "nothing added in battle")
  setOption("freeHms", false)
  T.eq(menu({ battle = false }), "STATS SWITCH MOVE ITEM CANCEL", "FREE HMS off: Crystal's menu")
end

run.release()

-- ------------------------------------------------------------------- LOCKS

do
  local FIX = MOD .. "/tests/fixtures/"
  local locked = T.sdk.loadMods({ MOD, FIX .. "gen2run", FIX .. "surf_without_hm_red" },
    { data = T.fixtures.fresh(), generation = 2 })
  local l = locked.loader
  T.eq(l.mods.gen2run and l.mods.gen2run.state, "loaded", "a stand-in for gen2run loaded")
  l.modOptions = l.modOptions or {}
  l.modOptions.gleaming_comforts = { run = Run.ALWAYS, freeHms = true }
  l.events:emit("game.ready", { game = { data = locked.data, save = { inventory = { HM_CUT = 1 }, party = {} } } })
  local ex = l.exports.gleaming_comforts
  T.eq(ex.locked().run, "gen2run", "RUN locked by gen2run")
  T.eq(ex.locked().freeHms, "surf_without_hm_red", "FREE HMS locked by Modern Field Moves")
  local shown = {}
  for _, row in ipairs(l.optionSchemas.gleaming_comforts) do
    if row.key == "run" or row.key == "freeHms" then
      shown[#shown + 1] = row.key .. "=" .. row.type .. ":" .. row.choices[1][1] .. "/" .. tostring(row.choices[1][2])
        .. "/" .. #row.choices
    end
  end
  T.eq(table.concat(shown, " "), "run=choice:OFF: OTHER MOD/always/1 freeHms=choice:OFF: OTHER MOD/true/1",
    "both rows show OFF, one choice, the player's own value kept")
  local ctx = { input = { isDown = function() return false end } }
  T.eq(Runtime.call("movement.speed", function(f) return f end, 16, ctx), 16, "RUN does nothing while locked")
  local lead = { moves = {} }
  T.eq(FieldMoves.partyMoveUser({ lead }, "CUT", { save = { inventory = { HM_CUT = 1 } } }), nil,
    "FREE HMS does nothing while locked")
  locked.release()
end

T.finish("gleaming_comforts")
