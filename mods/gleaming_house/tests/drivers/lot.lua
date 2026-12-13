-- Gleaming House PR 7 (docs/dev/house-plan.md) in the real game: the lot,
-- four Pokemon of your boxes in the yard.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_house \
--     tools/driver.sh mods/gleaming_house/tests/drivers/lot.lua
--
-- Six Pokemon in box 1: the day's four stand in the yard with their icons;
-- talking to one says its line and raises its happiness once a day; the
-- one that found something gives it once; withdrawing one leaves the
-- others where they were.
--
-- Shots in SHOT_DIR (lot-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[lot] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[lot] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.still(game, ("%s/lot-%d-%s.png"):format(out, shots, what))
  end
  local world
  local function idle() return not world:scriptRunning() and game.stack:top() == game.overworld end
  local function through(onShot)
    for i = 1, 200 do
      if idle() then break end
      if i == 3 and onShot then shot(onShot) end
      U.tap(game, "a") U.wait(20)
    end
    U.wait(20)
  end
  local function at(map, x, y, facing)
    world:warpToMapId(map, x, y, facing)
    U.wait(90)
  end

  U.wait(60)
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_house
  if not ok(ex and ex.Lot and ex.lotTalk, "the mod is loaded with its lot") then return finish() end
  local Yard, Lot = ex.Yard, ex.Lot
  if not game.save then U.newGame(game) U.wait(60) end
  world = game.world
  local data = game.data
  local Mon = require("src.battle.gen2.Mon")
  local lead = Mon.new(data, "CYNDAQUIL", 20, {})
  Mon.stampOT(game.save, lead)
  game.save.party = { lead }
  local box = {}
  for i, sp in ipairs({ "PIKACHU", "MAREEP", "TOGEPI", "SNORLAX", "LAPRAS", "EEVEE" }) do
    local m = Mon.new(data, sp, 10 + i, {})
    Mon.stampOT(game.save, m)
    m.happiness = ({ 30, 100, 200, 100, 100, 100 })[i]
    box[i] = m
  end
  game.save.boxes = game.save.boxes or {}
  game.save.boxes[1] = box
  local egg = Mon.new(data, "TOGEPI", 5, {})
  egg.isEgg = true
  box[#box + 1] = egg
  ex.setOwned(true)
  local store = ex.store()
  store:set("lot", nil)

  at(Yard.ID, 13, 10, "down")
  local today = ex.today()
  local tid = tonumber(game.save.player.id) or 0
  local picks = Lot.cells(store, game.save, today, tid)
  ok(#picks == 4, "four of the six (%d)", #picks)
  for _, p in ipairs(picks) do ok(not p.mon.isEgg, "%s is not an Egg", p.mon.species) end
  local objs = {}
  for _, obj in ipairs(world.map.def.objects or {}) do if obj.lotCell then objs[obj.lotCell] = obj end end
  for i = 1, 4 do
    ok(objs[i] and objs[i].x == Lot.CELLS[i].x and objs[i].y == Lot.CELLS[i].y,
      "the %d. stands at its cell", i)
  end
  shot("lot")

  -- Talk to each: happiness up once, the finder gives something.
  local bagBefore = 0
  for _, n in pairs(game.save.inventory or {}) do bagBefore = bagBefore + (tonumber(n) or 0) end
  local finder = Lot.finder(Lot.COUNT, today, tid)
  for i = 1, 4 do
    local c = Lot.CELLS[i]
    local mon = picks[i].mon
    local h0 = mon.happiness
    local face, px, py = "up", c.x, c.y + 1
    if i == 2 then face, px, py = "left", c.x + 1, c.y end
    at(Yard.ID, px, py, face)
    U.tap(game, "a") U.wait(30)
    ok(world:scriptRunning(), "the %d. talks (%s)", i, mon.species)
    through(i == finder and "found" or ("talk-" .. i))
    ok(mon.happiness == math.min(255, h0 + 1), "%s: happiness %d -> %d", mon.species, h0, mon.happiness)
  end
  local bagAfter = 0
  for _, n in pairs(game.save.inventory or {}) do bagAfter = bagAfter + (tonumber(n) or 0) end
  ok(bagAfter == bagBefore + 1, "one thing found (%d -> %d, %s)", bagBefore, bagAfter, tostring(ex.lotTalk.state.last))
  -- Again: no more happiness, nothing more found.
  local c = Lot.CELLS[finder]
  local mon = picks[finder].mon
  local h1 = mon.happiness
  at(Yard.ID, finder == 2 and c.x + 1 or c.x, finder == 2 and c.y or c.y + 1, finder == 2 and "left" or "up")
  U.tap(game, "a") U.wait(30)
  through()
  ok(mon.happiness == h1 and ex.lotTalk.state.last == "talked", "once a day (%s)", tostring(ex.lotTalk.state.last))

  -- One withdrawn: the others stay where they were.
  local gone = picks[1]
  table.remove(game.save.boxes[gone.box], gone.slot)
  at(Yard.ID, 13, 10, "down")
  local again = Lot.cells(store, game.save, today, tid)
  ok(again[1] and again[1].id ~= gone.id and again[2].id == picks[2].id and again[3].id == picks[3].id
    and again[4].id == picks[4].id, "withdrawn: the fifth takes its cell, the others stay")
  shot("after-withdraw")
  finish()
end
