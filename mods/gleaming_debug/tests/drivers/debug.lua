-- Gleaming Debug in the real game (plan, PR 1): Crystal from the player's
-- own ROM, the mods loaded by gen1recomp's loader, the menu opened from
-- START with the pad.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_debug/tests/drivers/debug.lua
--
-- Checks: the mod loaded; DEBUG is the last row of START and opens the
-- menu; the root's rows; the warp's page and its tabs; a warp lands the
-- player on Goldenrod City with the menus closed; the heal heals; the
-- first change backed the save up (.pre-debug); the Mods page lists the
-- other mods' options and A changes them.  Screenshots of every page
-- (debug-*.png in SHOT_DIR).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Names = require("mods.gleaming_debug.src.Names")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[debug] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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
  -- Moves the cursor of the page on top to the row `label` with the pad.
  local function goTo(label)
    local page = top()
    local want
    for i, r in ipairs(page.rows or {}) do if r.label == label then want = i end end
    if not want then return false end
    for _ = 1, 300 do
      if page.index == want then return true end
      local far = math.abs(want - page.index) > 8
      if page.index < want then tapWait(far and "right" or "down", 2)
      else tapWait(far and "left" or "up", 2) end
    end
    return page.index == want
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_debug
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local exports = loader and loader.exports and loader.exports.gleaming_debug
  if not ok(exports and exports.addRow, "its exports answer") then return finish() end
  local world, data = game.world, game.data
  if not ok(world and world.map, "the Crystal world booted") then return finish() end

  -- A saved game, with no backup yet (the run's own identity).
  local Backup = require("mods.gleaming_debug.src.Backup")
  local saved = require("src.core.gen2.Save").save(game.save)
  local path, fs = Backup.slot(game.save)  -- the first save makes the slot
  ok(saved ~= false and path and fs.getInfo(path) ~= nil, "the game is saved (%s)", tostring(path))
  if path and fs.getInfo(path .. Backup.SUFFIX) then fs.remove(path .. Backup.SUFFIX) end
  local savedBody = path and fs.read(path)

  -- A hurt party of two.
  local a, b = Mon.new(data, "CYNDAQUIL", 12), Mon.new(data, "PIDGEY", 8)
  a.hp, b.hp = 3, 0
  game.save.party = { a, b }

  -- START, up wraps to the last row: DEBUG.
  for _ = 1, 30 do
    if top() and top().items then break end
    tapWait("start", 10)
  end
  local menu = top()
  if not ok(menu and menu.items, "START is open") then return finish() end
  local last = menu.items[#menu.items]
  ok(last and last.label == "DEBUG", "DEBUG is the last row of START (%s)", tostring(last and last.label))
  ok(U.shot(game, out .. "/debug-0-start.png"), "shot debug-0-start.png")
  -- Up wraps to DEBUG on the plain list; on a grid (Gleaming Menus' phone)
  -- the cursor steps right and down to the last tile.
  local function at() return menu.index or (menu.list and menu.list.index) end
  if menu.index then tapWait("up", 8) end
  for _ = 1, 20 do
    if at() == #menu.items then break end
    local was = at()
    tapWait("right", 8)
    if at() == was then tapWait("down", 8) end
  end
  ok(at() == #menu.items, "the cursor is on DEBUG (%s of %d)", tostring(at()), #menu.items)
  ok(U.shot(game, out .. "/debug-0-start-cursor.png"), "shot debug-0-start-cursor.png")
  tapWait("a", 10)
  local root = top()
  if not ok(root and root.screenId == "GleamingDebugList", "the debug menu is open") then return finish() end
  ok(labels(root) == "Warp to map, Party, Items, Money, Badges, Battle, Switches, Heal party, Mods",
    "the root's rows (%s)", labels(root))
  ok(U.shot(game, out .. "/debug-1-root.png"), "shot debug-1-root.png")

  -- The heal.
  goTo("Heal party")
  tapWait("a", 10)
  ok(a.hp == a.maxHp and b.hp == b.maxHp, "Heal party heals (%d/%d, %d/%d)", a.hp, a.maxHp, b.hp, b.maxHp)
  ok(root.note == "Party healed", "the footer says Party healed")
  ok(U.shot(game, out .. "/debug-2-healed.png"), "shot debug-2-healed.png")
  ok(path and fs.read(path .. Backup.SUFFIX) == savedBody, "the first change copied the save beside its slot (%s)",
    tostring(path) .. Backup.SUFFIX)

  -- The party: Cyndaquil's page, its level from the number page, a new
  -- move from the All tab.
  goTo("Party")
  tapWait("a", 10)
  ok(top().title == "Party" and top().rows[1].label == "Cyndaquil", "the party's page (%s)", labels(top()))
  ok(U.shot(game, out .. "/debug-8-party.png"), "shot debug-8-party.png")
  tapWait("a", 10)
  local monPage = top()
  ok(monPage.title == "Cyndaquil", "Cyndaquil's page")
  ok(U.shot(game, out .. "/debug-8-mon.png"), "shot debug-8-mon.png")
  goTo("Level")
  tapWait("a", 10)
  ok(U.shot(game, out .. "/debug-8-level.png"), "shot debug-8-level.png")
  tapWait("right") tapWait("right") tapWait("up")
  tapWait("a", 10)
  ok(a.level == 33 and a.hp == a.maxHp and top() == monPage, "Level 33 from its page (%d)", a.level)
  goTo("Move 1")
  tapWait("a", 10)
  local moves = top()
  ok(moves.title == "Move 1", "Move 1's list")
  tapWait("select")
  local newMove = loader.mods.gleaming_moveset and loader.mods.gleaming_moveset.state == "loaded" and "Wave Crash"
    or "Hydro Pump"
  ok(goTo(newMove), "the All tab has %s", newMove)
  ok(U.shot(game, out .. "/debug-8-moves.png"), "shot debug-8-moves.png")
  tapWait("a", 10)
  ok(top() == monPage and Names.move(data, a.moves[1].id) == newMove, "Cyndaquil learned %s (%s)", newMove,
    tostring(a.moves[1].id))
  goTo("Shiny")
  tapWait("a", 10)
  ok(a.shiny == true, "Shiny on")
  ok(U.shot(game, out .. "/debug-8-mon-after.png"), "shot debug-8-mon-after.png")
  tapWait("b", 10) tapWait("b", 10)

  -- The bag: every TM and HM, five Rare Candies.
  goTo("Items")
  tapWait("a", 10)
  local bag = top()
  ok(bag.title == "Items" and #bag.tabs == 4, "the bag's page")
  ok(goTo("Rare Candy"), "Rare Candy is a row")
  tapWait("a", 10)
  for _ = 1, 4 do tapWait("up") end
  tapWait("a", 10)
  ok((game.save.inventory.RARE_CANDY or 0) == 5, "five Rare Candies (%s)", tostring(game.save.inventory.RARE_CANDY))
  ok(U.shot(game, out .. "/debug-9-items.png"), "shot debug-9-items.png")
  for _ = 1, 3 do tapWait("select") end
  ok(bag.tabs[bag.tab] == "TM/HM" and bag.rows[1].label == "Give every TM and HM", "TM/HM starts with every TM")
  tapWait("a", 10)
  local tmCount = 0
  for id, n in pairs(game.save.inventory) do
    local def = data.items[id]
    if def and def.pocket == "TM_HM" and n > 0 then tmCount = tmCount + 1 end
  end
  ok(tmCount >= 57, "every TM and HM is in the bag (%d)", tmCount)
  ok(U.shot(game, out .. "/debug-9-tms.png"), "shot debug-9-tms.png")
  tapWait("b", 10)
  goTo("Badges")
  tapWait("a", 10)
  tapWait("a", 10)
  ok(game.save.player.badges.RISING == true and game.save.player.kantoBadges.EARTH == true, "All badges")
  ok(U.shot(game, out .. "/debug-9-badges.png"), "shot debug-9-badges.png")
  tapWait("b", 10)
  ok(U.shot(game, out .. "/debug-9-root-after.png"), "shot debug-9-root-after.png")

  -- The Mods page: a card a mod.
  goTo("Mods")
  tapWait("a", 10)
  local mods = top()
  ok(mods ~= root and mods.title == "Mods" and mods.cards, "the Mods page is open, with cards")
  local function cardLabels()
    local t = {}
    for i, c in ipairs(mods.cards or {}) do t[i] = c.label .. "=" .. tostring(c.value) end
    return table.concat(t, ", ")
  end
  print("[debug] mod cards: " .. cardLabels())
  ok(U.shot(game, out .. "/debug-3-mods.png"), "shot debug-3-mods.png")
  -- The pad to a card: rows with up/down, the column with left/right.
  local function toCard(name)
    local want
    for i, c in ipairs(mods.cards) do if c.label == name then want = i end end
    if not want then return false end
    for _ = 1, 60 do
      if mods.index == want then break end
      local row, wantRow = math.floor((mods.index - 1) / 2), math.floor((want - 1) / 2)
      tapWait(row < wantRow and "down" or row > wantRow and "up" or mods.index < want and "right" or "left", 2)
    end
    return mods.index == want
  end
  -- Every card can be reached and shows on the screen.
  local unseen = {}
  for i, c in ipairs(mods.cards) do
    toCard(c.label)
    local seen = false
    for _, d in ipairs(mods:layoutNow()) do
      if d.small == c.label and d.y >= 20 and d.y < 131 then seen = true end
    end
    if not (seen and mods.index == i) then unseen[#unseen + 1] = c.label end
  end
  ok(#unseen == 0, "every card is reached with the pad and shows (%d cards; not: %s)", #mods.cards,
    table.concat(unseen, ", "))
  ok(U.shot(game, out .. "/debug-3-mods-last.png"), "shot debug-3-mods-last.png")
  if toCard("Records") then
    ok(U.shot(game, out .. "/debug-3-mods-records-card.png"), "shot debug-3-mods-records-card.png")
    tapWait("a", 10)
    ok(top().title == "Records", "A opens the Records page (%s)", tostring(top().title))
    ok(U.shot(game, out .. "/debug-3-mods-records.png"), "shot debug-3-mods-records.png")
    tapWait("b", 10)
  end
  local split = loader.mods.gleaming_split
  if split and split.state == "loaded" and toCard("Split") then
    ok(mods.cards[mods.index].value == "On", "the Split card says On (%s)", tostring(mods.cards[mods.index].value))
    tapWait("a", 10)
    local page = top()
    local row = page.rows and page.rows[1]
    ok(row and row.label == "SPLIT" and row.value == "On", "SPLIT shows On (%s %s)", tostring(row and row.label),
      tostring(row and row.value))
    tapWait("a")
    ok(loader.exports.gleaming_split.enabled() == false, "A turns SPLIT off in the mod itself")
    ok(U.shot(game, out .. "/debug-3-mods-split-off.png"), "shot debug-3-mods-split-off.png")
    tapWait("b", 10)
    ok(top() == mods and mods.cards[mods.index].value == "Off", "back on the cards, Split says Off (%s)",
      tostring(mods.cards[mods.index].value))
    tapWait("a", 10)
    tapWait("a")
    ok(loader.exports.gleaming_split.enabled() == true, "and on again")
    tapWait("b", 10)
  end
  tapWait("b", 10)
  ok(top() == root, "B goes back to the root")

  -- The warp's page, Kanto's tab, then Goldenrod City.
  goTo("Warp to map")
  tapWait("a", 10)
  local warp = top()
  ok(warp and warp.title == "Warp" and #warp.tabs == 3, "the warp's page with three tabs")
  ok(#warp.rows > 20 and warp.rows[1].label == "NEW BARK TOWN", "Johto has its places, New Bark Town first "
    .. "(%d rows, %s)", #warp.rows, tostring(warp.rows[1] and warp.rows[1].label))
  ok(U.shot(game, out .. "/debug-4-warp-johto.png"), "shot debug-4-warp-johto.png")
  tapWait("select")
  ok(warp.tab == 2 and #warp.rows > 10, "Kanto's tab (%d rows)", #warp.rows)
  ok(U.shot(game, out .. "/debug-4-warp-kanto.png"), "shot debug-4-warp-kanto.png")
  tapWait("select")
  ok(warp.tab == 3 and #warp.rows > 0, "Other's tab (%d rows)", #warp.rows)
  ok(U.shot(game, out .. "/debug-4-warp-other.png"), "shot debug-4-warp-other.png")
  tapWait("select")
  local target
  for i, row in ipairs(warp.rows) do
    if row.label == "GOLDENROD CITY" then target = i end
  end
  if not ok(target, "Goldenrod City is a row (%s)", labels(warp):sub(1, 200)) then return finish() end
  for _ = 1, 60 do
    if warp.index == target then break end
    tapWait("down", 2)
  end
  ok(U.shot(game, out .. "/debug-5-warp-goldenrod.png"), "shot debug-5-warp-goldenrod.png")
  tapWait("a", 10)
  local maps = top()
  ok(maps and maps.title == "GOLDENROD CITY", "Goldenrod's maps (%s)", labels(maps):sub(1, 120))
  ok(maps.rows[1] and maps.rows[1].label == "Goldenrod City", "the city first")
  ok(U.shot(game, out .. "/debug-6-goldenrod-maps.png"), "shot debug-6-goldenrod-maps.png")
  tapWait("a", 10)
  for _ = 1, 600 do
    if world.map and world.map.id == "GOLDENROD_CITY" and top() == game.overworld then break end
    U.wait(2)
  end
  U.wait(60)
  ok(world.map and world.map.id == "GOLDENROD_CITY", "warped to Goldenrod City (%s)",
    tostring(world.map and world.map.id))
  ok(top() == game.overworld or not (top() and top().screenId == "GleamingDebugList"), "the menus closed")
  ok(U.shot(game, out .. "/debug-7-landed.png"), "shot debug-7-landed.png")
  finish()
end
