-- Gleaming Pokegear PR 5 in the real game: the debug menu's Pokegear tab,
-- with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_ui gleaming_pokegear" \
--     tools/driver.sh mods/gleaming_pokegear/tests/drivers/debug.lua
--
-- With the pad: START, DEBUG, Mods, the Pokegear tab.  All cards (the four
-- flags and EXPN), Every number (more than ten held, with PHONE BOOK NO
-- LIMIT), Offers waiting (Joey ready for a rematch), Station (Off, then the
-- song of Chill Channel; A plays another), Pokegear (this mod's home over
-- the menu; B closes it).  Shots in SHOT_DIR (pokegear-debug-*.png).
local U = require("tests.drivers.util")
local EngineFlags = require("src.core.gen2.EngineFlags")
local Phone = require("src.core.gen2.Phone")

return function(game)
  -- Gleaming Debug is for Crystal only: on Gold and Silver there is nothing to
  -- check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[pokegear-debug] SKIP Gleaming Debug is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[pokegear-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[pokegear-debug] " .. verdict .. " -- shots in " .. out)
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
  local function shot(name) ok(U.shot(game, out .. "/" .. name), "shot %s", name) end
  local function goTo(label)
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
    tapWait("a", 20)
    return true
  end
  local function flag(name) return game.world:engineFlag(EngineFlags.id(name)) == true end

  local run = function()
    U.wait(60)
    local loader = game.mods
    for _, id in ipairs({ "gleaming_debug", "gleaming_pokegear" }) do
      local entry = loader and loader.mods and loader.mods[id]
      ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
    end
    local exports = loader.exports.gleaming_pokegear
    local Debug = loader.exports.gleaming_debug.Debug
    ok(Debug.warp(game, "GOLDENROD_CITY"), "warped to Goldenrod")
    U.wait(60)

    local page
    for _ = 1, 30 do
      if top() and top().items then break end
      tapWait("start", 10)
    end
    local menu = top()
    for _ = 1, 12 do
      if not (menu and menu.list and menu.items) or menu.list.index == #menu.items then break end
      tapWait("down", 4)
    end
    tapWait("a", 10)
    if ok(top() and top().screenId == "GleamingDebugList", "the debug menu") then
      goTo("Mods")
      tapWait("a", 10)
      local p = top()
      for _ = 1, 20 do
        if p.tabs and p.tabs[p.tab] == "Pokegear" then page = p break end
        tapWait("select")
      end
    end
    if not ok(page ~= nil, "the Pokegear tab is open") then return finish() end
    ok(labels(page):find("Pokegear, All cards, Every number, Offers waiting, Station", 1, true) ~= nil,
      "the rows: %s", labels(page))
    shot("pokegear-debug-1-tab.png")

    if press("All cards") then
      ok(flag("ENGINE_POKEGEAR") and flag("ENGINE_MAP_CARD") and flag("ENGINE_PHONE_CARD")
        and flag("ENGINE_RADIO_CARD") and flag("ENGINE_EXPN_CARD"), "the four cards and EXPN")
    end
    if press("Every number") then
      local held = 0
      for _, id in ipairs(Phone.state(game.save).list) do if id ~= 0 then held = held + 1 end end
      ok(held > 10, "more than ten numbers held (%d)", held)
    end
    if press("Offers waiting") then
      ok(flag("ENGINE_JOEY_READY_FOR_REMATCH") and flag("ENGINE_BEVERLY_HAS_NUGGET"), "rematches and gifts set")
    end
    local Stations = exports.Stations
    goTo("Station")
    local v = page.rows[page.index].value
    if type(v) == "function" then v = v() end
    ok(v == "Off", "Station: Off (%s)", tostring(v))
    Stations.tune("chill", game.data)
    local song = Stations.current().song
    tapWait("a", 10)
    ok(Stations.current() and Stations.current().song ~= song, "A: the next song (%s)",
      tostring(Stations.current() and Stations.current().title))
    Stations.stop(true)
    local before = exports.drawn().home
    if press("Pokegear") then
      U.wait(20)
      ok(top() ~= page and top().screenId == "Gen2Pokegear" and exports.drawn().home > before,
        "the Pokegear, this mod's home")
      shot("pokegear-debug-2-home.png")
      tapWait("b", 20)
      ok(top() == page, "B: back to the tab")
    end
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[pokegear-debug] FAIL " .. tostring(err))
    love.event.quit(1)
  end
end
