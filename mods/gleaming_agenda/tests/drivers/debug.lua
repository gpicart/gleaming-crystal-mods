-- Gleaming Agenda PR 7 in the real game: the Agenda tab of gleaming_debug.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_agenda gleaming_debug gleaming_rivals \
--     gleaming_rematch" tools/driver.sh mods/gleaming_agenda/tests/drivers/debug.lua
--
-- Checks: the tab's rows by the pad; with Kris's number and Red beaten,
-- the Calls list shows the leaders' call due; A on it rings it from the
-- menu (Kris's call runs, then it is told); "Calls again" clears it.
-- Screenshots in SHOT_DIR (agenda-debug-*.png).
local U = require("tests.drivers.util")
local Phone = require("src.core.gen2.Phone")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[agenda-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[agenda-debug] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end
  local function labels(page)
    local t = {}
    for i, r in ipairs(page and page.rows or {}) do t[i] = tostring(r.label) end
    return table.concat(t, ", ")
  end
  local function values(page)
    local t = {}
    for i, r in ipairs(page and page.rows or {}) do t[i] = tostring(r.value) end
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
    for _ = 1, 300 do
      if page.index == want then return true end
      if page.index < want then tapWait("down", 2) else tapWait("up", 2) end
    end
    return page.index == want
  end
  local function openTab()
    -- Crystal's START menu keeps its cursor: from the top, up is the last row.
    require("src.ui.gen2.StartMenu").lastIndex = 1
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
    page = openCard(page, "Agenda") or page
    return page
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local ex, rivals = loader.exports.gleaming_agenda, loader.exports.gleaming_rivals
    if not ok(ex and rivals and loader.exports.gleaming_debug, "the mods loaded") then return finish() end
    local world = game.world
    ok(Phone.addContact(game.save, rivals.Kris.PHONE_INDEX) ~= false, "Kris's number held")
    loader.exports.gleaming_rematch.setRedBeaten(true)
    ok(loader.exports.gleaming_debug.Debug.warp(game, "VIOLET_CITY"), "warped to Violet City")
    U.wait(60)

    local page = openTab()
    if not ok(page and page.title == "Agenda", "the Agenda tab is open") then return finish() end
    ok(labels(page):find("Today, Rows, Guide, News, Caller, Calls, Calls again", 1, true) ~= nil,
      "the rows (%s)", labels(page))
    print("[agenda-debug] values: " .. values(page))
    goTo("Calls")
    U.wait(10)
    shot("agenda-debug-1-tab.png")
    tapWait("a", 10)
    local list = top()
    ok(list.title == "Calls" and #(list.rows or {}) >= 1, "the Calls list (%s)", labels(list))
    print("[agenda-debug] calls: " .. values(list))
    goTo("gleaming_rematch.call")
    ok(list.rows[list.index] and list.rows[list.index].value == "due", "the leaders' call is due")
    U.wait(10)
    shot("agenda-debug-2-calls.png")
    tapWait("a", 20)
    local rang = false
    for _ = 1, 200 do
      if world:scriptRunning() then rang = true break end
      U.wait(2)
    end
    ok(rang, "A rings it")
    U.wait(200)
    shot("agenda-debug-3-ring.png")
    for _ = 1, 400 do
      if not world:scriptRunning() then break end
      tapWait("a", 10)
    end
    ok(not world:scriptRunning(), "the call is over")
    ok((loader.modSave.gleaming_agenda.told or {})["gleaming_rematch.call"], "told")
    openTab()
    goTo("Calls again")
    tapWait("a", 10)
    ok(not (loader.modSave.gleaming_agenda.told or {})["gleaming_rematch.call"], "Calls again: not told")
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[agenda-debug] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
