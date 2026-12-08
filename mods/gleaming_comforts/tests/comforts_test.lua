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

-- The OPTIONS group: the rows of pull requests 1 and 6, Crystal's own comforts on.
-- Each row is looked up by itself, so the other pull requests' rows can come
-- in any order.
do
  local rows = loader.optionSchemas and loader.optionSchemas.gleaming_comforts or {}
  local seen = {}
  for _, row in ipairs(rows) do seen[row.label] = row.default end
  T.eq(seen["REPEL AGAIN"], true, "REPEL AGAIN starts ON")
  T.eq(seen["QUICK HEAL"], false, "QUICK HEAL starts OFF (it skips what the player reads)")
  T.eq(seen["RIDE MUSIC"], true, "RIDE MUSIC starts ON")
  T.eq(seen["EFFECTIVENESS"], false, "EFFECTIVENESS starts OFF (it tells the player more)")
  T.eq(seen["STAT TAGS"], true, "STAT TAGS starts ON")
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

T.finish("gleaming_comforts")
