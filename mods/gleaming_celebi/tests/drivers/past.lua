-- Gleaming Celebi, PR 3: Route 22, three years ago, in the real game from
-- the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_celebi/tests/drivers/past.lua
--
-- With Gleaming Rivals installed too (DRIVER_MODS="gleaming_celebi
-- gleaming_rivals"), Kris comes along and has a word; without it, the
-- player goes alone.  At the Ilex Forest shrine (its own event done):
--   * the GS Ball's placing is heard by the mod (a row after Crystal's
--     `takeitem GS_BALL`);
--   * without a Celebi leading the party, or with CELEBI EVENT off: Crystal's
--     own shrine text, no trip;
--   * with Celebi first: "CELEBI is glowing", NO keeps the player there;
--   * YES: the past's Route 22, Giovanni and Silver by the gate
--     (past-1-arrival.png); Giovanni stops by the player (past-2-giovanni.png)
--     and leaves; Silver runs into the player (past-3-silver.png) and leaves;
--     Kris speaks (past-4-kris.png); both are gone (past-5-gone.png); then
--     Celebi takes the player on to the cave, where Giovanni's battle is
--     won at once (tests/drivers/cave.lua plays it), and back to the shrine
--     (past-6-back.png);
--   * the gate's door is walled up and the map has no way out by foot;
--   * a second trip (the outcome cleared) shows Giovanni and Silver again.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[past] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[past] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local texts = {}
  local newBox = TextBox.new
  TextBox.new = function(g, text, ...)
    texts[#texts + 1] = tostring(text)
    return newBox(g, text, ...)
  end
  local function since(n)
    local t = {}
    for i = n + 1, #texts do t[#t + 1] = (texts[i]:gsub("[\n\v\f]", " ")) end
    return t
  end
  local function has(list, pattern)
    for _, s in ipairs(list) do
      if s:lower():find(pattern:lower(), 1, true) then return true end
    end
    return false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_celebi
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_celebi
  local PastRoute = exports.PastRoute
  local withRivals = loader.mods.gleaming_rivals ~= nil and loader.mods.gleaming_rivals.state == "loaded"
  print("[past] Gleaming Rivals: " .. (withRivals and "installed" or "not installed"))
  local function setOption(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_celebi = loader.modOptions.gleaming_celebi or {}
    loader.modOptions.gleaming_celebi.celebi = value
  end

  ok(exports.past ~= nil and data.gen2Maps[PastRoute.ID] ~= nil, "the past's Route 22 is registered (%s)",
    tostring(exports.past and exports.past.id))

  -- ------------------------------------------------------------ the map
  local past, r22 = data.gen2Maps[PastRoute.ID], data.gen2Maps.ROUTE_22
  ok(past.width == r22.width and past.height == r22.height and past.tileset == r22.tileset,
    "Route 22's size and tiles (%dx%d %s)", past.width, past.height, tostring(past.tileset))
  ok(#(past.warps or {}) == 0 and next(past.connections or {}) == nil, "no warp and no connection: no way out by foot")
  local differ = 0
  for i = 1, #r22.blocks do if past.blocks[i] ~= r22.blocks[i] then differ = differ + 1 end end
  ok(differ == 1, "one block differs from Route 22, the gate's door (%d)", differ)

  -- ------------------------------------------------------------ the shrine
  local shrine
  for _, b in ipairs(data.gen2Maps.ILEX_FOREST.bgEvents or {}) do
    if b.kind == 1 then shrine = b end
  end
  if not ok(shrine ~= nil and shrine.scriptKey == PastRoute.key("shrine"), "the shrine asks the mod first (%s)",
    tostring(shrine and shrine.scriptKey)) then return finish() end
  local placedRow = false
  for k, rows in pairs(data.gen2Scripts) do
    if type(rows) == "table" and k ~= "movements" then
      for i, row in ipairs(rows) do
        if type(row) == "table" and row.op == "takeitem" and row.args and row.args[1] == 115 then
          local nxt = rows[i + 1]
          placedRow = placedRow or (nxt and nxt.op == "modcommand" and nxt.verb == PastRoute.PLACED)
        end
      end
    end
  end
  ok(placedRow, "the mod hears the GS Ball placed (a row after `takeitem GS_BALL`)")

  local p = world.player
  local function idle()
    return not (world.vm and world.vm:running()) and game.stack:top() == game.overworld and not world:busy()
  end
  local function atShrine()
    world:warpToMapId("ILEX_FOREST", shrine.x, shrine.y + 1, "up")
    U.wait(200)
    if p.facing ~= "up" then U.tap(game, "up") U.wait(20) end
  end
  -- Reads the shrine with A, and presses `answer` at the yes/no (A for
  -- yes, B for no); `onText(lines)` sees each new box.
  local function readShrine(answer, onText, limit)
    atShrine()
    local n = #texts
    U.tap(game, "a")
    U.wait(30)
    local asked = false
    for _ = 1, limit or 400 do
      if idle() then break end
      local lines = since(n)
      if onText then onText(lines) end
      -- B moves the text on too, and is NO at the yes/no.
      if not asked and has(lines, "Go with it?") then asked = true end
      -- The cave's battle (pull request 4) is won at once: tests/drivers/cave.lua
      -- plays it.
      local top = game.stack:top()
      local b = top and (top.battle or top.core)
      if type(b) == "table" and b.enemyParty then
        for _, m in ipairs(b.enemyParty) do m.hp = 0 end
        if b.enemy then b.enemy.hp = 0 end
      end
      U.tap(game, asked and (answer or "a") or "a")
      U.wait(14)
    end
    U.wait(30)
    return since(n)
  end

  local celebi = Mon.new(data, "CELEBI", 30)
  Mon.stampOT(save, celebi)
  local typhlosion = Mon.new(data, "TYPHLOSION", 60)
  Mon.stampOT(save, typhlosion)

  -- Not yet: the shrine's own event not done.
  save.party = { celebi, typhlosion }
  ok(exports.tripOpen() == false, "before the ball is placed, no trip")
  -- The ball placed (what the row after `takeitem` writes).
  local modSave = exports.store and exports.store()
  local function setPlaced()
    local okS = pcall(function() modSave:set("placed", true) end)
    return okS
  end
  if not ok(modSave ~= nil and setPlaced(), "the mod's save takes the placing") then return finish() end

  -- Celebi not leading.
  save.party = { typhlosion, celebi }
  local lines = readShrine()
  ok(not has(lines, "glowing") and world.map.id == "ILEX_FOREST",
    "Celebi not first: Crystal's own shrine (%s)", table.concat(lines, " | "))

  -- The option off.
  save.party = { celebi }
  setOption(false)
  lines = readShrine()
  ok(not has(lines, "glowing"), "CELEBI EVENT off: Crystal's own shrine (%s)", table.concat(lines, " | "))
  setOption(true)

  -- NO.
  ok(exports.tripOpen() == true, "tripOpen() with Celebi first and the ball placed")
  local wentAway = false
  lines = readShrine("b", function() wentAway = wentAway or world.map.id ~= "ILEX_FOREST" end)
  ok(has(lines, "glowing") and not wentAway and not has(lines, "TEAM ROCKET"), "NO: still in the forest (%s)",
    table.concat(lines, " | "))

  -- ------------------------------------------------------------ the trip
  local shots = {}
  local seenMap, seenObjects = nil, {}
  local function shotOnce(name)
    if shots[name] then return end
    shots[name] = true
    U.wait(45)
    U.shot(game, out .. "/" .. name)
  end
  local function visibleSprites()
    local list = {}
    for _, npc in ipairs(world.npcs or {}) do
      if npc.visible ~= false and not npc.hidden and npc.def then list[#list + 1] = npc.def.sprite end
    end
    return list
  end
  local spritesAtArrival
  local function onText(l)
    if world.map.id == PastRoute.ID then
      seenMap = PastRoute.ID
      if has(l, "TEAM ROCKET is") and not spritesAtArrival then
        spritesAtArrival = visibleSprites()
        shotOnce("past-1-arrival.png")
      end
      if has(l, "That look") then shotOnce("past-2-giovanni.png") end
      if has(l, "Out of my way") then shotOnce("past-3-silver.png") end
      if has(l, "Wasn't that") then shotOnce("past-4-kris.png") end
      if has(l, "glowing again") then
        seenObjects = visibleSprites()
        shotOnce("past-5-gone.png")
      end
    end
  end
  lines = readShrine("a", onText, 2000)
  print("[past] lines: " .. table.concat(lines, " | "))
  ok(seenMap == PastRoute.ID, "YES: the player was on the past's Route 22")
  local function count(list, sprite)
    local n = 0
    for _, s in ipairs(list or {}) do if s == sprite then n = n + 1 end end
    return n
  end
  ok(count(spritesAtArrival, PastRoute.LOOK.giovanni.sprite) == 1 and count(spritesAtArrival, "SPRITE_RIVAL") == 1,
    "Giovanni and Silver by the gate (%s)", table.concat(spritesAtArrival or {}, ","))
  ok(has(lines, "TEAM ROCKET is") and has(lines, "You're quitting?") and has(lines, "That look")
    and has(lines, "Out of my way"), "the scene's lines, in order")
  if withRivals then
    ok(has(lines, "Wasn't that"), "Kris came along and speaks")
  else
    ok(not has(lines, "Wasn't that"), "without Gleaming Rivals, the player went alone")
  end
  ok(count(seenObjects, PastRoute.LOOK.giovanni.sprite) == 0 and count(seenObjects, "SPRITE_RIVAL") == 0,
    "both are gone after the scene (%s)", table.concat(seenObjects or {}, ","))
  ok(world.map.id == "ILEX_FOREST" and p.cellX == shrine.x and p.cellY == shrine.y + 1,
    "back at the shrine (%s %s,%s)", tostring(world.map.id), tostring(p.cellX), tostring(p.cellY))
  U.shot(game, out .. "/past-6-back.png")

  -- ------------------------------------------------------------ again
  spritesAtArrival = nil
  exports.setTrip(nil)
  shots = {}
  out = out .. "/again"
  readShrine("a", onText, 2000)
  ok(count(spritesAtArrival, PastRoute.LOOK.giovanni.sprite) == 1 and count(spritesAtArrival, "SPRITE_RIVAL") == 1,
    "a second trip: Giovanni and Silver there again (%s)", table.concat(spritesAtArrival or {}, ","))
  ok(world.map.id == "ILEX_FOREST", "and back at the shrine again")
  return finish()
end
