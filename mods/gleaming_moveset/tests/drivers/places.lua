-- Where the new TMs are and the five tutors, in the real game (plan, PR 13):
-- Crystal from the player's own ROM, both mods loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/places.lua
--
-- Checks: every new TM has a place and every new tutor move a tutor; every
-- ball, giver and tutor stands on a free cell the player reaches from the
-- map's warps, and is talked to from one; the marts carry their rows after
-- Crystal's own; a ball gives its TM once; the lighthouse keeper gives
-- Discharge once; the producer waits for Team Rocket to be gone; a tutor
-- teaches its move through Crystal's tutor screen; Crystal's own tutor
-- wears the tutors' sprite.  Screenshots in SHOT_DIR.
local U = require("tests.drivers.util")
local Map = require("src.world.gen2.Map")
local Permissions = require("src.world.gen2.Permissions")
local Mon = require("src.battle.gen2.Mon")

local D = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
local FACE = { up = "down", down = "up", left = "right", right = "left" }
-- Crystal's collision bytes a person walks on: floor and the two grasses.
local WALK = { [0x00] = true, [0x14] = true, [0x18] = true }

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[places] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[places] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack and game.stack:top() end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_moveset
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.failure and (": " .. tostring(entry.failure)) or "")
  if not (entry and entry.state == "loaded") then return finish() end
  if not (game.save and game.world) then U.newGame(game) end
  local data, save, world = game.data, game.save, game.world
  local Places = require("mods.gleaming_moveset.src.Places")
  local Machines = require("mods.gleaming_moveset.src.Machines")
  local TutorSprite = require("mods.gleaming_moveset.src.TutorSprite")

  -- Every new TM somewhere, every new tutor move a tutor.
  local sources = Places.sources()
  local missing = {}
  for _, move in ipairs(Machines.NEW) do if not sources[move] then missing[#missing + 1] = move end end
  for _, move in ipairs(Machines.TUTORS) do
    local taught = false
    for _, s in ipairs(sources[move] or {}) do taught = taught or s.kind == "tutor" end
    if not taught then missing[#missing + 1] = move end
  end
  ok(#missing == 0, "all 55 TMs and %d tutor moves have a place (missing: %s)", #Machines.TUTORS,
    table.concat(missing, " "))

  -- The marts: none of the mod's rows on a new game (no badge); with every
  -- badge, Crystal's rows first, then the mod's.
  local lists = data.gen2Marts.lists
  Places.stock(lists, Places.badges(save))
  ok(#lists[3] > 0 and lists[3][#lists[3]] ~= "TM_AERIAL_ACE",
    "no badge: Violet sells none of the mod's TMs (last row %s)", tostring(lists[3][#lists[3]]))
  Places.stock(lists, function() return true end)
  local badMart = 0
  for mart, moves in pairs(Places.shelves()) do
    local list = lists[mart + 1]
    for _, move in ipairs(moves) do
      local found = false
      for _, id in ipairs(list or {}) do found = found or id == "TM_" .. move end
      if not found then badMart = badMart + 1; print("[places]   mart " .. mart .. " lacks " .. move) end
    end
  end
  ok(badMart == 0, "every mart carries its TMs (%d missing)", badMart)
  ok(lists[10][1] == "TM_THUNDERPUNCH" and lists[10][4] == "TM_FIRE_FANG",
    "Goldenrod 5F: Crystal's three punches, then the fangs (%s, %s)", tostring(lists[10][1]), tostring(lists[10][4]))

  -- The objects: on the maps, on a reached floor cell, talked to from one.
  local function reached(def)
    local map = Map.new(def, world.tilesets[def.tileset])
    local seen, q = {}, {}
    local function push(x, y)
      local k = x .. "," .. y
      if not seen[k] and map:inBounds(x, y) then seen[k] = true q[#q + 1] = { x, y } end
    end
    for _, w in ipairs(def.warps or {}) do push(w.x, w.y) end
    -- Routes are walked into from the next map: seed the open edge cells.
    local w, h = (def.width or 0) * 2, (def.height or 0) * 2
    for key in pairs(def.connections or {}) do
      local dir = tostring(key):lower()
      for n = 0, math.max(w, h) - 1 do
        local x, y
        if dir == "north" then x, y = n, 0
        elseif dir == "south" then x, y = n, h - 1
        elseif dir == "west" then x, y = 0, n
        elseif dir == "east" then x, y = w - 1, n end
        if x and map:inBounds(x, y) and WALK[map:cellCollision(x, y)] then push(x, y) end
      end
    end
    local i = 1
    while i <= #q do
      local c = q[i]
      i = i + 1
      for dir, d in pairs(D) do
        local tx, ty = c[1] + d[1], c[2] + d[2]
        if map:stepPermitted(c[1], c[2], dir) and map:inBounds(tx, ty) then
          local coll = map:cellCollision(tx, ty)
          local hop = Permissions.ledgeFacings(coll)
          if WALK[coll] then
            push(tx, ty)
          elseif hop and hop[dir] then
            -- A ledge jumped the way it faces lands one cell past it.
            push(tx + d[1], ty + d[2])
          end
        end
      end
    end
    return seen, map
  end
  local function objectOf(mapId, tag)
    for _, o in ipairs(data.gen2Maps[mapId].objects or {}) do
      if o.gleamingMoveset == tag then return o end
    end
  end
  -- The cell the player talks from, and the facing, for `o` on `mapId`.
  local function talkFrom(mapId, o)
    local seen = reached(data.gen2Maps[mapId])
    for _, dir in ipairs({ "down", "left", "right", "up" }) do
      local d = D[dir]
      if seen[(o.x + d[1]) .. "," .. (o.y + d[2])] then return o.x + d[1], o.y + d[2], FACE[dir] end
    end
  end
  local rows = {}
  for _, b in ipairs(Places.BALLS) do rows[#rows + 1] = { b.map, "ball:" .. b.move } end
  for _, g in ipairs(Places.GIFTS) do rows[#rows + 1] = { g.map, "gift:" .. g.move } end
  for _, t in ipairs(Places.TUTORS) do rows[#rows + 1] = { t.map, "tutor:" .. t.move } end
  local badCell = 0
  for _, r in ipairs(rows) do
    local o = objectOf(r[1], r[2])
    local def = data.gen2Maps[r[1]]
    local map = Map.new(def, world.tilesets[def.tileset])
    if not (o and map:cellCollision(o.x, o.y) == 0 and talkFrom(r[1], o)) then
      badCell = badCell + 1
      print("[places]   bad cell: " .. r[2] .. " on " .. r[1])
    end
  end
  ok(badCell == 0, "%d places on free cells, each talked to from a reached cell (%d wrong)", #rows, badCell)

  -- Press A until the script is over.
  local function settle()
    for _ = 1, 80 do
      if not (world.vm and world.vm.busy) then break end
      U.tap(game, "a")
      U.wait(10)
    end
    U.wait(30)
  end
  -- Walk up to an object and press A until `done()` or the tries run out.
  local function talkTo(mapId, tag, done, tries)
    local o = objectOf(mapId, tag)
    local x, y, facing = talkFrom(mapId, o)
    world:warpToMapId(mapId, x, y, facing)
    U.wait(220)
    for _ = 1, tries or 40 do
      U.tap(game, "a")
      U.wait(12)
      if done and done() then break end
    end
    settle()
  end
  local function count(id) return (save.inventory and save.inventory[id]) or 0 end

  -- A ball: picked once, then gone.
  local ball = Places.BALLS[1]
  local flag = Places.ballFlag(1)
  local before = count("TM_" .. ball.move)
  talkTo(ball.map, "ball:" .. ball.move, function() return count("TM_" .. ball.move) > before end)
  ok(count("TM_" .. ball.move) == before + 1 and world.events:get(flag),
    "the %s ball gives its TM and hides (%d, flag %s)", ball.move, count("TM_" .. ball.move),
    tostring(world.events:get(flag)))

  -- The lighthouse keeper: Discharge once.
  local keeper = Places.GIFTS[1]
  talkTo(keeper.map, "gift:" .. keeper.move, function() return count("TM_DISCHARGE") > 0 end)
  ok(count("TM_DISCHARGE") == 1, "the lighthouse keeper gives TM105 Discharge (%d)", count("TM_DISCHARGE"))
  U.shot(game, out .. "/places-01-keeper.png")
  talkTo(keeper.map, "gift:" .. keeper.move, nil, 10)
  ok(count("TM_DISCHARGE") == 1, "and only once (%d)", count("TM_DISCHARGE"))

  -- The producer: only once Team Rocket is gone.
  local producer = Places.GIFTS[2]
  world.events:set(Places.EVENT_GOLDENROD_CIVILIANS, false)
  world.events:set(Places.EVENT_CLEARED_RADIO_TOWER, false)
  talkTo(producer.map, "gift:" .. producer.move, nil, 12)
  ok(count("TM_FOUL_PLAY") == 0, "the producer waits while Team Rocket is around (%d)", count("TM_FOUL_PLAY"))
  world.events:set(Places.EVENT_CLEARED_RADIO_TOWER, true)
  talkTo(producer.map, "gift:" .. producer.move, function() return count("TM_FOUL_PLAY") > 0 end)
  ok(count("TM_FOUL_PLAY") == 1, "then gives TM101 Foul Play (%d)", count("TM_FOUL_PLAY"))

  -- A tutor: Signal Beam in Azalea, to a Pikachu.
  local mon = Mon.new(data, "PIKACHU", 5)
  save.party = { mon }
  local function knows(m, move)
    for _, mv in ipairs(m.moves or {}) do if mv.id == move then return true end end
    return false
  end
  local tutor = Places.TUTORS[1]
  local o = objectOf(tutor.map, "tutor:" .. tutor.move)
  ok(o and o.sprite == TutorSprite.NAME, "the Lake of Rage tutor wears the tutors' sprite (%s)",
    tostring(o and o.sprite))
  local x, y, facing = talkFrom(tutor.map, o)
  world:warpToMapId(tutor.map, x, y, facing)
  U.wait(220)
  U.shot(game, out .. "/places-02-tutor.png")
  local MoveTutor = require("src.ui.gen2.MoveTutor")
  local opened = false
  for i = 1, 30 do
    U.tap(game, "a")
    U.wait(15)
    if i == 3 then U.shot(game, out .. "/places-02b-tutor-asks.png") end
    if getmetatable(top()) == MoveTutor then opened = true break end
  end
  ok(opened, "YES opens Crystal's tutor screen")
  U.wait(30)
  U.shot(game, out .. "/places-03-tutor-party.png")
  for _ = 1, 60 do
    U.tap(game, "a")
    U.wait(15)
    if knows(mon, "SIGNAL_BEAM") and getmetatable(top()) ~= MoveTutor then break end
  end
  ok(knows(mon, "SIGNAL_BEAM"), "Pikachu learned Signal Beam from the tutor")
  settle()
  ok(getmetatable(top()) ~= MoveTutor and not (world.vm and world.vm.busy), "and the script ended back on the map")

  -- Crystal's own tutor, in Goldenrod, dressed too.  Gold and Silver have
  -- no such tutor (docs/dev/gold-silver-ai-plan.md): none is dressed there.
  local crystal = (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") == "crystal"
  local dressed
  for _, obj in ipairs(data.gen2Maps.GOLDENROD_CITY.objects) do
    if obj.sprite == TutorSprite.NAME then dressed = obj end
  end
  if crystal then
    ok(dressed ~= nil, "Crystal's Goldenrod tutor wears the tutors' sprite")
  else
    ok(dressed == nil, "no Goldenrod tutor to dress on Gold or Silver")
  end
  if dressed then
    world.events:set(dressed.eventFlag, false)
    world:warpToMapId("GOLDENROD_CITY", dressed.x, dressed.y + 1, "up")
    U.wait(220)
    U.shot(game, out .. "/places-04-goldenrod-tutor.png")
  end

  -- The shop, as the player sees it.
  local MartMenu = require("src.ui.gen2.MartMenu")
  world:warpToMapId("GOLDENROD_DEPT_STORE_5F", 7, 6, "up")
  U.wait(200)
  game.stack:push(MartMenu.new(game, { martId = 9 }))
  U.wait(30)
  U.tap(game, "a")
  U.wait(30)
  for _ = 1, 3 do U.tap(game, "down") U.wait(6) end
  U.shot(game, out .. "/places-05-goldenrod-5f.png")
  game.stack:pop()

  finish()
end
