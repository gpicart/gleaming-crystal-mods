-- Gleaming Clock PR 4 in the real game: the debug menu's Clock tab, Crystal
-- from the player's own ROM, with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_clock" \
--     tools/driver.sh mods/gleaming_clock/tests/drivers/debug_tab.lua
--
-- With the pad: START, DEBUG, Mods, the Clock tab (DAY LENGTH, then the
-- mod's own rows).  Next part (10:00 -> 18:00), Next day (a new day, the
-- weekday moves), Dusk preview (17:45, the Dusk row shows its step).
-- With gleaming_agenda as an extra folder, the AGENDA's Clock row and GUIDE
-- entry too.  Screenshots in SHOT_DIR (clock-debug-*.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[clock-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[clock-debug] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end
  local function labels(page)
    local t = {}
    for i, r in ipairs(page and page.rows or {}) do t[i] = tostring(r.label) end
    return table.concat(t, ", ")
  end
  local function tapWait(btn, n)
    U.tap(game, btn)
    U.wait(n or 6)
  end
  -- The debug menu's Mods page is a card a mod: the pad to the card `name`,
  -- A, and the mod's page (nil when there is no such card).
  local function openCard(cards, name)
    if not (cards and cards.cards) then return nil end
    local want
    for i, c in ipairs(cards.cards) do if c.label == name then want = i end end
    if not want then return nil end
    for _ = 1, 60 do
      if cards.index == want then break end
      local row, wantRow = math.floor((cards.index - 1) / 2), math.floor((want - 1) / 2)
      tapWait(row < wantRow and "down" or row > wantRow and "up" or cards.index < want and "right" or "left", 2)
    end
    tapWait("a", 10)
    local page = game.stack:top()
    return page ~= cards and page.title == name and page or nil
  end
  -- START's cursor to DEBUG, its last row: up wraps there on the plain
  -- list; on Gleaming Menus' phone grid it steps right, else down.
  local function toDebugRow()
    local menu = game.stack:top()
    if not (menu and menu.items) then return end
    if not menu.list then return tapWait("up", 8) end
    for _ = 1, 20 do
      if menu.list.index == #menu.items then return end
      local was = menu.list.index
      tapWait("right", 4)
      if menu.list.index == was then tapWait("down", 4) end
    end
  end
  local function shot(name) ok(U.shot(game, out .. "/" .. name), "shot %s", name) end
  local function goTo(label)
    -- Back from a mod's page on the Mods page's cards: B to the root first.
    if top() and top().cards then tapWait("b", 10) end
    local page = top()
    local want
    for i, r in ipairs(page.rows or {}) do if r.label == label then want = i end end
    if not want then return false end
    for _ = 1, 400 do
      if page.index == want then return true end
      if page.index < want then tapWait("down", 1) else tapWait("up", 1) end
    end
    return page.index == want
  end
  local function press(label)
    if not ok(goTo(label), "row %s", label) then return false end
    tapWait("a", 10)
    return true
  end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_debug", "gleaming_clock" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s%s)", id, tostring(entry and entry.state),
      entry and entry.error and (": " .. tostring(entry.error)) or "")
  end
  local world, save = game.world, game.save
  if not ok(world and world.map and save, "the Crystal world booted") then return finish() end
  local clock = loader.exports.gleaming_clock
  local Debug = loader.exports.gleaming_debug.Debug
  ok(Debug.warp(game, "ROUTE_29"), "warped to Route 29")
  U.wait(60)
  clock.GameClock.setTime(save, 10, 0)

  local function openTab()
    for _ = 1, 30 do
      if top() and top().items then break end
      tapWait("start", 10)
    end
    toDebugRow()
    tapWait("a", 10)
    if not (top() and top().screenId == "GleamingDebugList") then return nil end
    goTo("Mods")
    tapWait("a", 10)
    local page = top()
    return openCard(page, "Clock")
  end

  local page = openTab()
  if not ok(page ~= nil, "the Clock tab is open") then return finish() end
  ok(labels(page):find("DAY LENGTH", 1, true) ~= nil, "the mod's option first (%s)", labels(page))
  ok(labels(page):find("Now, Dusk, Set the hour, Next hour, Next part, Next day, Dusk preview", 1, true) ~= nil,
    "then its own rows")
  shot("clock-debug-1-tab.png")

  press("Next part")
  ok(clock.hour() == 18 and clock.minute() == 0, "Next part: 10:00 -> 18:00 (%d:%02d)", clock.hour(), clock.minute())

  local day, weekday = clock.day(), clock.weekday()
  press("Next day")
  ok(clock.day() == day + 1 and clock.hour() == 0, "Next day: day %d -> %d at %d:00", day, clock.day(), clock.hour())
  ok(clock.weekday() == (weekday + 1) % 7, "and the weekday moved (%d -> %d)", weekday, clock.weekday())

  press("Dusk preview")
  ok(clock.hour() == 17 and clock.minute() == 45, "Dusk preview: 17:45 (%d:%02d)", clock.hour(), clock.minute())
  for _ = 1, 12 do
    if top() == nil then break end
    tapWait("b", 8)
  end
  U.wait(30)
  ok(world.gleamingDuskStep ~= nil, "the dusk's step is on (%s)", tostring(world.gleamingDuskStep))
  page = openTab()
  shot("clock-debug-2-dusk.png")
  local now
  for _, r in ipairs(page and page.rows or {}) do if r.label == "Dusk" then now = r end end
  local nowText = now and (type(now.value) == "function" and now.value({ game = game }) or now.value)
  ok(tostring(nowText):find("step", 1, true) ~= nil, "the Dusk row shows the step (%s)", tostring(nowText))

  -- With Gleaming Agenda installed beside it (an extra mod folder), the
  -- clock's row on Today and its GUIDE entry.
  local agenda = loader.exports.gleaming_agenda
  if agenda and agenda.rows then
    local row
    for _, r in ipairs(agenda.rows("today") or {}) do
      if r.from == "gleaming_clock.clock" then row = r end
    end
    ok(row ~= nil, "the AGENDA's Today has the Clock row (%s)", tostring(row and row.detail))
    local entry
    for _, g in ipairs(agenda.guide() or {}) do
      if g.id == "gleaming_clock.guide" then entry = g end
    end
    ok(entry ~= nil, "and the GUIDE has \"The clock\"")
  else
    print("[clock-debug] (gleaming_agenda not installed: its rows not checked)")
  end
  finish()
end
