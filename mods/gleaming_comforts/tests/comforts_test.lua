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
local Retry = require("mods.gleaming_comforts.src.Retry")
local GiftsToPc = require("mods.gleaming_comforts.src.GiftsToPc")
local Autosave = require("mods.gleaming_comforts.src.Autosave")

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

-- The OPTIONS group: every row and its default.
-- Each row is looked up by itself, so the other pull requests' rows can come
-- in any order.
do
  local rows = loader.optionSchemas and loader.optionSchemas.gleaming_comforts or {}
  local seen = {}
  for _, row in ipairs(rows) do seen[row.label] = row.default end
  T.eq(seen["REPEL AGAIN"], true, "REPEL AGAIN starts ON")
  T.eq(seen["QUICK HEAL"], false, "QUICK HEAL starts OFF (it skips what the player reads)")
  T.eq(seen["RIDE MUSIC"], true, "RIDE MUSIC starts ON")
  T.eq(seen["AUTOSAVE"], true, "AUTOSAVE starts ON")
  T.eq(seen["LAST ITEM"], true, "LAST ITEM starts ON")
  T.eq(seen["PAGE JUMP"], true, "PAGE JUMP starts ON")
  T.eq(seen["INSTANT TEXT"], false, "INSTANT TEXT starts OFF")
  T.eq(seen["EFFECTIVENESS"], false, "EFFECTIVENESS starts OFF (it tells the player more)")
  T.eq(seen["UNLIMITED TMS"], false, "UNLIMITED TMS starts OFF (it changes what a TM costs)")
  T.eq(seen["STAT TAGS"], true, "STAT TAGS starts ON")
  T.eq(seen["CATCH RATE"], false, "CATCH RATE starts OFF (it tells the player more)")
  T.eq(seen["CAN EVOLVE"], true, "CAN EVOLVE starts ON")
  T.eq(seen["TRADE EVOS"], true, "TRADE EVOS starts ON (as in Gleaming Crystal)")
  T.eq(seen["RELEARN"], true, "RELEARN starts ON (free, as in Gleaming Crystal)")
  T.eq(seen["RUN"], "hold", "RUN starts on HOLD B (B does nothing on Crystal's map)")
  T.eq(seen["FREE HMS"], false, "FREE HMS starts OFF (it changes what the game asks of the party)")
  T.eq(seen["RETRY BOSSES"], false, "RETRY BOSSES starts OFF (it changes what a loss costs)")
  T.eq(seen["GIFTS TO PC"], true, "GIFTS TO PC starts ON")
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

-- -------------------------------------------------------- RETRY BOSSES rules

do
  T.check(Retry.isBoss({ classId = "FALKNER" }), "a Gym Leader is a boss")
  T.check(Retry.isBoss({ classId = "RIVAL2" }) and Retry.isBoss({ class = "RED" }), "the rival and Red too")
  T.check(not Retry.isBoss({ classId = "YOUNGSTER" }), "a Youngster is not")
  T.check(not Retry.isBoss({ classId = "EXECUTIVEM" }), "nor a Rocket Executive")
  local function lost(fields)
    local battle = { outcome = "lose", trainer = { classId = "WHITNEY" } }
    for k, v in pairs(fields or {}) do battle[k] = v end
    return { battle = battle }
  end
  T.check(Retry.eligible(lost(), {}), "a loss to Whitney offers the retry")
  T.check(not Retry.eligible(lost({ outcome = "win" }), {}), "a win does not")
  T.check(not Retry.eligible(lost({ inBattleTowerBattle = true }), {}), "nor the Battle Tower")
  T.check(not Retry.eligible(lost({ linkBattle = true }), {}), "nor a link battle")
  T.check(not Retry.eligible(lost({ wild = true, trainer = false }), {}), "nor a wild battle")
  local state = lost()
  state.contest = true
  T.check(not Retry.eligible(state, {}), "nor the Bug-Catching Contest")
  T.check(Retry.excludedMap("BATTLE_TOWER_1F") and not Retry.excludedMap("VIOLET_GYM"),
    "the Battle Tower keeps no point")
  Retry.reset()
  Retry.state.point, Retry.state.pointMap = "return {}", "VIOLET_GYM"
  T.eq(Retry.pointFor("VIOLET_GYM"), "return {}", "the point on the map of the loss")
  T.eq(Retry.pointFor("ROUTE_32"), nil, "none on another map")
  Retry.step({}, false)
  T.eq(Retry.state.point, nil, "the row off drops the point")
end

-- --------------------------------------------------------- GIFTS TO PC rules

do
  local specials = { [5] = "GiveOddEgg", [6] = "GiveShuckle" }
  local function specialName(id) return specials[id] end
  local function gate(rest)
    local list = { { op = "readvar", var = 1 }, { op = "ifequal", value = 6, script = "x:full" } }
    for _, row in ipairs(rest) do list[#list + 1] = row end
    return list
  end
  T.check(GiftsToPc.isGate(gate({ { op = "writetext" }, { op = "givepoke", trainer = 0 } }), 1, specialName),
    "the party question in front of a givepoke")
  T.check(GiftsToPc.isGate(gate({ { op = "giveegg", args = { 175, 5 } } }), 1, specialName), "and of a giveegg")
  T.check(GiftsToPc.isGate(gate({ { op = "special", id = 5 } }), 1, specialName), "and of the Odd Egg")
  T.check(not GiftsToPc.isGate(gate({ { op = "givepoke", trainer = 1 }, { op = "givepokemail" } }), 1,
    specialName), "not Kenya's (a gift with its OT and a letter)")
  T.check(not GiftsToPc.isGate(gate({ { op = "end" }, { op = "givepoke", trainer = 0 } }), 1, specialName),
    "not a gift after the list ends")
  T.check(not GiftsToPc.isGate(gate({ { op = "special", id = 6 } }), 1, specialName), "not a question with no gift")
  T.check(not GiftsToPc.isGate({ { op = "readvar", var = 1 }, { op = "ifless", value = 6 },
    { op = "givepoke", trainer = 0 } }, 1, specialName), "only `ifequal 6`")

  local Boxes = require("src.core.gen2.Boxes")
  local function mon(species) return { species = species, hp = 1, maxHp = 20, moves = {} } end
  local gsave = { party = {}, currentBox = 2, boxes = {} }
  for k = 1, 6 do gsave.party[k] = mon("RATTATA" .. k) end
  local party = gsave.party
  T.check(GiftsToPc.applies(gsave), "six in the party, room in the box")
  local results, sent = GiftsToPc.withRoom(gsave, {}, function(x)
    T.eq(#gsave.party, 5, "the giver sees a party of five")
    gsave.party[#gsave.party + 1] = mon("EEVEE")
    return x, "two"
  end, "one")
  T.eq(results[1] .. results[2], "onetwo", "the giver's own results come back")
  T.check(gsave.party == party and #party == 6, "the party is the same six")
  T.eq(Boxes.box(gsave, 2)[1].species, "EEVEE", "the gift at the head of the current box")
  T.eq(Boxes.box(gsave, 2)[1].hp, 20, "boxed whole")
  T.eq(#sent, 1, "and named as sent")
  gsave.party = { mon("A") }
  T.check(not GiftsToPc.applies(gsave), "room in the party: nothing to do")
  gsave.party = party
  for k = #Boxes.box(gsave, 2) + 1, Boxes.MONS_PER_BOX do Boxes.box(gsave, 2)[k] = mon("PIDGEY") end
  T.check(not GiftsToPc.applies(gsave), "the current box full: Crystal's refusal")
  T.eq(GiftsToPc.name({ pokemon = { EEVEE = { name = "EEVEE" } } }, { species = "EEVEE" }), "EEVEE",
    "the line names the species")
  T.eq(GiftsToPc.name({}, { species = "EEVEE", nickname = "VEE" }), "VEE", "or the nickname")
end

-- GIFTS TO PC through the engine's World:readVar: the gift script's question.
do
  local gsave = { party = {}, boxes = {} }
  for k = 1, 6 do gsave.party[k] = { species = "RATTATA", hp = 1 } end
  local list = { { op = "readvar", var = 1 }, { op = "ifequal", value = 6 }, { op = "givepoke", trainer = 0 } }
  local w = { game = { save = gsave }, vm = { cmdList = list, cmdIndex = 1 }, scriptVars = {}, constants = {} }
  T.eq(World.readVar(w, 1), 5, "a gift's question: a full party reads five")
  w.vm.cmdList = { { op = "readvar", var = 1 }, { op = "ifequal", value = 6 }, { op = "end" } }
  T.eq(World.readVar(w, 1), 6, "any other question: six")
  w.vm.cmdList = list
  setOption("giftsToPc", false)
  T.eq(World.readVar(w, 1), 6, "GIFTS TO PC off: six")
  setOption("giftsToPc", true)
end

-- ------------------------------------------------------------- AUTOSAVE rules

do
  local slot = { player = { name = "KRIS", id = 1234 }, savedAt = 100, meta = { savedAt = 120 } }
  T.eq(Autosave.savedAt(slot), 120, "the later of savedAt and meta.savedAt")
  local a = { stamp = { time = 130, player = "KRIS", id = 1234 }, save = {} }
  local b = { stamp = { time = 110, player = "KRIS", id = 1234 }, save = {} }
  T.eq(Autosave.newest(a, b), a, "the newer of two")
  T.eq(Autosave.newest(nil, b), b, "one of two")
  T.eq(Autosave.newest(nil, nil), nil, "none")
  T.check(Autosave.offer(a, slot), "newer than the save, same game: offered")
  T.check(not Autosave.offer(b, slot), "older than the save: not offered")
  T.check(not Autosave.offer({ stamp = { time = 130, player = "KRIS", id = 99 }, save = {} }, slot),
    "another game's (another ID): not offered")
  T.check(Autosave.excludedMap("BATTLE_TOWER_BATTLE_ROOM") and Autosave.excludedMap("TRADE_CENTER"),
    "the tower's rooms and the link rooms are left out")
  T.check(not Autosave.excludedMap("BATTLE_TOWER_OUTSIDE") and not Autosave.excludedMap("ROUTE_29"),
    "outside the tower and a route are not")
  local items = { { label = "CONTINUE", value = "continue" }, { label = "NEW GAME", value = "new" } }
  local rows = Autosave.withRow(items)
  T.eq(rows[2].value .. "," .. rows[2].label .. "," .. #items, Autosave.ROW .. ",AUTOSAVE,2",
    "the AUTOSAVE row goes under CONTINUE, in a new list")
end

-- ------------------------------------------------------------- AUTOSAVE in play

-- A storage in memory, addressed by playthrough as the engine's is.
local function memStorage()
  local st = { files = {}, writes = 0 }
  local Ser = require("src.core.SaveSerializer")
  local function path(g, key) return g.save.meta.playthroughId .. "/" .. key end
  function st:write(g, key, value)
    self.files[path(g, key)] = Ser.encode(value)
    self.writes = self.writes + 1
    return true
  end
  function st:read(g, key)
    local raw = self.files[path(g, key)]
    if not raw then return nil, "not_found" end
    return Ser.decode(raw)
  end
  return st
end

do
  local auto = exports.autosave
  local storage = memStorage()
  auto.storage = storage
  auto:reset()
  local overworld = {}
  local world = { map = { id = "ROUTE_29" }, player = {}, settledNow = true }
  function world:acceptsMenuInput() return self.settledNow end
  local live = { version = "crystal", player = { name = "KRIS", id = 1234 }, money = 3000,
    meta = { playthroughId = "pt1", savedAt = 50 }, savedAt = 50 }
  local g = { phase = "play", world = world, save = live, overworld = overworld,
    stack = { top = function() return overworld end } }
  function g:snapshotSave() self.save.position = { map = world.map.id }; return self.save end
  local function frames(n) for _ = 1, n do Runtime.call("core.update", function() end, g, 1 / 60) end end

  loader.events:emit("map.entered", {})
  world.settledNow = false
  frames(5)
  T.eq(storage.writes, 0, "armed by a map change, nothing written while the world is busy")
  world.settledNow = true
  frames(1)
  T.eq(storage.writes, 1, "written on the first settled frame")
  T.eq(auto.last.key, "autosave-a", "into autosave-a")
  frames(5)
  T.eq(storage.writes, 1, "once")

  live.money = 3100
  loader.events:emit("map.entered", {})
  frames(10)
  T.eq(storage.writes, 1, "a map change right after an autosave waits for the gap")
  frames(Autosave.GAP)
  T.eq(storage.writes, 2, "and is written once the gap has passed")
  T.eq(auto.last.key, "autosave-b", "into the other key")

  loader.events:emit("battle.ended", {})
  frames(1)
  T.eq(storage.writes, 2, "a battle's end with nothing changed: not written again")
  live.money = 3500
  loader.events:emit("battle.ended", {})
  frames(1)
  T.eq(storage.writes, 3, "a battle's end does not wait for the gap")
  T.eq(auto.last.key, "autosave-a", "and replaces the older of the two")

  live.money = 3600
  setOption("autosave", false)
  loader.events:emit("battle.ended", {})
  frames(1)
  T.eq(storage.writes, 3, "AUTOSAVE off: nothing written")
  setOption("autosave", true)
  world.map.id = "BATTLE_TOWER_BATTLE_ROOM"
  loader.events:emit("battle.ended", {})
  frames(1)
  T.eq(storage.writes, 3, "in the Battle Tower's room: nothing written")
  world.map.id = "ROUTE_29"

  -- A new session reads which key is older from the storage itself.
  loader.events:emit("save.loaded", {})
  T.eq(auto:nextKey(g), "autosave-b", "after a load, the older key is found in the storage")

  -- The title.
  local Save = require("src.core.gen2.Save")
  local load, migrate, normalize = Save.load, Save.migrate, Save.normalize
  local normal = { version = "crystal", player = { name = "KRIS", id = 1234 }, money = 3000,
    meta = { playthroughId = "pt1", savedAt = 50 }, savedAt = 50 }
  Save.load = function() return normal end
  Save.migrate, Save.normalize = function() end, function() end
  local vanilla = function(_, items) return items end
  local function titleRows()
    local items = { { label = "CONTINUE", value = "continue" }, { label = "NEW GAME", value = "new" },
      { label = "OPTION", value = "option" } }
    local out = Runtime.call("ui.title_menu.items", vanilla, { data = data }, items)
    local labels = {}
    for _, item in ipairs(out) do labels[#labels + 1] = item.label end
    return table.concat(labels, " ")
  end
  T.eq(titleRows(), "CONTINUE AUTOSAVE NEW GAME OPTION", "an autosave newer than the save: the AUTOSAVE row")

  local MainMenu = require("src.ui.gen2.MainMenu")
  local continued
  local menu = setmetatable({ save = normal, phase = "menu",
    onContinue = function(s) continued = s end,
    game = { input = { wasPressed = function(_, b) return b == "a" end } } }, MainMenu)
  menu.list = { update = function() end }
  menu:choose(Autosave.ROW)
  T.eq(menu.phase, "confirm", "the row opens the save panel")
  T.eq(menu.save.money, 3500, "showing the autosave")
  menu.confirmDelay = 0
  menu:update(0)
  T.eq(continued and continued.money, 3500, "A continues from the autosave")

  menu = setmetatable({ save = normal, phase = "menu", onContinue = function() end,
    game = { input = { wasPressed = function(_, b) return b == "b" end } } }, MainMenu)
  menu.list = { update = function() end }
  menu:choose(Autosave.ROW)
  menu.confirmDelay = 0
  menu:update(0)
  T.eq(menu.phase .. "," .. tostring(menu.save.money), "menu,3000", "B backs out to the slot's save")
  menu:choose("continue")
  T.eq(menu.save, normal, "CONTINUE is the slot's save")

  normal.savedAt = os.time() + 60
  T.eq(titleRows(), "CONTINUE NEW GAME OPTION", "the save newer than both autosaves: Crystal's menu")
  normal.savedAt = 50
  setOption("autosave", false)
  T.eq(titleRows(), "CONTINUE NEW GAME OPTION", "AUTOSAVE off: Crystal's menu")
  setOption("autosave", true)
  normal.player.id = 4321
  T.eq(titleRows(), "CONTINUE NEW GAME OPTION", "another game in the slot: Crystal's menu")
  Save.load, Save.migrate, Save.normalize = load, migrate, normalize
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
  T.eq(menu({ battle = false }), "FLASH STATS SWITCH MOVE RELEARN ITEM CANCEL",
    "the menu: FLASH (ZEPHYR), no FLY (no STORM); RELEARN after MOVE")
  T.eq(menu({ battle = true }), "STATS SWITCH MOVE ITEM CANCEL", "nothing added in battle")
  setOption("freeHms", false)
  T.eq(menu({ battle = false }), "STATS SWITCH MOVE RELEARN ITEM CANCEL", "FREE HMS off: no FLASH")
  setOption("relearn", false)
  T.eq(menu({ battle = false }), "STATS SWITCH MOVE ITEM CANCEL", "RELEARN off too: Crystal's menu")
  setOption("relearn", true)
end

-- UNLIMITED TMS, through the engine's own Game2:consumeItem (the PACK calls
-- it after a TM taught its move).
do
  local UnlimitedTms = require("mods.gleaming_comforts.src.UnlimitedTms")
  T.check(UnlimitedTms.isTm("TM_DYNAMICPUNCH") and UnlimitedTms.isTm("TM_DRAGON_DANCE"),
    "a TM: Crystal's TM_*, and a mod's added the same way")
  T.check(not UnlimitedTms.isTm("HM_CUT") and not UnlimitedTms.isTm("POTION") and not UnlimitedTms.isTm(nil),
    "not an HM, an item or nothing")
  local Game2 = require("src.core.Game2")
  local g = { save = { inventory = { TM_DYNAMICPUNCH = 1, POTION = 2 } } }
  Game2.consumeItem(g, "TM_DYNAMICPUNCH")
  T.eq(g.save.inventory.TM_DYNAMICPUNCH, nil, "UNLIMITED TMS off by default: the TM is used up, as in Crystal")
  g.save.inventory.TM_DYNAMICPUNCH = 1
  setOption("unlimitedTms", true)
  Game2.consumeItem(g, "TM_DYNAMICPUNCH")
  T.eq(g.save.inventory.TM_DYNAMICPUNCH, 1, "on: the TM stays in the bag")
  Game2.consumeItem(g, "POTION")
  T.eq(g.save.inventory.POTION, 1, "and any other item is still used up")
  setOption("unlimitedTms", nil)
end

run.release()

-- ------------------------------------------------------------------- LOCKS

do
  local FIX = MOD .. "/tests/fixtures/"
  local locked = T.sdk.loadMods({ MOD, FIX .. "gen2run", FIX .. "surf_without_hm_red", FIX .. "infinite_tms" },
    { data = T.fixtures.fresh(), generation = 2 })
  local l = locked.loader
  T.eq(l.mods.gen2run and l.mods.gen2run.state, "loaded", "a stand-in for gen2run loaded")
  l.modOptions = l.modOptions or {}
  l.modOptions.gleaming_comforts = { run = Run.ALWAYS, freeHms = true, unlimitedTms = true }
  l.events:emit("game.ready", { game = { data = locked.data, save = { inventory = { HM_CUT = 1 }, party = {} } } })
  local ex = l.exports.gleaming_comforts
  T.eq(ex.locked().run, "gen2run", "RUN locked by gen2run")
  T.eq(ex.locked().freeHms, "surf_without_hm_red", "FREE HMS locked by Modern Field Moves")
  T.eq(ex.locked().unlimitedTms, "infinite_tms", "UNLIMITED TMS locked by Infinite TMs")
  local shown = {}
  for _, row in ipairs(l.optionSchemas.gleaming_comforts) do
    if row.key == "run" or row.key == "freeHms" or row.key == "unlimitedTms" then
      shown[#shown + 1] = row.key .. "=" .. row.type .. ":" .. row.choices[1][1] .. "/" .. tostring(row.choices[1][2])
        .. "/" .. #row.choices
    end
  end
  T.eq(table.concat(shown, " "), "run=choice:OFF: OTHER MOD/always/1 freeHms=choice:OFF: OTHER MOD/true/1"
    .. " unlimitedTms=choice:OFF: OTHER MOD/true/1", "the three rows show OFF, one choice, the player's own value kept")
  local ctx = { input = { isDown = function() return false end } }
  T.eq(Runtime.call("movement.speed", function(f) return f end, 16, ctx), 16, "RUN does nothing while locked")
  local lead = { moves = {} }
  T.eq(FieldMoves.partyMoveUser({ lead }, "CUT", { save = { inventory = { HM_CUT = 1 } } }), nil,
    "FREE HMS does nothing while locked")
  -- UNLIMITED TMS's wrap of Game2:consumeItem is the first load's (a wrap is
  -- put on once per process), so its lock is the driver's to check.
  locked.release()
end

T.finish("gleaming_comforts")
