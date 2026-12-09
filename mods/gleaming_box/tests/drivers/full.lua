-- Gleaming Box's FULL BOX NEXT in the real game: a wild catch with a full
-- party.  Box 1 full: the catch goes to box 2, which becomes current, and the
-- line says so.  Box 2 with 19: the catch fills it, the next box becomes
-- current, Bill does not call.  FULL BOX CRYSTAL: the ball is refused.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_box" \
--     tools/driver.sh mods/gleaming_box/tests/drivers/full.lua
--
-- Shots in SHOT_DIR (box-full-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[box-full] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[box-full] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(name) ok(U.shot(game, out .. "/" .. name), "shot %s", name) end

  U.wait(60)
  local loader = game.mods
  local ex = loader.exports.gleaming_box
  ok(ex and ex.Full ~= nil, "the mod loaded with FULL BOX")
  local data, save, world = game.data, game.save, game.world
  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  local function fill(n)
    local t = {}
    for i = 1, n do t[i] = mk("RATTATA", 5) end
    return t
  end
  save.party = { mk("TYPHLOSION", 50), mk("PIDGEOT", 40), mk("AMPHAROS", 40), mk("GOLEM", 40),
    mk("LAPRAS", 40), mk("ESPEON", 40) }
  save.inventory = save.inventory or {}
  save.inventory.MASTER_BALL = 5
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(120)
  local overworld = game.stack:top()

  -- A wild battle, a Master Ball, every line through; returns the battle
  -- screen and the lines it showed.
  local function catch(species, tag)
    local wild = Mon.new(data, species, 5, { wild = true })
    world:startBattle({ wild = wild })
    local bs
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then bs = top break end
    end
    if not ok(bs ~= nil, "%s: a wild battle", tag) then return nil end
    for _ = 1, 600 do
      if bs.phase == "menu" then break end
      U.tap(game, "a") U.wait(2)
    end
    U.wait(30)
    bs:useItem("MASTER_BALL")
    local seen, shotTaken = {}, false
    for _ = 1, 1500 do
      local m = bs.message
      local text = type(m) == "string" and m or (type(m) == "table" and (m.text or "")) or ""
      if text ~= "" and seen[#seen] ~= text then seen[#seen + 1] = text end
      if not shotTaken and (text:find("full", 1, true)) then
        U.wait(200)
        shot("box-full-" .. tag .. ".png")
        shotTaken = true
      end
      if game.stack:top() == overworld then break end
      U.tap(game, "b") U.wait(4)
    end
    for _ = 1, 200 do
      if game.stack:top() == overworld then break end
      U.tap(game, "b") U.wait(5)
    end
    for _, t in ipairs(seen) do print("[box-full] line: " .. t:gsub("\n", "/"):gsub("\f", "//")) end
    return bs, wild, seen
  end

  -- Box 1 full, box 2 empty: "was".
  save.boxes = { fill(20), {}, fill(19) }
  save.currentBox = 1
  local bs, wild = catch("SENTRET", "was")
  if bs then
    ok(save.boxes[2][1] == wild, "the catch is in box 2")
    ok(save.currentBox == 2, "box 2 is current (%s)", tostring(save.currentBox))
    ok(#save.boxes[1] == 20, "box 1 kept its twenty")
    ok(ex.lastFullLine == "Box1 was full.\nIt went to Box2.", "the line: %q", tostring(ex.lastFullLine))
  end

  -- Box 3 with 19 and current: the catch fills it, box 4 next, no Bill call.
  ex.lastFullLine = nil
  save.currentBox = 3
  bs, wild = catch("PIDGEY", "now")
  if bs then
    ok(save.boxes[3][1] == wild and #save.boxes[3] == 20, "the catch filled box 3")
    ok(save.currentBox == 4, "box 4 is current (%s)", tostring(save.currentBox))
    ok(not bs.battle.boxFilled, "Bill does not call")
    ok(ex.lastFullLine == "Box3 is full now.\nNext: Box4.", "the line: %q", tostring(ex.lastFullLine))
  end

  -- FULL BOX CRYSTAL: box 4 full, the ball stays in the bag.
  loader.modOptions.gleaming_box = loader.modOptions.gleaming_box or {}
  loader.modOptions.gleaming_box.full = "crystal"
  save.boxes[4] = fill(20)
  save.currentBox = 4
  local balls = save.inventory.MASTER_BALL
  bs = catch("HOOTHOOT", "crystal")
  if bs then
    ok(save.currentBox == 4 and #save.boxes[4] == 20, "CRYSTAL: nothing moves")
    ok(save.inventory.MASTER_BALL == balls, "CRYSTAL: the ball was not used (%s)", tostring(save.inventory.MASTER_BALL))
  end
  loader.modOptions.gleaming_box.full = "next"
  finish()
end
