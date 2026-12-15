-- Gleaming Comforts: ASK NUMBER.  The rule on its own, then the mod loaded
-- by gen1recomp's loader with the engine's own script.command hook.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local AskNumber = require("mods.gleaming_comforts.src.AskNumber")

local MOD = "mods/gleaming_comforts"

-- Youngster Joey's after-battle script (maps/Route30.asm), as the VM reads it.
local JOEY = {
  { op = "loadvar", args = { 0x17, 3 } }, { op = "endifjustbattled" }, { op = "opentext" },
  { op = "checkflag" }, { op = "iftrue" }, { op = "checkcellnum", args = { 3 } }, { op = "iftrue" },
}
-- Any other trainer's: Crystal's generic after-battle talk.
local GENERIC = { { op = "endifjustbattled" }, { op = "jumptext" } }

-- ---------------------------------------------------------------- the rule

do
  T.eq(AskNumber.asksNumber(JOEY), true, "Joey's script asks for a number")
  T.eq(AskNumber.asksNumber(GENERIC), false, "a plain trainer's does not")
  T.eq(AskNumber.asksNumber(nil), false, "no list: no")
  T.eq(AskNumber.skips(true, "endifjustbattled", JOEY), true, "ON: Joey's endifjustbattled is skipped")
  T.eq(AskNumber.skips(false, "endifjustbattled", JOEY), false, "OFF: Crystal's")
  T.eq(AskNumber.skips(true, "endifjustbattled", GENERIC), false, "a plain trainer still ends after the battle")
  T.eq(AskNumber.skips(true, "opentext", JOEY), false, "only endifjustbattled")
end

-- ---------------------------------------------------- the mod in the engine

local data = T.fixtures.fresh()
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

do
  local rows = loader.optionSchemas and loader.optionSchemas.gleaming_comforts or {}
  local row
  for _, r in ipairs(rows) do if r.key == "askNumber" then row = r end end
  T.check(row ~= nil, "an ASK NUMBER row")
  T.eq(row and row.label, "ASK NUMBER", "its label")
  T.eq(row and row.default, true, "ON by default")
  T.eq(exports.askNumberOn(), true, "the export answers ON")
end

-- The VM's own site: the vanilla runs the command and answers "end" for an
-- endifjustbattled after a battle.
local Runtime = require("src.mods.Runtime")
local function command(list, index, justBattled)
  local vm = { justBattled = justBattled, cmdList = list, cmdIndex = index }
  local ran = false
  local jump = Runtime.call("script.command", function(_, op)
    ran = true
    if op == "endifjustbattled" and vm.justBattled then return "end" end
    return nil
  end, { vm = vm }, list[index].op, list[index].args or {}, list[index])
  return jump, ran
end

do
  T.check(Runtime.wantsHook("script.command"), "the mod answers script.command")
  local jump, ran = command(JOEY, 2, true)
  T.eq(jump, nil, "ON: Joey's talk goes on after the battle")
  T.eq(ran, false, "and Crystal's command did not run")
  jump = command(GENERIC, 1, true)
  T.eq(jump, "end", "a plain trainer's talk still ends after the battle")
  jump, ran = command(JOEY, 2, false)
  T.eq(jump, nil, "a later talk: Crystal's command, which goes on")
  T.eq(ran, true, "and it ran")
  local _, other = command(JOEY, 3, true)
  T.eq(other, true, "other commands run as they are")
  setOption("askNumber", false)
  T.eq(exports.askNumberOn(), false, "OFF")
  jump = command(JOEY, 2, true)
  T.eq(jump, "end", "OFF: Joey's talk ends after the battle, as in Crystal")
  setOption("askNumber", true)
end

T.finish("gleaming_comforts ask number")
