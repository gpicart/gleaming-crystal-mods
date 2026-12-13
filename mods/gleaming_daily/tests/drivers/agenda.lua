-- Gleaming Daily PR 9 in the real game: the day's events in the AGENDA and
-- the Daily tab of the debug menu.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_ui gleaming_pokegear gleaming_agenda gleaming_debug gleaming_daily" \
--     tools/driver.sh mods/gleaming_daily/tests/drivers/agenda.lua
--
-- With two badges and four routes walked: the AGENDA's Today page has the
-- weather, the alpha, the wanderer, the missions and the gift; the map has
-- their marks, the GUIDE the mod's eight entries, the news its weather
-- lines; the You page shows no best before Red; the debug menu has the
-- Daily tab after the eight ON/OFF rows, and its rows read and change the
-- day. Shot of the AGENDA card in SHOT_DIR (daily-agenda.png).
local U = require("tests.drivers.util")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  os.execute(("mkdir -p %q"):format(out))
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[daily-agenda] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[daily-agenda] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed"))
      .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local ex = loader.exports.gleaming_daily
  local a = loader.exports.gleaming_agenda
  local dbg = loader.exports.gleaming_debug
  if not ok(ex and a and dbg, "daily, agenda and debug are installed") then return finish() end
  local world = game.world

  local function settle()
    U.wait(30)
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.tap(game, "b")
      U.wait(2)
    end
    U.wait(20)
  end
  for _, n in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
    world:setEngineFlag(EngineFlags.id(n), true)
  end
  game.save.player.badges = { ZEPHYR = true, HIVE = true }
  for _, map in ipairs({ "ROUTE_29", "ROUTE_30", "ROUTE_31", "ROUTE_32" }) do
    world:warpToMapId(map, 6, 6, "down")
    settle()
  end
  world:warpToMapId("CHERRYGROVE_CITY", 10, 10, "down")
  settle()

  local function titles(rows)
    local t = {}
    for i, r in ipairs(rows or {}) do t[i] = r.title end
    return t
  end
  local function has(list, want)
    for _, v in ipairs(list) do if v == want then return true end end
    return false
  end

  -- The AGENDA's pages.
  local today = titles(a.rows("today"))
  print("[daily-agenda] today: " .. table.concat(today, ", "))
  ok(has(today, "Rain") or has(today, "Sunlight"), "the weather on Today")
  ok(has(today, "Alpha") == (ex.alpha() ~= nil), "the alpha on Today when one waits")
  ok(ex.wanderer() ~= nil and has(today, "Wanderer"), "two badges: the wanderer on Today")
  local stars = 0
  for _, r in ipairs(a.rows("today")) do if r.icon == "star" then stars = stars + 1 end end
  ok(stars == 3, "the three missions with a Pokegear (%d)", stars)
  ok(has(today, "Mystery Gift"), "the gift on Today")
  ok(not has(today, "Market"), "no market before the Radio Tower")
  ok(not has(today, "Challenger"), "no challenger before Red")
  ok(not has(titles(a.rows("you")), "Challenger best"), "no best streak before Red")

  local marks, icons = a.marks(), {}
  for _, m in ipairs(marks) do icons[m.icon] = (icons[m.icon] or 0) + 1 end
  ok((icons.rain or 0) + (icons.sun or 0) == 3, "three weather marks on the map")
  ok(icons.wanderer == 1, "the wanderer's mark")
  local guide = {}
  for _, g in ipairs(a.guide()) do guide[g.title] = true end
  local n = 0
  for _, g in ipairs(ex.Agenda and ex.Agenda.GUIDE or {}) do if guide[g[1]] then n = n + 1 end end
  ok(n == 8, "the eight GUIDE entries (%d)", n)
  local news = a.news()
  ok(#news >= 3, "the weather in the news (%d lines)", #news)

  -- The AGENDA card in the Pokegear (Gleaming Pokegear's dock).
  game:openStartMenuItem("pokegear")
  local gear
  for _ = 1, 180 do
    local top = game.stack:top()
    if top and top.screenId == "Gen2Pokegear" then gear = top break end
    U.wait(1)
  end
  if ok(gear ~= nil, "the Pokegear opened") then
    U.wait(20)
    for _ = 1, 3 do U.tap(game, "right") U.wait(6) end
    U.tap(game, "a")
    U.wait(20)
    U.still(game, out .. "/daily-agenda.png")
    for _ = 1, 6 do U.tap(game, "b") U.wait(8) end
  end
  settle()

  -- The debug menu's Daily tab.
  local D = dbg.Debug
  ok(D.pages.gleaming_daily ~= nil, "the Daily tab is added")
  local rows = D.modRows(game, "gleaming_daily", nil)
  local byLabel = {}
  for _, r in ipairs(rows) do byLabel[r.label] = r end
  local function value(label)
    local r = byLabel[label]
    if not r then return nil end
    return type(r.value) == "function" and r.value({ game = game }) or r.value
  end
  ok(#rows >= 8 + 13, "the eight ON/OFF rows, then the tab's own (%d)", #rows)
  ok(value("Day") == tostring(ex.today()), "Day reads today's number (%s)", tostring(value("Day")))
  ok(value("Red beaten") == "no", "Red not beaten")
  local list = { say = function() end, close = function() end }
  byLabel["Red beaten"].action(list)
  ok(ex.redBeaten(), "A on Red beaten sets it")
  ok(ex.challenger() ~= nil, "the challenger waits now")
  local you = titles(a.rows("you"))
  ok(has(you, "Challenger best"), "the best streak on You after Red")
  byLabel["Streak +5"].action(list)
  ok(ex.challengerRecord().streak == 5, "Streak +5: %d", ex.challengerRecord().streak or -1)
  byLabel.Missions.action(list)
  local m, done = ex.missions(), 0
  for _, row in ipairs(m.rows) do if ex.missionProgress(row) >= row.n then done = done + 1 end end
  ok(done == 3, "Missions: all three done (%d)", done)
  local w = ex.wanderer()
  byLabel.Wanderer.action(list)
  settle()
  ok(world.map.id == w.map and world.player.cellX == w.x and world.player.cellY == w.y + 1,
    "A on Wanderer goes to %s next to the trainer (%s %d,%d)", w.map, world.map.id,
    world.player.cellX, world.player.cellY)
  finish()
end
