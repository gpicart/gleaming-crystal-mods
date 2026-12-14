-- Gleaming AI PR 5 in the real game: Crystal from the player's own ROM,
-- with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ai gleaming_debug" \
--     tools/driver.sh mods/gleaming_ai/tests/drivers/debug.lua
--
-- Checks, driven with the pad: the Mods page's AI tab with the TRAINER AI
-- option and three rows; Fight a boss starts Falkner's battle, played with
-- the pad to the end (his first Pokemon falls, the second comes in after the
-- faint); Last battle then lists his decisions, the replacement among
-- them; What it did shows counters.  Screenshots in SHOT_DIR
-- (ai-debug-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[ai-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[ai-debug] " .. verdict .. " -- shots in " .. out)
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
    -- The start menu remembers its cursor: from the top, up is the last
    -- row (the debug menu's).
    require("src.ui.gen2.StartMenu").lastIndex = 1
    for _ = 1, 30 do
      if top() and top().items then break end
      tapWait("start", 10)
    end
    toDebugRow()
    tapWait("a", 10)
    if not ok(top() and top().screenId == "GleamingDebugList", "the debug menu is open") then return nil end
    goTo("Mods")
    tapWait("a", 10)
    local page = top()
    page = openCard(page, "AI") or page
    return page
  end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_debug", "gleaming_ai" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.trainers, "the Crystal world booted") then return finish() end
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_ai = loader.modOptions.gleaming_ai or {}
  loader.modOptions.gleaming_ai.trainerAi = "sharp"

  save.party = { Mon.new(data, "QUILAVA", 20), Mon.new(data, "GEODUDE", 20) }
  for _, mon in ipairs(save.party) do Mon.stampOT(save, mon) end

  local Debug = loader.exports.gleaming_debug.Debug
  ok(Debug.warp(game, "ROUTE_29"), "warped to Route 29")
  U.wait(60)
  local page = openTab()
  if not page then return finish() end
  ok(labels(page) == "TRAINER AI, Last battle, What it did, Fight a boss", "the AI rows (%s)", labels(page))
  print("[ai-debug] values: " .. values(page))
  goTo("Fight a boss")
  shot("ai-debug-1-tab.png")
  tapWait("a", 10)
  ok(top().title == "Fight a boss", "the bosses (%s)", tostring(top().title))
  print("[ai-debug] bosses: " .. labels(top()))
  ok(goTo("Falkner"), "Falkner is listed")
  shot("ai-debug-2-bosses.png")
  tapWait("a", 10)

  local screen
  for _ = 1, 900 do
    U.wait(1)
    local t = top()
    if t and t.battle then screen = t break end
  end
  if not ok(screen ~= nil, "Falkner's battle is up") then return finish() end
  local b = screen.battle
  -- A on FIGHT and the first move; B on every question (no shift, no
  -- nickname, no new move) and to page the text.
  for _ = 1, 4000 do
    if top() ~= screen then break end
    local phase = screen.phase
    tapWait((phase == "menu" or phase == "moves") and "a" or "b", 2)
  end
  ok(b.over, "the battle ended (%s)", tostring(b.outcome))
  U.wait(60)

  local log = loader.exports.gleaming_ai.log()
  local sent, moves = 0, 0
  for _, e in ipairs(log) do
    if e.kind == "sent" then sent = sent + 1 end
    if e.kind == "move" then moves = moves + 1 end
    print(("[ai-debug] T%d %s %s %s: %s"):format(e.turn or 0, e.kind, tostring(e.species),
      tostring(e.move or e.into or e.item or ""), table.concat(e.why or {}, ", ")))
  end
  ok(moves > 0, "the log has Falkner's moves (%d)", moves)
  ok(sent == 1, "and his replacement after the faint (%d)", sent)

  page = openTab()
  if not page then return finish() end
  goTo("Last battle")
  tapWait("a", 10)
  ok(top().title == "Last battle", "Last battle opens (%s)", tostring(top().title))
  ok(#(top().rows or {}) == #log, "a row per decision (%d of %d)", #(top().rows or {}), #log)
  print("[ai-debug] last battle: " .. labels(top()) .. " / " .. values(top()))
  shot("ai-debug-3-last-battle.png")
  tapWait("b", 10)
  goTo("What it did")
  tapWait("a", 10)
  ok(top().title == "What it did", "What it did opens")
  local any = #(top().rows or {})
  for _ = 1, 3 do
    tapWait("select")
    any = any + #(top().rows or {})
  end
  ok(any > 0, "with counters (%d rows over the tabs)", any)
  shot("ai-debug-4-counts.png")
  finish()
end
