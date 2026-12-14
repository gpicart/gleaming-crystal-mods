-- Gleaming Menus, the screens-rest plan's PR 5 in the real game: the PC and
-- the screens beside it, gleaming_ui and gleaming_menus loaded by
-- gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_menus/tests/drivers/pc.lua
--   (VERSION=gold GOLD_ROM=... for Gold)
--
-- The bedroom's item PC: WITHDRAW and TOSS as the bag's cards, the quantity
-- box over them, a withdrawal; DECORATION's kinds and a kind's list, the
-- dolls' side question, a bed set up; the Bank of Mom's panel and its keys;
-- Goldenrod's elevator with every floor; the Day-Care man's card with two
-- Pokemon in; PC CRYSTAL gives Crystal's screens back at once.  Shots in
-- SHOT_DIR (pc-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Decorations = require("src.core.gen2.Decorations")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[pc] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[pc] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/pc-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local menus = loader.exports.gleaming_menus
  if not ok(menus and menus.pcOn and menus.pcOn() == true, "PC is GLEAMING by default") then
    return finish()
  end
  local function setPc(value)
    loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
    loader.modOptions.gleaming_menus.pc = value
  end
  local function drawn(key) return menus.pcDrawn()[key] or 0 end
  local world, data, save = game.world, game.data, game.save
  local a = Mon.new(data, "PIKACHU", 21)
  local b = Mon.new(data, "DITTO", 30)
  Mon.stampOT(save, a)
  save.party = { a, Mon.new(data, "TOGEPI", 5) }
  save.player.money = 3000
  save.pcItems = { POTION = 5, ULTRA_BALL = 12, FULL_RESTORE = 2, NUGGET = 1, MAX_REPEL = 3, ESCAPE_ROPE = 4 }
  world:warpToMapId("PLAYERS_HOUSE_2F", 3, 3, "up")
  U.wait(120)
  local overworld = game.stack:top()
  local function closeAll()
    for _ = 1, 40 do
      if game.stack:top() == overworld then return true end
      U.tap(game, "b") U.wait(12)
    end
    return false
  end

  -- The bedroom's PC: the turn-on line, then the menu.
  world:openPc({ house = true, onDone = function() end })
  U.wait(40)
  local pc = game.stack:top()
  for _ = 1, 4 do if pc.message then U.tap(game, "a") U.wait(20) end end
  if not ok(pc and pc.phase == "menu" and not pc.message, "the item PC's menu is up (%s)",
    tostring(pc and pc.phase)) then return finish() end
  shot("menu")
  U.tap(game, "a") U.wait(40)
  ok(pc.phase == "withdraw", "WITHDRAW: the list (%s)", tostring(pc.phase))
  local before = drawn("items")
  U.wait(10)
  ok(drawn("items") > before, "the list is drawn as cards")
  shot("withdraw")
  for _ = 1, 5 do U.tap(game, "down") U.wait(6) end
  ok(pc.listIndex == 6 and pc.scroll == 2, "down to the sixth stack, four in view (index %d, scroll %d)",
    pc.listIndex, pc.scroll)
  U.tap(game, "down") U.wait(6)
  shot("withdraw-cancel")
  U.tap(game, "up") U.wait(6)
  local picked = pc.rows[pc.listIndex].id
  local had = save.pcItems[picked] or 0
  U.tap(game, "a") U.wait(30)
  ok(pc.qtyState ~= nil, "A: how many")
  shot("withdraw-quantity")
  U.tap(game, "a") U.wait(30)
  for _ = 1, 4 do if pc.message then U.tap(game, "a") U.wait(20) end end
  ok((save.pcItems[picked] or 0) == had - 1, "one %s withdrawn (%d left of %d)", picked,
    save.pcItems[picked] or 0, had)
  U.tap(game, "b") U.wait(30)
  for _ = 1, 4 do if pc.message then U.tap(game, "a") U.wait(20) end end
  -- TOSS is the third row.
  pc.index = 3
  U.tap(game, "a") U.wait(40)
  ok(pc.phase == "toss", "TOSS: the list (%s)", tostring(pc.phase))
  shot("toss")
  U.tap(game, "b") U.wait(30)
  for _ = 1, 4 do if pc.message then U.tap(game, "a") U.wait(20) end end

  -- DECORATION: two beds, a carpet and two dolls owned, the Pikachu bed set
  -- up.
  local events = world.events
  for _, id in ipairs({ 2, 3, 7, 30, 31 }) do Decorations.give(events, id) end
  local deco
  for i, entry in ipairs(pc.entries) do if entry.id == "decoration" then pc.index = i end end
  U.tap(game, "a") U.wait(40)
  deco = game.stack:top()
  if ok(deco and deco.mode == "category", "DECORATION: the kinds (%s)", tostring(deco and deco.mode)) then
    before = drawn("decoration")
    U.wait(10)
    ok(drawn("decoration") > before, "the kinds are drawn as rows")
    ok(deco.isOpaque == true, "a full screen")
    shot("decoration-kinds")
    U.tap(game, "a") U.wait(30)
    ok(deco.mode == "items", "A: the beds")
    shot("decoration-beds")
    U.tap(game, "a") U.wait(40)
    ok(deco.pages ~= nil, "a bed set up: Mom's line over the list")
    shot("decoration-set-up")
    for _ = 1, 4 do if deco.pages then U.tap(game, "a") U.wait(20) end end
    U.tap(game, "b") U.wait(20)
    -- The dolls: the side question.
    for i, category in ipairs(deco.categories) do if category.id == 29 then deco.index = i end end
    U.tap(game, "a") U.wait(30)
    U.tap(game, "a") U.wait(30)
    ok(deco.mode == "side", "a doll asks which side (%s)", tostring(deco.mode))
    shot("decoration-side")
    U.tap(game, "b") U.wait(20)
    U.tap(game, "b") U.wait(20)
    deco.index = #deco.categories + 1
    shot("decoration-exit")
    U.tap(game, "b") U.wait(30)
  end
  closeAll()

  -- The Bank of Mom.
  local amount
  world:bankOfMomAmount("deposit", 1250, 3000, function(v) amount = v end)
  U.wait(30)
  local bank = game.stack:top()
  before = drawn("bank")
  U.wait(10)
  ok(drawn("bank") > before, "the Bank of Mom's panel is drawn")
  U.tap(game, "left") U.wait(6)
  U.tap(game, "left") U.wait(6)
  U.tap(game, "up") U.wait(6)
  U.tap(game, "up") U.wait(6)
  ok(bank.amount == 200, "up twice on the hundreds: ¥200 (%s)", tostring(bank.amount))
  shot("bank")
  bank.kind = "withdraw"
  bank.amount = 5000
  shot("bank-too-much")
  bank.amount = 200
  U.tap(game, "a") U.wait(20)
  ok(amount == 200, "A: ¥200 (%s)", tostring(amount))
  closeAll()

  -- Goldenrod's elevator, from 1F.
  world.backupMapId = "GOLDENROD_DEPT_STORE_1F"
  local floors = {}
  local maps = { "GOLDENROD_DEPT_STORE_B1F", "GOLDENROD_DEPT_STORE_1F", "GOLDENROD_DEPT_STORE_2F",
    "GOLDENROD_DEPT_STORE_3F", "GOLDENROD_DEPT_STORE_4F", "GOLDENROD_DEPT_STORE_5F", "GOLDENROD_DEPT_STORE_6F" }
  for i, map in ipairs(maps) do floors[i] = { floorId = i + 2, warp = 4, destMap = map } end
  local ride
  world:openElevator(floors, function(row) ride = row or false end)
  U.wait(30)
  local lift = game.stack:top()
  before = drawn("elevator")
  U.wait(10)
  ok(drawn("elevator") > before, "the elevator is drawn as a list of floors")
  ok(lift.isOpaque == true, "a full screen")
  shot("elevator")
  for _ = 1, 5 do U.tap(game, "down") U.wait(6) end
  shot("elevator-5f")
  U.tap(game, "b") U.wait(20)
  ok(ride == false, "B: no ride")
  closeAll()

  -- The Day-Care man with Pikachu, the lady with Ditto.
  save.dayCare = { man = { mon = a }, lady = { mon = b } }
  a.experience = (a.experience or 0) + 3000
  save.party = { Mon.new(data, "TOGEPI", 5) }
  world:dayCare("man", function() end)
  U.wait(30)
  before = drawn("dayCare")
  U.wait(10)
  ok(drawn("dayCare") > before, "the Day-Care's card is drawn")
  shot("day-care")
  closeAll()
  save.dayCare = { man = { mon = a }, lady = {} }
  world:dayCare("man", function() end)
  U.wait(30)
  shot("day-care-one")
  closeAll()

  -- PC CRYSTAL: Crystal's screens at once.
  setPc("crystal")
  ok(menus.pcOn() == false, "PC CRYSTAL")
  world:bankOfMomAmount("deposit", 1250, 3000, function() end)
  U.wait(20)
  before = drawn("bank")
  U.wait(10)
  ok(drawn("bank") == before, "Crystal's bank box")
  shot("bank-crystal")
  closeAll()
  world:openElevator(floors, function() end)
  U.wait(30)
  ok(game.stack:top().isOpaque ~= true, "Crystal's elevator over the map")
  shot("elevator-crystal")
  closeAll()
  setPc("gleaming")
  finish()
end
