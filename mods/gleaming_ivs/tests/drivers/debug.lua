-- Gleaming IVs PR 8 in the real game: Crystal from the player's own ROM,
-- with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_ivs" \
--     tools/driver.sh mods/gleaming_ivs/tests/drivers/debug.lua
--
-- Driven with the pad: the Mods page's IVs tab; Party IVs, Pikachu's page,
-- All 31 (its stats go up, Hidden Power Dark 60), one IV by the number page,
-- Shiny on (the IVs stay), Gender; the party editor's rows read "IVs",
-- "Shiny" (the mark) and "Gender", and "IVs" opens the same page.
-- Screenshots in SHOT_DIR (ivs-debug-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[ivs-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[ivs-debug] " .. verdict .. " -- shots in " .. out)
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
  local function text(v) if type(v) == "function" then return v() end return v end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_debug", "gleaming_ivs" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.pokemon, "the Crystal world booted") then return finish() end
  local ivs = loader.exports.gleaming_ivs

  local pika = Mon.new(data, "PIKACHU", 50)
  Mon.stampOT(save, pika)
  save.party = { pika }
  ivs.set(pika, {}, data)
  ivs.setShiny(pika, false, data)
  ivs.setGender(pika, "male", data)
  local before = { atk = pika.stats.attack, hp = pika.maxHp }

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
  page = openCard(page, "IVs") or page
  ok(labels(page) == "Party IVs", "the IVs rows (%s)", labels(page))

  goTo("Party IVs")
  tapWait("a", 10)
  ok(top().title == "Party IVs", "the party (%s)", tostring(top().title))
  ok(top().rows[1] and text(top().rows[1].value) == "0/0/0/0/0/0", "Pikachu at 0 (%s)",
    tostring(top().rows[1] and text(top().rows[1].value)))
  tapWait("a", 10)
  ok(top().title == "Pikachu IVs", "its page (%s)", tostring(top().title))
  goTo("All 31")
  tapWait("a", 10)
  local got = ivs.get(pika, data)
  ok(got.hp == 31 and got.specialDefense == 31 and got.speed == 31, "All 31 written")
  ok(pika.stats.attack > before.atk,
    "Attack %d -> %d", before.atk, pika.stats.attack)
  ok(pika.maxHp > before.hp, "HP %d -> %d", before.hp, pika.maxHp)
  ok(text(rowValue(top(), "Hidden Power")) == "Dark 60", "Hidden Power Dark 60 (%s)",
    tostring(text(rowValue(top(), "Hidden Power"))))

  goTo("Speed")
  tapWait("a", 10)
  local num = top()
  if ok(num and num.value and num:value() == 31, "the number page at 31") then
    tapWait("down", 4)
    tapWait("down", 4)
    ok(num:value() == 29, "set to 29 (%s)", tostring(num:value()))
    tapWait("a", 10)
  end
  got = ivs.get(pika, data)
  ok(got.speed == 29 and got.attack == 31, "Speed 29, the rest kept (%d, %d)", got.speed, got.attack)

  goTo("Shiny")
  tapWait("a", 10)
  ok(ivs.isShiny(pika, data) == true and pika.shiny == true, "Shiny on")
  got = ivs.get(pika, data)
  ok(got.speed == 29 and got.attack == 31 and got.hp == 31, "the IVs stay")
  goTo("Gender")
  tapWait("a", 10)
  ok(ivs.gender(pika, data) == "female" and pika.gender == "female", "Gender female (%s)",
    tostring(ivs.gender(pika, data)))
  goTo("Speed")
  shot("ivs-debug-1-mon.png")
  tapWait("b", 10)
  tapWait("b", 10)
  tapWait("b", 10)

  -- The party editor's rows.
  if not (top() and top().screenId == "GleamingDebugList") then ok(openMenu(), "the debug menu again") end
  for _ = 1, 4 do
    if goTo("Party") then break end
    tapWait("b", 10)
  end
  ok(goTo("Party"), "the Party row")
  tapWait("a", 10)
  tapWait("a", 10)
  local editor = top()
  ok(text(rowValue(editor, "IVs")) == "31/31/31/31/31/29", "the editor's IVs row (%s; rows %s)",
    tostring(text(rowValue(editor, "IVs"))), labels(editor))
  ok(rowValue(editor, "DVs") == nil, "no DVs row")
  ok(text(rowValue(editor, "Shiny")) == "On", "Shiny reads the mark (%s)", tostring(text(rowValue(editor, "Shiny"))))
  ok(text(rowValue(editor, "Gender")) == "Female", "Gender row (%s)", tostring(text(rowValue(editor, "Gender"))))
  goTo("Shiny")
  tapWait("a", 10)
  ok(ivs.isShiny(pika, data) == false, "Shiny off from the editor")
  got = ivs.get(pika, data)
  ok(got.speed == 29 and got.hp == 31, "the IVs stay")
  goTo("IVs")
  shot("ivs-debug-2-editor.png")
  tapWait("a", 10)
  ok(top().title == "Pikachu IVs", "it opens the IVs page (%s)", tostring(top().title))
  finish()
end
