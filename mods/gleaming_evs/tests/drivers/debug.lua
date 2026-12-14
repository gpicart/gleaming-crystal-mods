-- Gleaming EVs PR 6 in the real game: Crystal from the player's own ROM,
-- with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_evs" \
--     tools/driver.sh mods/gleaming_evs/tests/drivers/debug.lua
--
-- Driven with the pad: the Mods page's EVs tab and its two rows; Party EVs,
-- Typhlosion's page, the Sp. Atk + Speed spread (its stats go up); the
-- party editor's row reads "EVs" and opens the same page; Clear; Fight a
-- yield, Defense tab, a level 2 Golem: after the battle Typhlosion has
-- Golem's 3 Defense EVs.  Screenshots in SHOT_DIR (evs-debug-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[evs-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[evs-debug] " .. verdict .. " -- shots in " .. out)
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
    for _, r in ipairs(page.rows or {}) do if r.label == label then return r.value end end
  end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_debug", "gleaming_evs" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.pokemon, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_evs

  local typh = Mon.new(data, "TYPHLOSION", 50)
  Mon.stampOT(save, typh)
  save.party = { typh }
  exports.set(typh, {}, nil, data)
  local before = { spa = typh.stats.specialAttack, spe = typh.stats.speed, atk = typh.stats.attack }

  local Debug = loader.exports.gleaming_debug.Debug
  ok(Debug.warp(game, "ROUTE_29"), "warped to Route 29")
  U.wait(60)
  local function openMenu()
    for _ = 1, 30 do
      if top() and top().items then break end
      tapWait("start", 10)
    end
    -- START remembers its cursor: DEBUG is the last row.
    toDebugRow()
    tapWait("a", 10)
    return top() and top().screenId == "GleamingDebugList"
  end
  if not ok(openMenu(), "the debug menu is open") then return finish() end

  goTo("Mods")
  tapWait("a", 10)
  local page = top()
  page = openCard(page, "EVs") or page
  ok(labels(page) == "Party EVs, Fight a yield", "the EVs rows (%s)", labels(page))
  shot("evs-debug-1-tab.png")

  -- Party EVs -> Typhlosion -> Sp. Atk + Speed.
  goTo("Party EVs")
  tapWait("a", 10)
  ok(top().title == "Party EVs", "the party (%s)", tostring(top().title))
  ok(top().rows[1] and top().rows[1].value == "0/510", "Typhlosion at 0/510 (%s)",
    tostring(top().rows[1] and top().rows[1].value))
  tapWait("a", 10)
  local monPage = top()
  ok(monPage.title == "Typhlosion EVs", "its page (%s)", tostring(monPage.title))
  goTo("Sp. Atk + Speed")
  tapWait("a", 10)
  ok(typh.statExp.specialAttack == 252 and typh.statExp.speed == 252 and typh.statExp.hp == 6,
    "the spread written (%d/%d/%d)", typh.statExp.specialAttack, typh.statExp.speed, typh.statExp.hp)
  ok(typh.stats.specialAttack > before.spa and typh.stats.speed > before.spe and typh.stats.attack == before.atk,
    "Sp. Atk %d->%d, Speed %d->%d, Attack stays %d", before.spa, typh.stats.specialAttack, before.spe, typh.stats.speed,
    typh.stats.attack)
  ok(rowValue(top(), "Total") == "510/510", "the total (%s)", tostring(rowValue(top(), "Total")))
  shot("evs-debug-2-mon.png")

  -- One stat by the number page: Defense 100 keeps Defense, Sp. Atk gives way.
  goTo("Defense")
  tapWait("a", 10)
  local num = top()
  if ok(num and num.value and num:value() == 0, "the number page at 0") then
    tapWait("right", 4) -- 52
    tapWait("right", 4) -- 104
    tapWait("down", 4)  -- 100
    ok(num:value() == 100, "set to 100 (%s)", tostring(num:value()))
    tapWait("a", 10)
  end
  ok(typh.statExp.defense == 100 and typh.statExp.specialAttack == 152,
    "Defense 100 kept, Sp. Atk cut to 152 (%d, %d)", typh.statExp.defense, typh.statExp.specialAttack)

  goTo("Clear")
  tapWait("a", 10)
  ok((typh.statExp.speed + typh.statExp.defense) == 0, "Clear")
  ok(typh.stats.speed == before.spe, "Speed back to %d (%d)", before.spe, typh.stats.speed)
  tapWait("b", 10)
  tapWait("b", 10)

  -- Fight a yield: Defense tab, Golem.
  goTo("Fight a yield")
  tapWait("a", 10)
  local fight = top()
  for _ = 1, 6 do
    if fight.tabs and fight.tabs[fight.tab] == "Def" then break end
    tapWait("select")
  end
  ok(goTo("Golem"), "Golem on the Defense tab")
  shot("evs-debug-3-fight.png")
  tapWait("a", 10)
  local screen
  for _ = 1, 900 do
    U.wait(1)
    local t = top()
    if t and t.battle then screen = t break end
  end
  if ok(screen ~= nil, "the battle is up") then
    local b = screen.battle
    ok(b.enemy and b.enemy.species == "GOLEM" and b.enemy.level == 2, "a level 2 Golem (%s %s)",
      tostring(b.enemy and b.enemy.species), tostring(b.enemy and b.enemy.level))
    for _ = 1, 3000 do
      if top() ~= screen then break end
      if screen.phase == "menu" then
        b.enemy.hp = 1
        tapWait("a", 6) -- FIGHT
        tapWait("a", 6) -- first move
      else
        tapWait("a", 2)
      end
    end
    U.wait(60)
  end
  ok(save.party[1] == typh or save.party[1].species == "TYPHLOSION", "the party is kept")
  local after = save.party[1].statExp
  ok(after.defense == 3, "Typhlosion earned Golem's 3 Defense EVs (%s)", tostring(after.defense))

  -- The party editor's row.
  for _ = 1, 20 do
    local t = top()
    if not t or t.screenId == "GleamingDebugList" or t.items then break end
    tapWait("b", 10)
  end
  print("[evs-debug] after the battle: " .. tostring(top() and (top().screenId or top().title)))
  if not (top() and top().screenId == "GleamingDebugList") then
    ok(openMenu(), "the debug menu again")
  end
  ok(goTo("Party"), "the Party row")
  tapWait("a", 10)
  tapWait("a", 10)
  local editor = top()
  ok(rowValue(editor, "EVs") == "3/510", "the editor's EVs row (%s; rows %s)", tostring(rowValue(editor, "EVs")),
    labels(editor))
  ok(rowValue(editor, "Stat exp") == nil, "no Stat exp row")
  goTo("EVs")
  shot("evs-debug-4-editor.png")
  tapWait("a", 10)
  ok(top().title == "Typhlosion EVs", "it opens the EVs page (%s)", tostring(top().title))
  finish()
end
