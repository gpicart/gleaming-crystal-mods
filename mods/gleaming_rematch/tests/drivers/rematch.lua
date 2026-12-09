-- Gleaming Rematch PR 1 in the real game: REMATCH, Crystal from the
-- player's own ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_rematch \
--     tools/driver.sh mods/gleaming_rematch/tests/drivers/rematch.lua
--
-- Checks, with the buttons, on Route 30 with every trainer there beaten:
--   * ON: a Youngster says his own after-battle line, then "Battle again?";
--     YES fights him (a real trainer battle, won by a strong lead) and pays
--     money; the same trainer can be fought again at once.
--   * NO: the line and the question, no battle.
--   * OFF: the line only, Crystal's own talk.
-- Screenshots in SHOT_DIR (rematch-1-question.png, rematch-2-battle.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[rematch] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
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
    print("[rematch] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function since(n)
    local t = {}
    for i = n + 1, #texts do t[#t + 1] = texts[i]:gsub("\n", " ") end
    return t
  end
  local function has(list, pattern)
    for _, s in ipairs(list) do
      if s:find(pattern, 1, true) then return true end
    end
    return false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_rematch
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  if not ok(game.world and game.world.map and game.data, "the Crystal world booted") then return finish() end
  local data, ex = game.data, loader.exports.gleaming_rematch
  ok(ex.on(), "REMATCH is ON by default")
  ok(data.gen2Text[ex.Rematch.TEXT_ASK] == "Battle again?", "the question is in the text pool")

  local function setOption(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_rematch = { rematch = value }
  end
  local function idle()
    local w = game.world
    return not (w.vm and w.vm:running()) and game.stack:top() == nil and not w:busy()
  end

  -- A strong lead, so the battles are won by A alone.
  local lead = Mon.new(data, "TYPHLOSION", 70)
  Mon.stampOT(game.save, lead)
  game.save.party = { lead }
  game.save.player = game.save.player or {}

  -- Every trainer on Route 30 beaten: nobody walks up on sight.
  local def = data.gen2Maps and data.gen2Maps.ROUTE_30
  local beaten = 0
  for _, obj in ipairs(def and def.objects or {}) do
    if obj.trainer and obj.trainer.event then
      game.world.events:set(obj.trainer.event, true)
      beaten = beaten + 1
    end
  end
  ok(beaten >= 2, "Route 30's trainers beaten (%d)", beaten)

  game.world:warpToMapId("ROUTE_30", 10, 10, "down")
  U.wait(200)
  local world = game.world
  local youngster
  for _, npc in ipairs(world.npcs or {}) do
    local t = npc.def and npc.def.trainer
    if t and ex.Rematch.className(data.trainers, t.class) == "YOUNGSTER" and not youngster then youngster = npc end
  end
  if not ok(youngster ~= nil, "a Youngster stands on Route 30") then return finish() end

  -- Next to him, facing him: the first side the press reaches him from.
  local SIDES = { { 0, 1, "up" }, { -1, 0, "right" }, { 1, 0, "left" }, { 0, -1, "down" } }
  local function talk()
    for _, s in ipairs(SIDES) do
      local n = #texts
      game.world:warpToMapId("ROUTE_30", youngster.cellX + s[1], youngster.cellY + s[2], s[3])
      U.wait(120)
      U.tap(game, "a")
      U.wait(40)
      if #texts > n then return n end
    end
    return nil
  end
  -- A through the lines until `stop` (a pattern) shows or the talk ends.
  local function through(n, stop)
    for _ = 1, 60 do
      if stop and has(since(n), stop) then return true end
      if idle() then return false end
      U.tap(game, "a")
      U.wait(15)
    end
    return false
  end

  -- ON, YES.
  local n = talk()
  if not ok(n ~= nil, "the press reaches the Youngster") then return finish() end
  ok(through(n, "Battle again?"), "ON: \"Battle again?\" after his line")
  ok(#since(n) >= 2 and not since(n)[1]:find("Battle again?", 1, true), "his own line came first (%s)",
    tostring(since(n)[1]))
  U.wait(30)
  U.shot(game, out .. "/rematch-1-question.png")
  local money = game.save.player.money or 0
  local fought, shot = false, false
  U.tap(game, "a") -- YES
  for _ = 1, 400 do
    if game.world.battleActive or (game.stack:top() and tostring(game.stack:top().name or ""):find("Battle")) then
      fought = true
      if not shot then U.wait(90) U.shot(game, out .. "/rematch-2-battle.png") shot = true end
    end
    if fought and idle() then break end
    U.tap(game, "a")
    U.wait(15)
  end
  U.wait(60)
  ok(fought, "YES: a battle")
  ok((game.save.player.money or 0) > money, "the battle paid (%d -> %d)", money, game.save.player.money or 0)
  ok(game.world.map.id == "ROUTE_30", "still on Route 30 (%s)", tostring(game.world.map.id))

  -- ON, NO.
  n = talk()
  ok(n and through(n, "Battle again?"), "asked again at once")
  U.wait(60)
  money = game.save.player.money or 0
  U.tap(game, "b") -- NO
  for _ = 1, 20 do
    if idle() then break end
    U.wait(15)
  end
  U.shot(game, out .. "/rematch-3-after-no.png")
  local top = game.stack:top()
  print(("[rematch] after NO: top %s, vm %s, busy %s, texts %s"):format(
    tostring(top and (top.name or top.__name or "?")), tostring(game.world.vm and game.world.vm:running()),
    tostring(game.world:busy()), table.concat(since(n), " | ")))
  ok(idle() and not game.world.battleActive and (game.save.player.money or 0) == money,
    "NO: no battle, the talk ends (idle %s, money %d -> %d)", tostring(idle()), money, game.save.player.money or 0)

  -- OFF.
  setOption(false)
  n = talk()
  local asked = n and through(n, "Battle again?")
  ok(n ~= nil and not asked, "OFF: his line only (%s)", table.concat(n and since(n) or {}, " | "))
  setOption(true)

  return finish()
end
