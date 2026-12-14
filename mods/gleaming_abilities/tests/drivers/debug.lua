-- Gleaming Abilities pull request 10 in the real game: the debug menu's
-- rows, with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_abilities" \
--     tools/driver.sh mods/gleaming_abilities/tests/drivers/debug.lua
--
-- Driven with the pad: the Mods page's Abilities tab and its three rows;
-- Lead's ability on a Scyther: its three slots, Steadfast (hidden) picked
-- and written; the party editor's Pokemon page has "Ability" after "Shiny"
-- and opens the same slots; Fight an ability, N-Z tab, Static: a wild
-- Pikachu at the lead's level with Static.  Screenshots in SHOT_DIR
-- (abilities-debug-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[abilities-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[abilities-debug] " .. verdict .. " -- shots in " .. out)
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
    for _ = 1, 300 do
      if page.index == want then return true end
      if page.index < want then tapWait("down", 2) else tapWait("up", 2) end
    end
    return page.index == want
  end
  local function rowValue(page, label)
    for _, r in ipairs(page.rows or {}) do
      if r.label == label then
        local v = r.value
        if type(v) == "function" then v = v({ game = game }) end
        return v
      end
    end
  end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_debug", "gleaming_abilities" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.pokemon, "the Crystal world booted") then return finish() end
  local A = loader.exports.gleaming_abilities
  ok(A.debugTab == true, "the Abilities tab is registered")

  local scyther = Mon.new(data, "SCYTHER", 30)
  Mon.stampOT(save, scyther)
  scyther.abilitySlot = 1
  save.party = { scyther }

  local Debug = loader.exports.gleaming_debug.Debug
  ok(Debug.warp(game, "ROUTE_29"), "warped to Route 29")
  U.wait(60)
  local function openMenu()
    for _ = 1, 30 do
      if top() and top().items then break end
      tapWait("start", 10)
    end
    toDebugRow()
    tapWait("a", 10)
    return top() and top().screenId == "GleamingDebugList"
  end
  if not ok(openMenu(), "the debug menu is open") then return finish() end

  goTo("Mods")
  tapWait("a", 10)
  local page = top()
  page = openCard(page, "Abilities") or page
  ok(page.title == "Abilities", "the Abilities tab")
  ok(labels(page):find("Lead's ability, Fight an ability, Coded", 1, true) ~= nil, "its rows (%s)", labels(page))
  ok(tostring(rowValue(page, "Lead's ability")) == "Swarm", "the lead's ability (%s)",
    tostring(rowValue(page, "Lead's ability")))
  shot("abilities-debug-1-tab.png")

  -- Lead's ability: the three slots, the hidden one picked.
  goTo("Lead's ability")
  tapWait("a", 10)
  local slots = top()
  ok(slots.title == "Ability" and labels(slots) == "Swarm, Technician, Steadfast", "Scyther's slots (%s)",
    labels(slots))
  shot("abilities-debug-2-slots.png")
  goTo("Steadfast")
  tapWait("a", 10)
  ok(scyther.abilitySlot == 3, "the hidden slot written (%s)", tostring(scyther.abilitySlot))
  ok(A.of(scyther) == "STEADFAST", "Steadfast (%s)", tostring(A.of(scyther)))
  ok(top() == page, "back on the tab")
  tapWait("b", 10)

  -- The party editor's row.
  ok(goTo("Party"), "the Party row")
  tapWait("a", 10)
  tapWait("a", 10)
  local editor = top()
  local l = labels(editor)
  ok(l:find("Shiny, Ability", 1, true) ~= nil, "Ability after Shiny (%s)", l)
  ok(rowValue(editor, "Ability") == "Steadfast (H)", "its value (%s)", tostring(rowValue(editor, "Ability")))
  goTo("Ability")
  shot("abilities-debug-3-editor.png")
  tapWait("a", 10)
  ok(top().title == "Ability", "it opens the slots (%s)", tostring(top().title))
  goTo("Technician")
  tapWait("a", 10)
  ok(scyther.abilitySlot == 2, "slot 2 written from the editor (%s)", tostring(scyther.abilitySlot))
  for _ = 1, 4 do
    if labels(top()):find("Mods", 1, true) then break end
    tapWait("b", 10)
  end

  -- Fight an ability: N-Z, Static.
  ok(goTo("Mods"), "the Mods row again")
  tapWait("a", 10)
  page = openCard(top(), "Abilities")
  ok(page ~= nil, "the Abilities card again")
  goTo("Fight an ability")
  tapWait("a", 10)
  local fight = top()
  ok(fight.title == "Fight an ability", "the list (%s)", tostring(fight.title))
  for _ = 1, 4 do
    if fight.tabs and fight.tabs[fight.tab] == "N-Z" then break end
    tapWait("select")
  end
  ok(goTo("Static"), "Static on the N-Z tab")
  shot("abilities-debug-4-fight.png")
  tapWait("a", 10)
  local screen
  for _ = 1, 900 do
    U.wait(1)
    local t = top()
    if t and t.battle then screen = t break end
  end
  if ok(screen ~= nil, "the battle is up") then
    local b = screen.battle
    ok(b.enemy and b.enemy.species == "PIKACHU" and b.enemy.level == 30, "a level 30 Pikachu (%s %s)",
      tostring(b.enemy and b.enemy.species), tostring(b.enemy and b.enemy.level))
    ok(A.of(b.enemy) == "STATIC", "with Static (%s)", tostring(A.of(b.enemy)))
  end
  finish()
end
