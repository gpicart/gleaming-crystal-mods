-- Gleaming Comforts' CRITICAL CATCH in the real game, from the player's own
-- ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/critical_catch.lua
--
-- With all 251 species caught (x2.5) and the battle's first byte forced to
-- 0, a POKE BALL at a wild Dratini 20 is a critical capture:
--   * four stars over the shut ball (critical-1-stars-1..3.png),
--   * one shake, then the click,
--   * "A critical capture!" (critical-2-line.png), then Gotcha!,
--   * the Dratini caught.
-- Then OFF, the same forced byte is Crystal's own roll: no mark.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[critical] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[critical] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_comforts
  local CC = exports.CriticalCatch
  local function setOption(key, value)
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end
  ok(exports.criticalCatchOn(), "CRITICAL CATCH is ON by default")

  save.pokedex = save.pokedex or { seen = {}, caught = {} }
  local n = 0
  for id, def in pairs(data.pokemon or {}) do
    if type(def) == "table" and def.catchRate and n < 251 then
      save.pokedex.caught[id], save.pokedex.seen[id] = true, true
      n = n + 1
    end
  end
  ok(CC.factor(CC.caughtCount(save)) == 2.5, "%d species caught: x2.5", CC.caughtCount(save))
  save.inventory = save.inventory or {}
  save.inventory.POKE_BALL = 10
  local lead = Mon.new(data, "TYPHLOSION", 40, {})
  Mon.stampOT(save, lead)
  lead.hp = lead.maxHp
  save.party = { lead }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local function battle(caughtSpecies)
    save.pokedex.caught[caughtSpecies] = nil
    world:startBattle({ wild = Mon.new(data, caughtSpecies, 20, { wild = true }) })
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then screen = top break end
    end
    if not screen then return nil end
    for _ = 1, 900 do
      if screen.phase == "menu" and (screen.messageTimer or 0) <= 0 then break end
      U.tap(game, "a")
      U.wait(3)
    end
    U.wait(30)
    return screen
  end

  -- Forces the battle's next byte to 0, once.
  local function forceZero(screen)
    local random = screen.battle.random
    local first = true
    screen.battle.random = function(...)
      if first then first = false return 0 end
      return random(...)
    end
  end

  -- ------------------------------------------------------------------ ON
  local screen = battle("DRATINI")
  if not ok(screen ~= nil, "a wild Dratini battle opened") then return finish() end
  forceZero(screen)
  screen:useItem("POKE_BALL")
  ok(CC.isCritical(screen.battle), "the throw is a critical capture")
  local mark = CC.marks[screen.battle]
  local starShot, lineShot = false, false
  for _ = 1, 1200 do
    U.wait(1)
    if mark and mark.starsAt and not starShot then
      for k, gap in ipairs({ 1, 6, 8 }) do
        U.wait(gap)
        U.still(game, out .. "/critical-1-stars-" .. k .. ".png")
      end
      starShot = true
      ok(mark.x ~= nil and mark.x > 80, "the stars start on the enemy's side (x %s, y %s)",
        tostring(mark.x), tostring(mark.y))
    end
    if screen.message and tostring(screen.message):find("critical capture", 1, true) and not lineShot then
      U.wait(90)
      U.still(game, out .. "/critical-2-line.png")
      lineShot = true
      ok(mark.shake == 2, "one shake, then the click (%s calls)", tostring(mark.shake))
    end
    if lineShot and screen.message and tostring(screen.message):find("caught", 1, true) then break end
    if lineShot then U.tap(game, "a") end
  end
  ok(starShot, "the stars were drawn over the shut ball")
  ok(lineShot, "\"A critical capture!\" was shown")
  ok(screen.message and tostring(screen.message):find("caught", 1, true), "then Gotcha! (%s)", tostring(screen.message))
  ok(save.pokedex.caught.DRATINI == true, "the Dratini is caught")
  for _ = 1, 600 do
    if game.stack:top() == game.overworld then break end
    U.tap(game, "b")
    U.wait(4)
  end

  -- ----------------------------------------------------------------- OFF
  setOption("criticalCatch", false)
  screen = battle("DRATINI")
  if ok(screen ~= nil, "a second Dratini battle opened") then
    forceZero(screen)
    screen:useItem("POKE_BALL")
    ok(not CC.isCritical(screen.battle), "OFF: the same byte is Crystal's roll, no critical capture")
    for _ = 1, 1200 do
      U.wait(1)
      if screen.message and tostring(screen.message):find("Gotcha", 1, true) then break end
    end
    U.wait(30)
    U.still(game, out .. "/critical-3-plain.png")
  end
  setOption("criticalCatch", true)
  return finish()
end
