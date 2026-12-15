-- Gleaming Comforts PR 8 in the real game: the debug menu's Comforts tab,
-- Crystal from the player's own ROM, with gleaming_debug installed beside
-- the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_comforts" \
--     tools/driver.sh mods/gleaming_comforts/tests/drivers/debug_tab.lua
--
-- With the pad: START, DEBUG, Mods, the Comforts tab (the mod's rows, then
-- its own).  Repel: 1 step left (one step later REPEL AGAIN asks), Autosave
-- now (AUTOSAVE writes), Fill the party (six), Gift a Pokemon (Eevee to the
-- PC with the party full), Give the HMs (the machines in the bag), then
-- Fight a boss: Falkner beats a one-HP Chikorita and, with RETRY BOSSES on,
-- asks "Try again?".  Screenshots in SHOT_DIR (comforts-debug-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")

return function(game)
  -- Gleaming Debug is for Crystal only: on Gold and Silver there is nothing
  -- to check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[comforts-debug] SKIP Gleaming Debug is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[comforts-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local texts = {}
  local newBox = TextBox.new
  TextBox.new = function(g, text, ...)
    texts[#texts + 1] = tostring(text)
    return newBox(g, text, ...)
  end
  local function seen(n, pattern)
    for i = n + 1, #texts do
      if texts[i]:gsub("\n", " "):find(pattern, 1, true) then return true end
    end
    return false
  end
  local function finish()
    TextBox.new = newBox
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[comforts-debug] " .. verdict .. " -- shots in " .. out)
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
  for _, id in ipairs({ "gleaming_debug", "gleaming_comforts" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s%s)", id, tostring(entry and entry.state),
      entry and entry.error and (": " .. tostring(entry.error)) or "")
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local function setOption(key, value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end
  local exports = loader.exports.gleaming_comforts
  local function newMon(species, level)
    local mon = Mon.new(data, species, level)
    Mon.stampOT(save, mon)
    return mon
  end

  save.party = { newMon("TYPHLOSION", 50) }
  save.inventory = save.inventory or {}
  for _, id in ipairs({ "REPEL", "SUPER_REPEL", "MAX_REPEL", "HM_CUT", "HM_SURF" }) do save.inventory[id] = nil end
  save.repelSteps = 0
  setOption("repelAgain", true)
  setOption("autosave", true)
  local Debug = loader.exports.gleaming_debug.Debug
  ok(Debug.warp(game, "ROUTE_29"), "warped to Route 29")
  U.wait(60)

  local function openTab()
    for _ = 1, 30 do
      if top() and top().items then break end
      tapWait("start", 10)
    end
    toDebugRow()
    tapWait("a", 10)
    if not (top() and top().screenId == "GleamingDebugList") then return false end
    goTo("Mods")
    tapWait("a", 10)
    local page = top()
    return openCard(page, "Comforts")
  end
  local function closeAll()
    for _ = 1, 12 do
      if top() == nil then break end
      tapWait("b", 8)
    end
    U.wait(20)
  end

  local page = openTab()
  if not ok(page ~= nil, "the Comforts tab is open") then return finish() end
  ok(labels(page):find("REPEL AGAIN", 1, true) ~= nil, "the mod's rows first")
  ok(labels(page):find("Repel: 1 step left, Autosave now, Fight a boss, Fill the party, Gift a Pokemon, "
    .. "Give the HMs, Next ball critical, Tree Mallet, Trade items, Kadabra a level short, "
    .. "Last item, Nurse list", 1, true) ~= nil, "then its own (%s)", labels(page))
  shot("comforts-debug-1-tab.png")

  -- Repel: 1 step left, then one step on the map.
  press("Repel: 1 step left")
  ok(save.repelSteps == 1 and (save.inventory.REPEL or 0) == 1, "Repel: 1 step left (steps %s, Repels %s)",
    tostring(save.repelSteps), tostring(save.inventory.REPEL))

  -- Autosave now.
  local before = exports.autosave.writes or 0
  press("Autosave now")
  ok((exports.autosave.writes or 0) == before + 1, "Autosave now wrote one (%d -> %d)", before,
    exports.autosave.writes or 0)

  -- Fill the party, then a gift with it full.
  press("Fill the party")
  ok(#save.party == 6, "Fill the party: six (%d)", #save.party)
  if exports.GiftsToPc then
    setOption("giftsToPc", true)
    save.currentBox = 1
    save.boxes = save.boxes or {}
    save.boxes[1] = {}
    press("Gift a Pokemon")
    local boxed = save.boxes[1][1]
    ok(#save.party == 6, "the gift left the party at six")
    ok(boxed ~= nil and boxed.species == "EEVEE", "and Eevee went to the PC's box")
  else
    print("[comforts-debug] (GIFTS TO PC not in this build: the gift not checked)")
  end

  press("Give the HMs")
  ok((save.inventory.HM_CUT or 0) == 1 and (save.inventory.HM_SURF or 0) == 1, "Give the HMs: the machines in the bag")
  U.wait(10)
  shot("comforts-debug-2-rows.png")

  -- The bosses' list.
  press("Fight a boss")
  ok(top().title == "Fight a boss", "the bosses' list (%s)", tostring(top().title))
  shot("comforts-debug-3-bosses.png")
  tapWait("b", 10)

  -- One step with the Repel's last: REPEL AGAIN asks.
  closeAll()
  local n = #texts
  local p = game.world.player
  local startX = p.cellX
  for _, dir in ipairs({ "left", "right", "up", "down" }) do
    U.hold(game, dir, 20)
    U.wait(40)
    if game.world.player.cellX ~= startX or seen(n, "Use another") then break end
  end
  for _ = 1, 30 do
    if seen(n, "Use another") then break end
    tapWait("a", 20)  -- Crystal's "wore off." first, then the question
  end
  ok(seen(n, "Use another"), "one step later REPEL AGAIN asks (steps %s, moved %d -> %d, top %s)",
    tostring(save.repelSteps), startX, game.world.player.cellX, tostring(top() and (top().screenId or "box")))
  shot("comforts-debug-repel.png")
  for _ = 1, 20 do
    if top() == nil then break end
    tapWait("b", 10)
  end
  U.wait(30)

  -- Fight a boss: lose to Falkner with RETRY BOSSES on.
  if exports.Retry then
    setOption("retryBosses", true)
    local lead = newMon("CHIKORITA", 5)
    lead.hp = 1
    save.party = { lead }
    U.wait(30)
    page = openTab()
    if ok(page ~= nil, "the tab again") and press("Fight a boss") then
      ok(goTo("Falkner"), "Falkner in the list")
      n = #texts
      tapWait("a", 10)
      for _ = 1, 600 do
        if seen(n, "Try again?") then break end
        U.tap(game, "a")
        U.wait(15)
      end
      ok(seen(n, "Try again?"), "lost to Falkner: \"Try again?\"")
      U.wait(60)
      shot("comforts-debug-4-retry.png")
      tapWait("a", 30)  -- YES
      tapWait("a", 30)
      for _ = 1, 40 do
        if top() == nil and not game.world.battleActive then break end
        tapWait("b", 10)
      end
      U.wait(60)
      ok(game.phase == "play" and game.world and game.world.map and top() == nil,
        "YES puts the game back on the map (%s)", tostring(game.world and game.world.map and game.world.map.id))
      shot("comforts-debug-5-back.png")
    end
  else
    print("[comforts-debug] (RETRY BOSSES not in this build: boss loss not checked)")
  end
  finish()
end
