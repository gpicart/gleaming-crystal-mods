-- Gleaming Exp's candy man in the real game (docs/dev/candy-plan.md, pull
-- request 3), on Crystal from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_exp" \
--     tools/driver.sh mods/gleaming_exp/tests/drivers/candyman.lua
--
-- Checks: a Super Nerd stands in Goldenrod's Underground at his cell; the
-- first talk gives the CANDY JAR and one S candy; the next opens a mart with
-- the five candies at one yen a point; buying three M takes ¥9,000 and puts
-- them in the jar, not the bag; a size at 99 says the jar is full and
-- sells nothing.  Screenshots in SHOT_DIR (candyman-*.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[candyman] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[candyman] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local x = loader and loader.exports and loader.exports.gleaming_exp
  if not ok(x ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world, save = game.world, game.save
  local M = x.CandyMan

  local function settle()
    U.wait(60)
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.tap(game, "b")
      U.wait(2)
    end
    U.wait(40)
  end
  local function flat(v, acc, depth)
    if type(v) == "string" then acc[#acc + 1] = v
    elseif type(v) == "table" and depth < 3 then
      for _, e in ipairs(v) do flat(e, acc, depth + 1) end
    end
    return acc
  end
  local function textOf(top)
    local msg = type(top.message) == "table" and top.message.pages
    local acc = flat(msg or top.pages or top.lines or top.text or top.message, {}, 0)
    return #acc > 0 and table.concat(acc, "|") or nil
  end
  local function him()
    for _, n in ipairs(world.npcs or {}) do
      if n.def and n.def.gleamingCandyMan then return n end
    end
    return nil
  end
  local function talk()
    local pl = world.player
    -- Across the counter, as Crystal's sellers are talked to.
    pl.cellX, pl.cellY, pl.px, pl.py, pl.facing = M.NPC.x - 2, M.NPC.y, (M.NPC.x - 2) * 16, M.NPC.y * 16, "right"
    U.wait(4)
    U.tap(game, "a")
  end

  save.inventory.CANDY_JAR = nil
  world:warpToMapId(M.MAP, M.NPC.x - 2, M.NPC.y, "right")
  settle()
  local n = him()
  ok(n ~= nil and n.cellX == M.NPC.x and n.cellY == M.NPC.y, "the candy man stands at (%d,%d)", M.NPC.x, M.NPC.y)
  ok(n ~= nil and n.def.sprite == x.CandySprite.NAME, "in his own sprite (%s)", tostring(n and n.def.sprite))
  U.still(game, out .. "/candyman-1-place.png")

  talk()
  local said, shot = {}, false
  for _ = 1, 300 do
    U.wait(3)
    local top = game.stack:top()
    local t = top and textOf(top)
    if t and t ~= said[#said] then said[#said + 1] = t end
    if not shot and t and t:find("CANDY JAR", 1, true) then
      U.wait(30)
      U.still(game, out .. "/candyman-2-jar.png")
      shot = true
    end
    if #said > 0 and not top and world:acceptsMenuInput() then break end
    U.tap(game, "a")
  end
  local all = table.concat(said, " / ")
  ok(all:find("CANDY MAN", 1, true) ~= nil, "he says who he is: %s", all)
  ok(x.hasJar(save) and x.count("EXP_CANDY_S") == 1, "the jar and one S (S %d)", x.count("EXP_CANDY_S"))
  ok(x.candyManMet(), "met once")
  settle()

  local money0 = 20000
  save.player.money = money0
  talk()
  local mart
  for _ = 1, 300 do
    U.wait(2)
    local top = game.stack:top()
    if top and top.martType then mart = top break end
  end
  if not ok(mart ~= nil, "the next talk opens his mart") then return finish() end
  for _ = 1, 200 do
    if mart.phase == "buy" then break end
    U.tap(game, "a")
    U.wait(4)
  end
  U.wait(30)
  U.still(game, out .. "/candyman-3-list.png")
  local shown = {}
  for _, e in ipairs(mart.entries or {}) do shown[#shown + 1] = ("%s %d"):format(e.name, e.price) end
  ok(#shown == 5 and shown[1]:upper() == "EXP.CANDY XS 100" and shown[5]:upper() == "EXP.CANDY XL 30000",
    "five candies at a yen a point: %s", table.concat(shown, ", "))

  -- Three M: down twice, A, up twice (1 -> 3), A, YES.
  local m0 = save.inventory.EXP_CANDY_M
  U.tap(game, "down") U.wait(6)
  U.tap(game, "down") U.wait(6)
  U.tap(game, "a") U.wait(12)
  ok(mart.phase == "buyQuantity" and mart.qtyMax == 6, "how many: at most what ¥20000 pays (%s, %s)",
    tostring(mart.phase), tostring(mart.qtyMax))
  U.tap(game, "up") U.wait(6)
  U.tap(game, "up") U.wait(6)
  U.still(game, out .. "/candyman-4-qty.png")
  U.tap(game, "a") U.wait(40)
  U.still(game, out .. "/candyman-5-price.png")
  local asked = mart.confirm and table.concat(flat(mart.confirm.pages, {}, 0), "|") or ""
  ok(asked:find("¥9000", 1, true) ~= nil, "the price line: %s", asked)
  for _ = 1, 40 do
    U.tap(game, "a")
    U.wait(8)
    if x.count("EXP_CANDY_M") >= 3 then break end
  end
  ok(x.count("EXP_CANDY_M") == 3 and save.player.money == money0 - 9000,
    "three M in the jar, ¥9000 paid (%d left)", save.player.money)
  ok(save.inventory.EXP_CANDY_M == m0, "nothing in the bag")
  for _ = 1, 20 do
    U.tap(game, "a") U.wait(6)
    if mart.phase == "buy" and not mart.message then break end
  end

  -- XS at 99: the jar is full.
  x.giveCandy("EXP_CANDY_XS", 99)
  mart.index = 1
  local before = save.player.money
  U.tap(game, "a") U.wait(40)
  U.still(game, out .. "/candyman-6-full.png")
  local said2 = textOf(mart) or ""
  ok(said2:find("JAR", 1, true) ~= nil and mart.phase ~= "buyQuantity", "XS at 99: %s", said2)
  ok(save.player.money == before, "and nothing sold")
  for _ = 1, 30 do U.tap(game, "b") U.wait(6) end
  settle()
  finish()
end
