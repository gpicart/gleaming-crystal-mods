-- Gleaming Battle in the real game: the weather square on the flat screen
-- and the weather's animation on its lines (src/WeatherAnim.lua).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_battle/tests/drivers/weather.lua
--
-- A wild battle on a route in the day's rain (Gleaming Daily) on the flat
-- screen: the opening line plays the rain's animation, the menu shows the
-- square under the foe's card, each turn's "Rain continues to fall." plays
-- Rain Dance cut to a second; then the sun, the sand (its hits without
-- Crystal's own animation) and, with Gleaming Moveset, the hail.  Without
-- Gleaming Daily the battle is put in the rain by hand.  Shots in SHOT_DIR
-- (weather-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[weather] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[weather] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local ex = loader and loader.exports and loader.exports.gleaming_battle
  if not ok(ex ~= nil and ex.weatherAnimInstalled == true, "the weather animation is in place") then return finish() end
  local world, data, save = game.world, game.data, game.save
  local daily = loader.exports.gleaming_daily
  local hail = loader.mods.gleaming_moveset ~= nil and loader.mods.gleaming_moveset.state == "loaded"

  local function mk(sp, lv) local m = Mon.new(data, sp, lv); Mon.stampOT(save, m); m.hp = m.maxHp; return m end
  local lead = mk("TOTODILE", 30)
  lead.moves = { { id = "LEER", pp = 30, maxPp = 30 } }
  save.party = { lead }
  local route = "ROUTE_29"
  if daily then
    for m, k in pairs(daily.weather()) do if k == "rain" then route = m end end
  end
  world:warpToMapId(route, 6, 6, "down")
  U.wait(200)
  require("src.render.Pipelines").setLevel("voxel", 0)
  U.wait(30)

  local wild = Mon.new(data, "GEODUDE", 40, { wild = true })
  wild.moves = { { id = "DEFENSE_CURL", pp = 40, maxPp = 40 } }
  ok(world:startBattle({ wild = wild }), "a wild battle on %s", route)
  local scr
  for _ = 1, 900 do local t = game.stack:top(); if t and t.battle then scr = t break end U.wait(1) end
  if not ok(scr ~= nil, "the battle screen is up") then return finish() end
  if not daily then scr.battle.weather, scr.battle.weatherTurns = "rain", 50 end

  local function counts() return ex.weatherAnims() end
  local shot = {}
  -- Plays `turns` turns (Leer against Defense Curl), shooting the first
  -- weather animation half way.
  local function play(label, turns)
    local t = 0
    for _ = 1, 6000 do
      local a = rawget(scr, "anim")
      if a and a.gleamingWeatherLeft == 30 and not shot[label] then
        shot[label] = true
        U.shot(game, ("%s/weather-%s.png"):format(out, label))
      end
      if scr.phase == "menu" then
        if t >= turns then return end
        t = t + 1
        U.tap(game, "a") U.wait(4) U.tap(game, "a") U.wait(4)
      elseif not a then
        U.tap(game, "a")
      end
      U.wait(1)
    end
  end

  local c0 = counts()
  play("start", 0)
  ok(scr.battle.weather == "rain", "the battle is in the rain (%s)", tostring(scr.battle.weather))
  if daily then
    ok(counts().played > c0.played, "the opening line played the rain's animation")
  end
  U.wait(30)
  local before = ex.weatherDrawn()
  U.wait(20)
  U.shot(game, out .. "/weather-menu-2d.png")
  ok(scr:bgMode() ~= "voxel", "on the flat screen (%s)", tostring(scr:bgMode()))
  ok(ex.weatherDrawn() > before, "the weather square is drawn at the menu")

  local c1 = counts()
  play("rain", 2)
  local c2 = counts()
  ok(c2.tagged - c1.tagged >= 2, "each turn's rain line is tagged (%d)", c2.tagged - c1.tagged)
  ok(c2.played - c1.played >= 2, "and plays Rain Dance (%d)", c2.played - c1.played)
  ok(c2.cut - c1.cut >= 2, "cut to a second (%d)", c2.cut - c1.cut)
  ok(scr:statusHUDVisible() == true, "the cards are up after it")

  local kinds = { "sun", "sandstorm" }
  if hail then kinds[#kinds + 1] = "hail" end
  for _, w in ipairs(kinds) do
    local cb = counts()
    scr.battle.weather, scr.battle.weatherTurns = w, 50
    play(w, 1)
    local ca = counts()
    ok(ca.played > cb.played and ca.cut > cb.cut, "%s: its line plays its animation, cut", w)
  end
  ok(rawget(scr, "anim") == nil or not rawget(scr, "anim").gleamingWeatherLeft, "no weather animation left running")
  finish()
end
