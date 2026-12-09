-- Gleaming Box's START BOX row in the real game: BOX in START under
-- POKeGEAR, A opens the boxes over START, B comes back; START BOX OFF takes
-- the row away; with PC BOXES CRYSTAL the row opens Crystal's Bill's PC.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_box" \
--     tools/driver.sh mods/gleaming_box/tests/drivers/start.lua
--   DRIVER_MODS="gleaming_ui gleaming_box gleaming_menus" ... (the phone)
--
-- Shots in SHOT_DIR (box-start-*.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[box-start] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[box-start] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(name) ok(U.shot(game, out .. "/" .. name), "shot %s", name) end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_box
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s)", tostring(entry and entry.state))
  local ex = loader.exports.gleaming_box
  local phone = loader.exports.gleaming_menus and loader.exports.gleaming_menus.phoneOn
    and loader.exports.gleaming_menus.phoneOn()
  local suffix = phone and "-phone" or ""
  local Mon = require("src.battle.gen2.Mon")
  local EngineFlags = require("src.core.gen2.EngineFlags")
  local save = game.save
  local starter = Mon.new(game.data, "TYPHLOSION", 40)
  Mon.stampOT(save, starter)
  save.party = { starter }
  save.engineFlags = save.engineFlags or {}
  save.engineFlags[EngineFlags.id("ENGINE_POKEGEAR")] = true
  save.engineFlags[EngineFlags.id("ENGINE_POKEDEX")] = true
  game.world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local overworld = game.stack:top()

  local function openStart()
    for _ = 1, 5 do
      U.tap(game, "start")
      U.wait(30)
      local top = game.stack:top()
      if top and top.items and top.list then return top end
    end
    return game.stack:top()
  end
  local function closeTo(screen)
    for _ = 1, 20 do
      if game.stack:top() == screen then return true end
      U.tap(game, "b")
      U.wait(15)
    end
    return game.stack:top() == screen
  end
  local function rowIndex(menu)
    for i, it in ipairs(menu and menu.items or {}) do if it.gleamingBox then return i end end
    return nil
  end
  local function setOption(key, value)
    loader.modOptions.gleaming_box = loader.modOptions.gleaming_box or {}
    loader.modOptions.gleaming_box[key] = value
  end

  local start = openStart()
  local index = rowIndex(start)
  ok(index ~= nil and start.items[index - 1] and start.items[index - 1].value == "pokegear",
    "BOX right under POKeGEAR (%s)", phone and "the phone" or "Crystal's list")
  if not index then shot("box-start-no-row" .. suffix .. ".png"); return finish() end
  start.list.index = index
  U.wait(10)
  shot("box-start-1-row" .. suffix .. ".png")
  local drawn = ex.drawn()
  U.tap(game, "a")
  U.wait(40)
  local screen = game.stack:top()
  ok(screen and screen.screenId == "GleamingBox" and ex.drawn() > drawn, "A opens the boxes (%s)",
    tostring(screen and screen.screenId))
  shot("box-start-2-open" .. suffix .. ".png")
  U.tap(game, "b")
  U.wait(30)
  ok(game.stack:top() == start, "B goes back to START")
  closeTo(overworld)

  setOption("boxes", "crystal")
  start = openStart()
  index = rowIndex(start)
  if ok(index ~= nil, "PC BOXES CRYSTAL: the row is still there") then
    start.list.index = index
    U.wait(10)
    U.tap(game, "a")
    U.wait(40)
    local pc = game.stack:top()
    ok(pc and pc ~= start and pc.screenId ~= "GleamingBox" and pc.entries ~= nil,
      "it opens Crystal's Bill's PC (%s)", tostring(pc and pc.screenId))
    shot("box-start-3-crystal" .. suffix .. ".png")
  end
  closeTo(overworld)
  setOption("boxes", "gleaming")

  setOption("start", "off")
  start = openStart()
  ok(start and start.items and rowIndex(start) == nil, "START BOX OFF: no row")
  closeTo(overworld)
  setOption("start", "on")
  finish()
end
