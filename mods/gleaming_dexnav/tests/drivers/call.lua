-- Gleaming DexNav PR 4 in the real game: the call.  Crystal from the
-- player's own ROM, gleaming_ui and gleaming_dexnav.
--
--   DRIVER_MODS="gleaming_ui gleaming_dexnav" \
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_dexnav/tests/drivers/call.lua
--
-- Checks: on Route 29 by day Pidgey's card says "A Call" and Hoothoot's
-- "Not this hour!"; Headbutt's "Face a tree!" away from a tree, "Need
-- Headbutt!" facing one with nobody knowing it, "A Call" (or "Not on this
-- tree!") once a party Pokemon knows it; a rod's "Face the water!" on
-- land and "A Call" facing water; DEXNAV CALL OFF: no button; A on Pidgey
-- closes the DexNav and START and starts a wild battle with Pidgey at
-- Route 29's levels.  Shots in SHOT_DIR (dexnav-call-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Permissions = require("src.world.gen2.Permissions")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[call] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[call] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/dexnav-call-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  -- Gleaming Unlocks, installed beside it on the three games, keeps
  -- the call (the NAV ANTENNA) back until its key: INFO ALL opens it.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_unlocks = loader.modOptions.gleaming_unlocks or {}
  loader.modOptions.gleaming_unlocks.info = "all"
  local ex = loader and loader.exports.gleaming_dexnav
  local world, data, save = game.world, game.data, game.save
  if not ok(ex and ex.open and ex.Call and world and data, "the Crystal world booted with the mod") then
    return finish()
  end
  local function mk(sp, lv, move)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    if move and m.moves and m.moves[1] then
      local copy = {}
      for k, v in pairs(type(m.moves[1]) == "table" and m.moves[1] or {}) do copy[k] = v end
      copy.id = move
      m.moves[#m.moves < 4 and #m.moves + 1 or 4] = type(m.moves[1]) == "table" and copy or move
    end
    return m
  end
  save.party = { mk("QUILAVA", 18) }
  save.pokedex = { seen = { PIDGEY = true, HOOTHOOT = true, SPEAROW = true, MAGIKARP = true },
    caught = { PIDGEY = true } }
  save.inventory = save.inventory or {}
  save.inventory.GOOD_ROD = 1
  save.engineFlags = save.engineFlags or {}
  save.engineFlags[EngineFlags.id("ENGINE_POKEDEX")] = true
  world.tod = "DAY"

  -- A walkable cell facing a cell `want(coll)` from below; warps there.
  local function standFacing(mapId, want)
    world:warpToMapId(mapId, 4, 4, "down")
    U.wait(60)
    local map = world.map
    for y = 1, map.heightCells - 2 do
      for x = 0, map.widthCells - 1 do
        local below = map:cellCollision(x, y + 1)
        if want(world:cellCollisionAcross(map, x, y)) and Permissions.of(below) == Permissions.LAND
          and not world:npcAt(x, y + 1) then
          world:warpToMapId(mapId, x, y + 1, "up")
          U.wait(60)
          return true
        end
      end
    end
    return false
  end
  -- The card of `species` on the way `kind` of the area.
  local function cardOf(area, kind, species)
    for li, line in ipairs(area.lines) do
      for ci, r in ipairs(line.cells) do
        if line.way.way == kind and (not species or r.species == species) then
          area.cursor = { line = li, cell = ci, scroll = 0 }
          return area:openCard()
        end
      end
    end
    return nil
  end
  local function label(card) local b = card and card:button() return b and b.label or "(none)" end

  -- Route 29 by day, on land.
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(100)
  world.tod = "DAY"
  local area = ex.open(game, "ROUTE_29")
  U.wait(10)
  local pidgey = cardOf(area, "land", "PIDGEY")
  ok(label(pidgey) == "A Call", "Pidgey by day: %s", label(pidgey))
  shot("pidgey")
  pidgey:close()
  area.daytime = "NITE"
  area:refresh()
  local owl = cardOf(area, "land", "HOOTHOOT")
  ok(label(owl) == "Not this hour!", "Hoothoot by day: %s", label(owl))
  shot("hoothoot")
  owl:close()
  area:close()

  -- Headbutt, on Route 29's trees.
  area = ex.open(game, "ROUTE_29")
  local away = cardOf(area, "headbutt")
  ok(label(away) == "Face a tree!", "away from a tree: %s", label(away))
  away:close()
  area:close()
  local function isTree(c) return Permissions.isHeadbuttTree(c) end
  if ok(standFacing("ROUTE_29", isTree), "a Headbutt tree on Route 29") then
    area = ex.open(game, "ROUTE_29")
    local card = cardOf(area, "headbutt")
    ok(label(card) == "Need Headbutt!", "nobody knows Headbutt: %s", label(card))
    card:close()
    area:close()
    save.party = { mk("QUILAVA", 18, "HEADBUTT") }
    area = ex.open(game, "ROUTE_29")
    card = cardOf(area, "headbutt")
    ok(label(card) == "A Call" or label(card) == "Not on this tree!", "Headbutt facing a tree: %s", label(card))
    shot("headbutt")
    card:close()
    area:close()
  end

  -- A rod: Route 32's water.
  world:warpToMapId("ROUTE_32", 6, 10, "down")
  U.wait(60)
  area = ex.open(game, "ROUTE_32")
  local dry = cardOf(area, "good")
  ok(label(dry) == "Face the water!" or not dry, "a rod on land: %s", label(dry))
  if dry then dry:close() end
  area:close()
  if ok(standFacing("ROUTE_32", function(c) return Permissions.surfable(c) == "water" end), "water on Route 32") then
    area = ex.open(game, "ROUTE_32")
    local wet = cardOf(area, "good")
    ok(label(wet) == "A Call", "a rod facing water: %s", label(wet))
    shot("rod")
    wet:close()
    area:close()
  end

  -- DEXNAV CALL OFF.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_dexnav = loader.modOptions.gleaming_dexnav or {}
  loader.modOptions.gleaming_dexnav.call = "off"
  ok(ex.callOn() == false, "the option reads OFF")
  area = ex.open(game, "ROUTE_32")
  local plain = cardOf(area, "good")
  ok(plain and plain:button() == nil, "CALL OFF: no button")
  shot("off")
  plain:close()
  area:close()
  loader.modOptions.gleaming_dexnav.call = "on"

  -- The battle, from START.
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(100)
  world.tod = "DAY"
  local overworld = game.stack:top()
  U.tap(game, "start")
  U.wait(30)
  local start = game.stack:top()
  area = ex.open(game, "ROUTE_29")
  U.wait(10)
  local card = cardOf(area, "land", "PIDGEY")
  U.wait(10)
  local depth = #game.stack.states
  U.tap(game, "a")
  U.wait(5)
  local below = game.stack.states
  local closed = true
  for _, s in ipairs(below) do if s == area or s == card or s == start then closed = false end end
  ok(closed, "A: the DexNav and START closed (%d states before, %d now)", depth, #below)
  local battle
  for _, s in ipairs(below) do
    if s ~= overworld and s ~= world then battle = s end
  end
  ok(battle ~= nil, "a battle is up (%s)", tostring(battle and (battle.screenId or battle.name)))
  for _ = 1, 40 do
    local top = game.stack:top()
    if top and top.screenId ~= "Gen2BattleTransition" and top ~= overworld then break end
    U.wait(30)
  end
  U.wait(60)
  shot("battle")
  local foe
  for _, s in ipairs(game.stack.states) do
    local e = type(s.battle) == "table" and s.battle.enemy
    if type(e) == "table" and e.species then foe = e end
  end
  -- Route 29's Pidgey: 2 to 3 in Crystal, 2 to 4 in Gold and Silver
  -- (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  local top = (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") == "crystal" and 3 or 4
  ok(foe and foe.species == "PIDGEY" and foe.level >= 2 and foe.level <= top, "wild %s L%s",
    tostring(foe and foe.species), tostring(foe and foe.level))
  finish()
end
