-- Gleaming Comforts ASK NUMBER in the real game: Crystal (or Gold, Silver)
-- from the player's own ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_comforts \
--     tools/driver.sh mods/gleaming_comforts/tests/drivers/ask_number.lua
--
-- Checks, with the buttons, on Route 30:
--   * the after-battle scripts of the map's trainers: only Youngster Joey's
--     asks for a number (holds a checkcellnum);
--   * ON: beat Joey and, with no other press than A through the battle, he
--     asks for the number at once; YES puts him in the phone;
--   * OFF: beat him again (a fresh save state) and the talk ends with the
--     battle, as in Crystal; talking to him again asks.
-- Screenshot in SHOT_DIR (ask-number-1-question.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")
local Phone = require("src.core.gen2.Phone")
local AskNumber = require("mods.gleaming_comforts.src.AskNumber")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[ask_number] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end

  local texts = {}
  local newBox = TextBox.new
  TextBox.new = function(g, text, ...)
    texts[#texts + 1] = tostring(text)
    return newBox(g, text, ...)
  end
  local function finish()
    TextBox.new = newBox
    print("[ask_number] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed"))
      .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function since(n)
    local t = {}
    for i = n + 1, #texts do t[#t + 1] = texts[i]:gsub("\n", " ") end
    return t
  end
  local function has(list, pattern)
    for _, s in ipairs(list) do
      if s:lower():find(pattern, 1, true) then return true end
    end
    return false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  if not ok(game.world and game.world.map and game.data, "the world booted") then return finish() end
  local data, ex = game.data, loader.exports.gleaming_comforts
  ok(ex.askNumberOn(), "ASK NUMBER is ON by default")

  local function setOption(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts.askNumber = value
  end
  local function idle()
    local w = game.world
    return not (w.vm and w.vm:running()) and game.stack:top() == nil and not w:busy()
  end
  local function contacts()
    local n = 0
    for _, id in ipairs(Phone.state(game.save).list) do if id ~= 0 then n = n + 1 end end
    return n
  end

  -- A strong lead, so the battles are won by A alone.
  local lead = Mon.new(data, "TYPHLOSION", 70)
  Mon.stampOT(game.save, lead)
  game.save.party = { lead }
  game.save.player = game.save.player or {}

  -- Route 30 after the Mystery Egg: Joey stands at his place, the
  -- tutorial battle (the other Youngster and the two Pokemon) is gone.
  local function eventIndex(name)
    for i, flag in ipairs(data.gen2Constants and data.gen2Constants.eventFlagOrder or {}) do
      if flag == name then return i - 1 end
    end
  end
  local JOEY_HIDDEN, TUTORIAL = eventIndex("EVENT_ROUTE_30_YOUNGSTER_JOEY"), eventIndex("EVENT_ROUTE_30_BATTLE")
  ok(JOEY_HIDDEN ~= nil and TUTORIAL ~= nil, "Route 30's event flags found")
  if JOEY_HIDDEN then game.world.events:set(JOEY_HIDDEN, false) end
  if TUTORIAL then game.world.events:set(TUTORIAL, true) end

  -- Route 30's trainers: who asks for a number.
  game.world:warpToMapId("ROUTE_30", 10, 10, "down")
  U.wait(200)
  local world = game.world
  local scripts = world.scripts or (world.vm and world.vm.scripts) or {}
  local joey, asking, plain = nil, 0, 0
  for _, npc in ipairs(world.npcs or {}) do
    local t = npc.def and npc.def.trainer
    if t then
      local list = t.scriptKey and scripts[t.scriptKey]
      if AskNumber.asksNumber(list) then
        asking = asking + 1
        joey = npc
      else
        plain = plain + 1
      end
    end
  end
  ok(asking == 1 and plain >= 1, "one trainer on Route 30 asks for a number (%d), the others do not (%d)",
    asking, plain)
  if not ok(joey ~= nil, "Joey stands on Route 30") then return finish() end
  -- Everybody else beaten: nobody else walks up.
  for _, npc in ipairs(world.npcs or {}) do
    local t = npc.def and npc.def.trainer
    if t and npc ~= joey and t.event then world.events:set(t.event, true) end
  end

  local SIDES = { { 0, 1, "up" }, { -1, 0, "right" }, { 1, 0, "left" }, { 0, -1, "down" } }
  local function talk()
    for _, s in ipairs(SIDES) do
      local n = #texts
      game.world:warpToMapId("ROUTE_30", joey.cellX + s[1], joey.cellY + s[2], s[3])
      U.wait(120)
      if not idle() then return n end -- he saw us and walked up
      U.tap(game, "a")
      U.wait(40)
      if #texts > n or not idle() then return n end
    end
    return nil
  end
  -- Through the battle and the lines with A until `stop` shows (true), the
  -- talk ends (false) or the yes/no is up with the text (true).
  local function fight(n, stop)
    local fought = false
    for _ = 1, 600 do
      if game.world.battleActive then fought = true end
      if fought and not game.world.battleActive and has(since(n), stop) then return fought, true end
      if fought and idle() then return fought, false end
      U.tap(game, "a")
      U.wait(15)
    end
    return fought, false
  end

  -- ON.
  local before = contacts()
  local n = talk()
  if not ok(n ~= nil, "the press reaches Joey") then return finish() end
  local fought, asked = fight(n, "number")
  ok(fought, "ON: a battle with Joey")
  ok(asked, "ON: he asks for the number right after the battle (%s)", table.concat(since(n), " | "))
  U.wait(30)
  U.shot(game, out .. "/ask-number-1-question.png")
  for _ = 1, 40 do
    if idle() then break end
    U.tap(game, "a") -- YES, then his lines
    U.wait(15)
  end
  ok(contacts() == before + 1, "YES: Joey is in the phone (%d -> %d)", before, contacts())

  -- OFF: Crystal's rule, on a fresh Joey.
  Phone.state(game.save)
  local state = Phone.state(game.save)
  for slot, id in ipairs(state.list) do
    if id ~= 0 and slot > before then state.list[slot] = 0 end
  end
  game.save.phoneContacts = nil
  world.events:set(joey.def.trainer.event, false)
  setOption(false)
  n = talk()
  if ok(n ~= nil, "OFF: the press reaches Joey") then
    fought, asked = fight(n, "number")
    ok(fought and not asked, "OFF: the talk ends with the battle (%s)", table.concat(since(n), " | "))
    n = talk()
    local again = false
    for _ = 1, 20 do
      if n and has(since(n), "number") then again = true break end
      U.wait(15)
    end
    ok(n ~= nil and again, "OFF: talking again, he asks (Crystal's) (%s)", table.concat(since(n or #texts), " | "))
    for _ = 1, 40 do
      if idle() then break end
      U.tap(game, "b") -- NO, then his lines
      U.wait(15)
    end
  end
  setOption(true)

  return finish()
end
