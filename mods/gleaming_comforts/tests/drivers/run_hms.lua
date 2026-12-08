-- Gleaming Comforts PR 5 in the real game: RUN and FREE HMS, Crystal from
-- the player's own ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/run_hms.lua
--
-- With the two stand-ins for the other authors' mods installed beside it
-- (tests/fixtures/, only their ids), the same driver checks the locks:
--
--   COMFORTS_LOCKS=1 tools/driver.sh mods/gleaming_comforts/tests/drivers/run_hms.lua \
--     mods/gleaming_comforts/tests/fixtures/gen2run mods/gleaming_comforts/tests/fixtures/surf_without_hm_red
--
-- Checks, with the buttons:
--   * RUN: a step on Route 29 takes Crystal's 16 frames walking, 8 with B
--     held (HOLD B), 8 with B up and 16 with B held (ALWAYS), 16 on OFF; on
--     the bike, Crystal's bike pace whatever B does.
--   * FREE HMS: the machines are the bag's HM_* and TM_ROCK_SMASH; a cut tree
--     and the water, pressed with A, with nobody that knows CUT or SURF: OFF
--     is Crystal (the tree "can be CUT", the water nothing), ON asks and
--     does it.  FLY and FLASH in the Pokemon's menu, and FLY opens the map.
--   * the locks: both rows OFF in the mod's OPTIONS page, RUN and FREE HMS
--     do nothing.
-- Screenshots in SHOT_DIR (run-hms-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")
local FieldMoves = require("src.world.gen2.FieldMoves")
local Permissions = require("src.world.gen2.Permissions")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local locks = os.getenv("COMFORTS_LOCKS") == "1"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[run_hms] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[run_hms] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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
    for i = n + 1, #texts do t[#t + 1] = texts[i]:gsub("\n", " ") end
    return t
  end
  local function has(list, pattern)
    for _, s in ipairs(list) do
      if s:find(pattern) then return true end
    end
    return false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_comforts
  local function setOption(key, value)
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end

  -- A party that knows no field move at all.
  local mon = Mon.new(data, "CHIKORITA", 30)
  Mon.stampOT(save, mon)
  mon.moves = { { id = "TACKLE", pp = 35 }, { id = "GROWL", pp = 40 } }
  save.party = { mon }
  save.inventory = save.inventory or {}
  save.player = save.player or {}
  save.player.badges = save.player.badges or {}

  local function settle(limit)
    for _ = 1, limit or 60 do
      local idle = not (world.vm and world.vm:running()) and game.stack:top() == game.overworld
      if idle and not world:busy() then break end
      U.tap(game, "a")
      U.wait(12)
    end
    U.wait(20)
  end

  -- ------------------------------------------------------------------- RUN
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local p = world.player
  -- One step to the left (then back right, so the next one has room): the
  -- frames it took, B held or not.
  local function step(b, dir)
    game.input.state.b = b
    local frames = 0
    local moved = false
    for _ = 1, 12 do
      table.insert(game.input.pressQueue, dir)
      game.input.state[dir] = true
      coroutine.yield()
      frames = frames + 1
      if p.moving then moved = true break end
    end
    local sf = p.stepFrames
    while p.moving and frames < 80 do
      game.input.state[dir] = true
      coroutine.yield()
      frames = frames + 1
    end
    game.input.state[dir] = false
    game.input.state.b = false
    U.wait(10)
    return sf, moved
  end
  local function pace(b)
    local sf, moved = step(b, "left")
    step(false, "right")
    return moved and sf or ("no step (" .. tostring(sf) .. ")")
  end

  if not locks then
    ok(exports.locked().run == nil and exports.locked().freeHms == nil, "no other mod: nothing locked")
    local walk, run = pace(false), pace(true)
    ok(walk == 16, "HOLD B (default): B up walks at Crystal's 16 frames a step (%s)", tostring(walk))
    ok(run == 8, "B held runs, 8 frames a step (%s)", tostring(run))
    -- Half-way through a run, for the picture: the walking frames.
    game.input.state.b = true
    U.hold(game, "left", 4)
    U.shot(game, out .. "/run-hms-1-running.png")
    game.input.state.b = false
    U.wait(30)
    world:warpToMapId("ROUTE_29", 50, 8, "left")
    U.wait(200)
    setOption("run", "always")
    local up, held = pace(false), pace(true)
    ok(up == 8 and held == 16, "ALWAYS: B up runs (%s), B held walks (%s)", tostring(up), tostring(held))
    setOption("run", "off")
    held = pace(true)
    ok(held == 16, "OFF: B held walks (%s)", tostring(held))
    setOption("run", "hold")
    save.inventory.BICYCLE = 1
    local onBike = world:useBike("BICYCLE")
    U.wait(30)
    settle()
    ok(FieldMoves.isBiking(world.playerState), "on the bike (%s)", tostring(onBike))
    local bikeUp, bikeB = pace(false), pace(true)
    ok(bikeUp == bikeB and bikeUp ~= 16, "on the bike: the bike's pace, B or not (%s, %s)", tostring(bikeUp),
      tostring(bikeB))
    world:useBike("BICYCLE")
    U.wait(30)
    settle()
  else
    ok(exports.locked().run == "gen2run", "RUN locked by gen2run (%s)", tostring(exports.locked().run))
    ok(exports.locked().freeHms == "surf_without_hm_red", "FREE HMS locked by Modern Field Moves (%s)",
      tostring(exports.locked().freeHms))
    setOption("run", "always")
    local up, held = pace(false), pace(true)
    ok(up == 16 and held == 16, "locked RUN: Crystal's pace, B or not (%s, %s)", tostring(up), tostring(held))
    setOption("run", "hold")
    -- The mod's OPTIONS page, as START > MODS shows it.
    local manager = Screens.push(game, "ManagerState")
    manager = manager or game.stack:top()
    manager:openOptions({ id = "gleaming_comforts" })
    U.wait(30)
    local shown = {}
    for _, row in ipairs(manager.optionRows or {}) do
      shown[#shown + 1] = row.label .. "=" .. (row.value and row.value() or "")
    end
    local line = table.concat(shown, " ")
    ok(line:find("RUN=OFF: OTHER MOD", 1, true) and line:find("FREE HMS=OFF: OTHER MOD", 1, true),
      "the page shows both OFF: %s", line)
    for _ = 1, 4 do
      U.tap(game, "down")
      U.wait(8)
    end
    U.wait(20)
    U.shot(game, out .. "/run-hms-4-locked.png")
    game.stack:pop()
    U.wait(30)
  end

  -- -------------------------------------------------------------- FREE HMS
  local items = data.items or {}
  local missing = {}
  for _, id in pairs(exports.FreeHms.ITEMS) do
    if not items[id] then missing[#missing + 1] = id end
  end
  ok(#missing == 0, "the machines are Crystal's items (missing: %s)", table.concat(missing, ","))
  for _, id in pairs(exports.FreeHms.ITEMS) do save.inventory[id] = 1 end
  for _, badge in ipairs(FieldMoves.JOHTO_BADGES) do save.player.badges[badge] = true end

  -- The first land cell of `mapId` that faces a cell `want(collision)` says
  -- yes to, standing on a tile that lets the player face it.
  local DIRS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
  local function find(mapId, want)
    world:warpToMapId(mapId, 4, 4, "down")
    U.wait(200)
    local map = world.map
    for y = 1, map.heightCells - 2 do
      for x = 1, map.widthCells - 2 do
        if map:isWalkable(x, y) and not Permissions.isWater(map:cellCollision(x, y)) then
          for dir, d in pairs(DIRS) do
            if want(map:cellCollision(x + d[1], y + d[2]))
                and not FieldMoves.directionBlocked(map:cellCollision(x, y), dir) then
              return x, y, dir, x + d[1], y + d[2]
            end
          end
        end
      end
    end
  end
  local function press(mapId, x, y, dir)
    world:warpToMapId(mapId, x, y, dir)
    U.wait(200)
    if p.facing ~= dir then
      U.tap(game, dir)
      U.wait(20)
    end
    local n = #texts
    U.tap(game, "a")
    U.wait(40)
    return n
  end

  -- CUT, on the first tree a scan of the early maps finds.
  local cutMap
  for _, m in ipairs({ "ROUTE_29", "ROUTE_30", "ROUTE_31", "ROUTE_32", "AZALEA_TOWN", "ILEX_FOREST", "ROUTE_36" }) do
    local x, y, dir, tx, ty = find(m, Permissions.isCutTree)
    if x then
      cutMap = { m, x, y, dir, tx, ty }
      break
    end
  end
  if ok(cutMap ~= nil, "a cut tree found (%s)", cutMap and table.concat(cutMap, ",") or "none") then
    local m, x, y, dir, tx, ty = unpack(cutMap)
    setOption("freeHms", locks and true or false)
    local n = press(m, x, y, dir)
    settle()
    local offLines = since(n)
    ok(has(offLines, "CUT") and Permissions.isCutTree(world.map:cellCollision(tx, ty)),
      "%s: the tree stays, Crystal's line: %s", locks and "locked" or "FREE HMS OFF", table.concat(offLines, " | "))
    if not locks then
      setOption("freeHms", true)
      n = press(m, x, y, dir)
      local asked = since(n)
      U.wait(60)
      U.shot(game, out .. "/run-hms-2-cut.png")
      settle()
      ok(not Permissions.isCutTree(world.map:cellCollision(tx, ty)),
        "ON: asked (%s), YES cuts the tree with nobody knowing CUT", table.concat(asked, " | "))
    end
  end

  -- SURF, from Cherrygrove's shore.
  local sx, sy, sdir = find("CHERRYGROVE_CITY", Permissions.isWater)
  if ok(sx ~= nil, "a shore found in Cherrygrove (%s,%s %s)", tostring(sx), tostring(sy), tostring(sdir)) then
    setOption("freeHms", locks and true or false)
    press("CHERRYGROVE_CITY", sx, sy, sdir)
    settle()
    ok(not FieldMoves.isSurfing(world.playerState), "%s: the water is a dead press",
      locks and "locked" or "FREE HMS OFF")
    if not locks then
      setOption("freeHms", true)
      local n = press("CHERRYGROVE_CITY", sx, sy, sdir)
      settle()
      ok(FieldMoves.isSurfing(world.playerState), "ON: surfing (%s)", table.concat(since(n), " | "))
    end
  end

  -- FLY and FLASH in the Pokemon's menu, opened from START.
  if not locks then
    world:warpToMapId("ROUTE_29", 50, 8, "left")
    U.wait(200)
    setOption("freeHms", true)
    U.tap(game, "start")
    U.wait(30)
    local menu = game.stack:top()
    for i, item in ipairs(menu.items or {}) do
      if item.id == "pokemon" then menu.list.index = i end
    end
    U.tap(game, "a")
    U.wait(60)
    local party = game.stack:top()
    U.tap(game, "a")
    U.wait(30)
    local rows = {}
    for _, row in ipairs(party.submenu and party.submenu.items or {}) do rows[#rows + 1] = row.id end
    U.shot(game, out .. "/run-hms-3-menu.png")
    ok(table.concat(rows, " "):find("^FLY FLASH STATS") ~= nil, "the Pokemon's menu: %s", table.concat(rows, " "))
    U.tap(game, "a")   -- FLY
    U.wait(90)
    local top = game.stack:top()
    local name = top and (top.name or top.__name or (getmetatable(top) and getmetatable(top).__name)) or "?"
    ok(top ~= party and top ~= game.overworld, "FLY opens the map (%s)", tostring(name))
    U.shot(game, out .. "/run-hms-5-fly.png")
  end

  TextBox.new = newBox
  finish()
end
