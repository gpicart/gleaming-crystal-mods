-- Gleaming Natures PR 5 in the real game: Crystal from the player's own ROM,
-- with gleaming_debug, Gleaming IVs and Gleaming EVs installed beside the mod
-- (other mods' START rows would move the debug row).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_natures gleaming_ivs gleaming_evs" \
--     tools/driver.sh mods/gleaming_natures/tests/drivers/link_debug.lua
--
-- Driven with the pad: the Mods page's Natures tab; Party natures, the
-- picker on the tab of the stat Pikachu's nature raises, SELECT to "+Atk",
-- Adamant (its stats change); the party editor's "Nature" row reads it;
-- Trade the lead (the real link packet through the link's JSON and the
-- trade's events): Adamant comes back, and with Gleaming IVs installed its
-- IVs too; Trade, no mod: the sum's nature; Clear the party, then a save
-- gives the sum's.  Also an NPC trade's Pokemon, twice the same nature.
-- Screenshots in SHOT_DIR (natures-debug-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local NpcTrade = require("src.core.gen2.NpcTrade")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[natures-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[natures-debug] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end
  local function text(v) if type(v) == "function" then return v() end return v end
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
    for _, r in ipairs(page.rows or {}) do if r.label == label then return text(r.value) end end
  end

  U.wait(60)
  local loader = game.mods
  -- gleaming_debug runs on Crystal only: on Gold and Silver only the NPC
  -- trade is checked (the link trades go through the debug menu's rows).
  local version = require("src.core.GameVersion").get()
  local ids = version == "crystal" and { "gleaming_debug", "gleaming_natures" } or { "gleaming_natures" }
  print("[natures-debug] game: " .. tostring(version))
  for _, id in ipairs(ids) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.pokemon, "the Crystal world booted") then return finish() end
  local x = loader.exports.gleaming_natures
  local ivs = loader.exports.gleaming_ivs
  print(("[natures-debug] with gleaming_ivs: %s"):format(tostring(ivs ~= nil)))

  local pika = Mon.new(data, "PIKACHU", 50)
  Mon.stampOT(save, pika)
  pika.moves = { { id = "THUNDERSHOCK", pp = 30, maxPp = 30 } }
  x.set(pika, "Timid", data)
  local eevee = Mon.new(data, "EEVEE", 20)
  Mon.stampOT(save, eevee)
  save.party = { pika, eevee }
  local timidAtk = pika.stats.attack

  -- ---------------------------------------------------------- NPC trade
  do
    local row = { give = "EEVEE", get = "ABRA", nickname = "TEST", dvs = { 0x1A, 0x9F },
      otName = "MIKE", otId = 48926, gender = NpcTrade.TRADE_GENDER_EITHER }
    local names = {}
    for i = 1, 2 do
      local trader = { party = { Mon.new(data, "EEVEE", 20) }, pokedex = {} }
      local _, got = NpcTrade.perform(data, trader, row, 1)
      names[i] = got and x.hasNature(got.dvs) and x.get(got) or "none"
    end
    ok(names[1] ~= "none", "an NPC trade's Abra joins with a nature (%s)", names[1])
    ok(names[1] == names[2], "the same trade gives the same nature (%s, %s)", names[1], names[2])
  end

  if not loader.exports.gleaming_debug then
    print("[natures-debug] gleaming_debug not loaded (Crystal only): its rows not checked")
    return finish()
  end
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

  -- ---------------------------------------------------------- the Natures tab
  goTo("Mods")
  tapWait("a", 10)
  local mods = top()
  mods = openCard(mods, "Natures") or mods
  ok(labels(mods) == "Party natures, Clear the party, Trade the lead, Trade, no mod",
    "the Natures rows (%s)", labels(mods))
  shot("natures-debug-1-tab.png")

  goTo("Party natures")
  tapWait("a", 10)
  ok(top().title == "Party natures", "the party (%s)", tostring(top().title))
  ok(text(top().rows[1].value) == "Timid +Spe -Atk", "Pikachu Timid (%s)", tostring(text(top().rows[1].value)))
  shot("natures-debug-2-party.png")
  tapWait("a", 10)
  local picker = top()
  ok(picker.title == "Pikachu nature", "the picker (%s)", tostring(picker.title))
  ok(picker.tabs and picker.tabs[picker.tab] == "+Spe", "on the Speed tab (%s)",
    tostring(picker.tabs and picker.tabs[picker.tab]))
  for _ = 1, 10 do
    if picker.tabs[picker.tab] == "+Atk" then break end
    tapWait("select")
  end
  ok(labels(picker) == "Hardy, Lonely, Brave, Adamant, Naughty, None", "the +Atk tab (%s)", labels(picker))
  goTo("Adamant")
  tapWait("a", 10)
  ok(x.get(pika) == "Adamant", "A sets Adamant (%s)", tostring(x.get(pika)))
  ok(pika.stats.attack > timidAtk, "Attack %d -> %d", timidAtk, pika.stats.attack)
  shot("natures-debug-3-picker.png")
  tapWait("b", 10)
  tapWait("b", 10)

  -- ---------------------------------------------------------- the trades
  local ivsBefore = ivs and ivs.get(pika, data)
  goTo("Trade the lead")
  tapWait("a", 10)
  local lead = save.party[1]
  ok(lead ~= pika and lead.species == "PIKACHU", "the lead is the Pikachu that came back")
  ok(x.get(lead) == "Adamant", "with the mod it comes back Adamant (%s)", tostring(x.get(lead)))
  if ivs then
    local a, b = ivsBefore, ivs.get(lead, data)
    ok(a.attack == b.attack and a.speed == b.speed and a.hp == b.hp, "and its IVs (Gleaming IVs' record)")
  end
  ok(lead.stats.attack == pika.stats.attack, "the same Attack (%d, %d)", lead.stats.attack, pika.stats.attack)
  shot("natures-debug-4-trade.png")

  goTo("Trade, no mod")
  tapWait("a", 10)
  local bare = save.party[1]
  ok(bare ~= lead and x.hasNature(bare.dvs), "without the mod it comes back with a nature (%s)", tostring(x.get(bare)))
  ok(not (bare.extra and bare.extra.gleaming_natures), "and no record left on it")

  goTo("Clear the party")
  tapWait("a", 10)
  ok(not x.hasNature(save.party[1].dvs) and not x.hasNature(save.party[2].dvs), "Clear the party")
  ok(game:writeSave() ~= false, "the game saved")
  ok(x.hasNature(save.party[1].dvs) and x.hasNature(save.party[2].dvs), "saving gave both the sum's (%s, %s)",
    tostring(x.get(save.party[1])), tostring(x.get(save.party[2])))
  tapWait("b", 10)

  -- ---------------------------------------------------------- the party editor's row
  goTo("Party")
  tapWait("a", 10)
  tapWait("a", 10)
  local monPage = top()
  local want = x.get(save.party[1])
  ok(rowValue(monPage, "Nature") == want, "the party editor's Nature row reads %s (%s)", want,
    tostring(rowValue(monPage, "Nature")))
  local l = labels(monPage)
  ok(l:find("Held item, Nature") ~= nil, "right after Held item (%s)", l)
  goTo("Nature")
  shot("natures-debug-5-editor.png")
  tapWait("a", 10)
  ok(top().title == "Pikachu nature", "A opens the same picker (%s)", tostring(top().title))
  finish()
end
