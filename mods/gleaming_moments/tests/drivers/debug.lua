-- Gleaming Moments PR 10 in the real game: the debug menu's Moments tab,
-- with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_ui gleaming_moments" \
--     tools/driver.sh mods/gleaming_moments/tests/drivers/debug.lua
--
-- Checks: the Moments tab is on the Mods page with its four rows; Evolve
-- evolves the first Pokemon (its card is drawn); Hatch hatches an Egg of
-- its species (the newborn's card); Hall of Fame inducts the party (the
-- photo); PC viewer opens the Hall of Fame on its photo.  Shots in
-- SHOT_DIR (moments-debug-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[moments-debug] SKIP Gleaming Debug is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[moments-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[moments-debug] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local exports = game.mods.exports.gleaming_moments
  local debug = game.mods.exports.gleaming_debug
  if not ok(exports and debug and debug.Debug, "the mod and the debug menu are there") then return finish() end
  local world, data, save = game.world, game.data, game.save
  world:warpToMapId("ROUTE_34", 10, 14, "down")
  U.wait(120)
  local page = debug.Debug.pages and debug.Debug.pages.gleaming_moments
  if not ok(page ~= nil, "the Moments tab is on the Mods page") then return finish() end
  local rows = type(page.rows) == "function" and page.rows({ game = game }) or page.rows
  local by = {}
  for _, r in ipairs(rows) do by[r.label] = r end
  ok(by["Evolve"] and by["Hatch"] and by["Hall of Fame"] and by["PC viewer"], "its four rows")
  local said
  local ctx = { game = game, say = function(t) said = t end, touch = function() end }
  local function top() return game.stack:top() end
  local n = 0
  local function still(name)
    n = n + 1
    U.still(game, ("%s/moments-debug-%d-%s.png"):format(out, n, name))
  end
  -- Presses `key` every 20 frames until `done()` (at most `frames`).
  local function pressUntil(key, done, frames)
    for f = 1, frames or 3000 do
      if done() then return true end
      if f % 20 == 0 then U.tap(game, key) else U.wait(1) end
    end
    return done()
  end
  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end

  save.party = { mk("CYNDAQUIL", 14) }
  local base = top()
  local before = exports.drawn()
  by["Evolve"].action(ctx)
  pressUntil("a", function() return top() ~= base and top().phase == "gleamingCard" end)
  ok(top().phase == "gleamingCard", "Evolve: the card")
  still("evolve")
  pressUntil("a", function() return top() == base end)
  ok(save.party[1].species == "QUILAVA", "Cyndaquil became Quilava")
  ok(exports.drawn().evolutionCard > before.evolutionCard, "the card was drawn")

  save.party = { mk("TOGEPI", 10) }
  by["Hatch"].action(ctx)
  local carded = pressUntil("a", function() local t = top() return t and t.gleamingCard ~= nil end)
  ok(carded, "Hatch: the newborn's card")
  if carded then still("hatch") end
  pressUntil("b", function() return save.party[2] and not save.party[2].isEgg and top() == base end, 4000)
  ok(save.party[2] and save.party[2].species == "TOGEPI" and not save.party[2].isEgg, "a Togepi hatched")
  U.wait(200)

  by["Hall of Fame"].action(ctx)
  pressUntil("a", function() local t = top() return t and t.phase == "player" end, 8000)
  ok(top().phase == "player", "Hall of Fame: the photo")
  U.wait(30)
  still("hall")
  pressUntil("a", function() return top() == base end)
  ok(top() == base, "the induction ended")

  by["PC viewer"].action(ctx)
  U.wait(30)
  ok(top() ~= base and top().phase == "gleamingPhoto", "PC viewer: the photo")
  still("viewer")
  pressUntil("b", function() return top() == base end)
  ok(top() == base, "B leaves")
  ok(said == nil, "no message (%s)", tostring(said))
  finish()
end
