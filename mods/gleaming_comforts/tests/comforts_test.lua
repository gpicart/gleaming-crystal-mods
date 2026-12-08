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
  T.eq(seen["STAT TAGS"], true, "STAT TAGS starts ON")
  T.eq(seen["CATCH RATE"], false, "CATCH RATE starts OFF (it tells the player more)")
  T.eq(seen["CAN EVOLVE"], true, "CAN EVOLVE starts ON")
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
  local Runtime = require("src.mods.Runtime")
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

T.finish("gleaming_comforts")
