-- Gleaming Exp's candies from the other mods in the real game
-- (docs/dev/candy-plan.md, pull request 4), on Crystal from the player's
-- own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--     DRIVER_MODS="gleaming_exp gleaming_records gleaming_daily" \
--     tools/driver.sh mods/gleaming_exp/tests/drivers/gifts.lua
--
-- Checks: with 8 badges Gleaming Records pays COMPLETION's prize at the
-- next quiet moment, three EXP.CANDY L into the jar (and the jar), once;
-- Gleaming Daily's missions draw candies once the jar is in the bag, and a
-- candy mission done pays its candy into the jar, not the bag.
-- Screenshots in SHOT_DIR (gifts-*.png).
local U = require("tests.drivers.util")

return function(game)
  -- Gleaming Records and Gleaming Daily are for Crystal only: on Gold and Silver there is nothing
  -- to check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[gifts] SKIP Gleaming Records and Gleaming Daily are for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[gifts] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[gifts] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local x = loader and loader.exports and loader.exports.gleaming_exp
  local daily = loader and loader.exports and loader.exports.gleaming_daily
  if not ok(x and daily and game.save, "gleaming_exp, gleaming_daily and a save") then return finish() end
  local world, save = game.world, game.save
  local function textNow()
    local top = game.stack:top()
    local t = top and (top.pages or top.lines or top.text)
    local acc = {}
    local function flat(v, d)
      if type(v) == "string" then acc[#acc + 1] = v
      elseif type(v) == "table" and d < 3 then for _, e in ipairs(v) do flat(e, d + 1) end end
    end
    flat(t, 0)
    if #acc == 0 and top and top.message and type(top.message.pages) == "table" then flat(top.message.pages, 0) end
    return table.concat(acc, "|")
  end
  local function drain(tag)
    local said, shot = {}, false
    for _ = 1, 300 do
      U.wait(3)
      local t = textNow()
      if t ~= "" and t ~= said[#said] then said[#said + 1] = t end
      if not shot and t:find("CANDY", 1, true) then
        U.wait(30)
        U.still(game, out .. "/gifts-" .. tag .. ".png")
        shot = true
      end
      if #said > 0 and not game.stack:top() and world:acceptsMenuInput() then break end
      U.tap(game, "a")
    end
    return table.concat(said, " / ")
  end

  -- COMPLETION at 8 badges.
  save.inventory.CANDY_JAR = nil
  world:warpToMapId("NEW_BARK_TOWN", 6, 4, "down")
  U.wait(90)
  save.player.badges = { ZEPHYRBADGE = true, HIVEBADGE = true, PLAINBADGE = true, FOGBADGE = true,
    STORMBADGE = true, MINERALBADGE = true, GLACIERBADGE = true }
  save.player.kantoBadges = { BOULDERBADGE = true }
  for _ = 1, 120 do
    U.wait(2)
    if game.stack:top() then break end
  end
  local said = drain("completion")
  ok(said:find("COMPLETION!", 1, true) ~= nil and said:find("8/16", 1, true) ~= nil, "COMPLETION's box: %s", said)
  ok(x.hasJar(save) and x.count("EXP_CANDY_L") == 3, "the jar and three L (L %d)", x.count("EXP_CANDY_L"))
  U.wait(200)
  ok(not game.stack:top() and x.count("EXP_CANDY_L") == 3, "paid once")

  -- The missions: with the jar, candies join the prizes; one done pays.
  local EngineFlags = require("src.core.gen2.EngineFlags")
  world:setEngineFlag(EngineFlags.id("ENGINE_POKEGEAR"), true)
  local rec = daily.missions()
  if not ok(rec ~= nil, "today's missions") then return finish() end
  local M = daily.Missions
  local counts = daily.missionCounts()
  local row = rec.rows[1]
  row.kind, row.n, row.item, row.candy, row.done = "steps", 1, "EXP_CANDY_M", true, nil
  row.base = M.counter(counts, row)
  local m0, bagM = x.count("EXP_CANDY_M"), save.inventory.EXP_CANDY_M
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(90)
  U.hold(game, "left", 20)
  U.wait(20)
  local paid = drain("mission")
  ok(paid:find("EXP.CANDY M", 1, true) ~= nil, "the mission's box names the candy: %s", paid)
  ok(x.count("EXP_CANDY_M") == m0 + 1 and save.inventory.EXP_CANDY_M == bagM, "one M into the jar (%d), not the bag",
    x.count("EXP_CANDY_M"))
  finish()
end
