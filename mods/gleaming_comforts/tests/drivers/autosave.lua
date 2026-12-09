-- Gleaming Comforts' AUTOSAVE in the real game: Crystal from the player's own
-- ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_comforts \
--     tools/driver.sh mods/gleaming_comforts/tests/drivers/autosave.lua
--
-- Checks:
--   * the game SAVEd once, a map change writes an autosave (in the mod's
--     storage, never the slot's file), a battle's end writes another into
--     the other key without waiting;
--   * at the title, the AUTOSAVE row sits under CONTINUE; its panel shows the
--     autosave; A continues from it (the money and the map of the
--     autosave, not of the save);
--   * after a SAVE, or with the row OFF, the title is Crystal's.
-- Screenshots in SHOT_DIR (autosave-1-title.png, autosave-2-panel.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Save = require("src.core.gen2.Save")
local Autosave_GAP_WAIT = 700  -- more than the gap between two map-change autosaves

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[autosave] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[autosave] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  -- main.lua runs a scripted run's Game:update itself, past the core.update
  -- hook that a played game goes through (PlatformHooks.update); put the
  -- hook back in the way, as a played game has it.
  local Runtime = require("src.mods.Runtime")
  local update = game.update
  game.update = function(g, dt)
    return Runtime.call("core.update", function(gg, d) return update(gg, d) end, g, dt)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data = game.world, game.data
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_comforts
  local auto = exports.autosave
  local function setOption(key, value)
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end
  setOption("autosave", true)

  local save = game.save
  local mon = Mon.new(data, "TYPHLOSION", 50)
  Mon.stampOT(save, mon)
  mon.moves = { { id = "FLAMETHROWER", pp = 15, maxPp = 15 } }
  save.party = { mon }

  -- The slot's save, written once by SAVE.
  world:warpToMapId("CHERRYGROVE_CITY", 10, 8, "down")
  U.wait(200)
  save.player.money = 1111
  ok(game:writeSave() == true, "SAVE writes the slot's save")
  local slotBytes = love.filesystem.read((Save.filenames()))

  -- A map change: an autosave, once the gap after the last one (the warp's
  -- above) has passed.
  U.wait(Autosave_GAP_WAIT)
  local before = auto.writes
  save.player.money = 2222
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  local waited = 0
  while auto.writes == before and waited < Autosave_GAP_WAIT do
    U.wait(10)
    waited = waited + 10
  end
  ok(auto.writes == before + 1, "a map change writes an autosave (%d -> %d, %d frames)", before, auto.writes, waited)
  local firstKey = auto.last and auto.last.key
  local stored = auto.storage:read(game, firstKey or "autosave-a")
  ok(stored and stored.save and stored.save.player.money == 2222 and stored.stamp.map == "ROUTE_29",
    "it holds the game now (%s, money %s, on %s)", tostring(firstKey),
    tostring(stored and stored.save.player.money), tostring(stored and stored.stamp.map))
  ok(love.filesystem.read((Save.filenames())) == slotBytes, "the slot's save is untouched")

  -- A battle's end: another, in the other key, without waiting.
  local foe = Mon.new(data, "RATTATA", 5, { wild = true })
  ok(world:startBattle({ wild = foe }), "a wild Rattata battle starts")
  local screen
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then screen = top break end
  end
  if ok(screen ~= nil, "the battle opened") then
    for _ = 1, 600 do
      if screen.phase == "menu" then break end
      U.tap(game, "a")
      U.wait(2)
    end
    save.player.money = 3333
    screen:submit({ kind = "move", move = "FLAMETHROWER", index = 1 })
    for frame = 1, 6000 do
      if game.stack:top() ~= screen then break end
      if frame % 8 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    ok(game.stack:top() ~= screen, "the battle ended")
  end
  for _ = 1, 40 do
    if auto.writes == before + 2 then break end
    U.tap(game, "a")
    U.wait(10)
  end
  ok(auto.writes == before + 2 and auto.last.key ~= firstKey, "the battle's end writes the other key (%d writes, %s)",
    auto.writes - before, tostring(auto.last and auto.last.key))
  local money = save.player.money
  local x, y = world.player.cellX, world.player.cellY

  -- The title.  Crystal's CONTINUE panel (B backs out of it): Gleaming
  -- Menus' FILE CARD goes in on one press, so its card is off here.
  local loaderOptions = game.mods and game.mods.modOptions
  if loaderOptions and game.mods.exports.gleaming_menus then
    loaderOptions.gleaming_menus = loaderOptions.gleaming_menus or {}
    loaderOptions.gleaming_menus.fileCard = "crystal"
  end
  local function title()
    game:showMainMenu()
    U.wait(60)
    local menu = game.stack:top()
    local labels = {}
    for _, item in ipairs(menu and menu.list and menu.list.items or {}) do
      labels[#labels + 1] = tostring(item.label)
    end
    return menu, table.concat(labels, " ")
  end
  local menu, rows = title()
  ok(rows:find("^CONTINUE AUTOSAVE NEW GAME") ~= nil, "the title offers the autosave under CONTINUE: %s", rows)
  U.shot(game, out .. "/autosave-1-title.png")
  U.tap(game, "down")
  U.wait(10)
  U.tap(game, "a")
  U.wait(40)
  ok(menu.phase == "confirm" and menu.save.player.money == money, "its panel shows the autosave (money %s)",
    tostring(menu.save and menu.save.player.money))
  U.shot(game, out .. "/autosave-2-panel.png")
  U.tap(game, "b")
  U.wait(20)
  ok(menu.phase == "menu" and menu.save.player.money == 1111, "B backs out to the slot's save (%s)",
    tostring(menu.save.player.money))
  U.tap(game, "a")
  U.wait(40)
  U.tap(game, "a")
  U.wait(240)
  world = game.world
  ok(game.save.player.money == money and world.map.id == "ROUTE_29" and world.player.cellX == x
    and world.player.cellY == y,
    "A continues from the autosave (money %s, %s %s,%s)", tostring(game.save.player.money),
    tostring(world.map.id), tostring(world.player.cellX), tostring(world.player.cellY))

  -- A SAVE after it: the title is Crystal's.
  ok(game:writeSave() == true, "SAVE again")
  rows = select(2, title())
  ok(rows:find("AUTOSAVE") == nil, "the save newer than the autosaves: Crystal's title (%s)", rows)

  -- The row OFF: Crystal's title even with a newer autosave.
  U.tap(game, "a")
  U.wait(40)
  U.tap(game, "a")
  U.wait(240)
  -- An autosave in the same second as the SAVE is not newer than it.
  local saved = os.time()
  while os.time() <= saved do U.wait(1) end
  game.save.player.money = 4444
  game.world:warpToMapId("CHERRYGROVE_CITY", 10, 8, "down")
  U.wait(Autosave_GAP_WAIT)
  setOption("autosave", false)
  rows = select(2, title())
  ok(rows:find("AUTOSAVE") == nil, "AUTOSAVE OFF: Crystal's title (%s)", rows)
  setOption("autosave", true)
  rows = select(2, title())
  ok(rows:find("AUTOSAVE") ~= nil, "ON again: offered (%s)", rows)

  finish()
end
