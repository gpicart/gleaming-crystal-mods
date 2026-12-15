-- Gleaming Difficulty PR 6 in the real game: Crystal (or Gold or Silver,
-- VERSION=gold|silver, without the debug rows) from the player's own ROM,
-- with gleaming_ai, gleaming_evs, gleaming_split, gleaming_moveset and
-- gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_difficulty/tests/drivers/difficulty.lua
--
-- Checks, Whitney's battle (two badges) on each DIFFICULTY: NORMAL is
-- Crystal's team, untrained; HARD her written team and Polished's size
-- (six, Tauros among them), trained to two thirds,
-- on Gleaming Moveset's moves (Miltank with Play Rough); ULTRA six Pokemon,
-- full spreads; MOVESETS on CRYSTAL gives back the written Crystal moves.
-- The debug rows, driven with the pad: the Mods page's Difficulty tab (the
-- option and three rows) and Preview a boss on Whitney's team.
-- Screenshots in SHOT_DIR (difficulty-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Trainers = require("src.world.gen2.Trainers")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[difficulty] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[difficulty] " .. verdict .. " -- shots in " .. out)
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

  U.wait(60)
  local loader = game.mods
  -- gleaming_debug is Crystal-only: on Gold and Silver its rows are left out
  -- (docs/dev/gold-silver-ai-plan.md).
  local onCrystal = (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") == "crystal"
  local needed = { "gleaming_ai", "gleaming_evs", "gleaming_split", "gleaming_moveset", "gleaming_difficulty" }
  if onCrystal then needed[#needed + 1] = "gleaming_debug" end
  for _, id in ipairs(needed) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.trainers, "the Crystal world booted") then return finish() end

  local function setOption(mod, key, value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions[mod] = loader.modOptions[mod] or {}
    loader.modOptions[mod][key] = value
  end

  local whitney = data.trainers.classes.WHITNEY
  local rec = Trainers.lookup(data.trainers, whitney.index, 1)

  -- Opens Whitney's battle, reads her team, ends it.
  local function fight()
    for _, mon in ipairs(save.party) do mon.hp = mon.maxHp end
    world:startScriptedBattle(rec, nil, function() end)
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local t = top()
      if t and t.battle then screen = t break end
    end
    if not screen then return nil end
    local b = screen.battle
    local party = {}
    for i, mon in ipairs(b.enemyParty or {}) do
      local moves, ev = {}, 0
      for j, m in ipairs(mon.moves or {}) do moves[j] = m.id end
      for _, v in pairs(mon.statExp or {}) do ev = ev + (tonumber(v) or 0) end
      party[i] = { species = mon.species, level = mon.level, item = mon.item, moves = moves, ev = ev }
    end
    for _ = 1, 2000 do
      if top() ~= screen then break end
      if screen.phase == "menu" then
        for _, m in ipairs(b.enemyParty or {}) do m.hp = 0 end
        b.enemy.hp = 0
      end
      tapWait("a", 2)
    end
    U.wait(20)
    return party
  end
  local function show(tag, party)
    local t = {}
    for i, m in ipairs(party or {}) do
      t[i] = ("%s %d @%s [%s] ev %d"):format(m.species, m.level, tostring(m.item), table.concat(m.moves, ","), m.ev)
    end
    print("[difficulty] " .. tag .. ": " .. table.concat(t, " | "))
  end
  local function find(party, species)
    for _, m in ipairs(party or {}) do if m.species == species then return m end end
  end
  local function has(mon, move)
    for _, id in ipairs(mon and mon.moves or {}) do if id == move then return true end end
    return false
  end

  save.party = { Mon.new(data, "TYPHLOSION", 30), Mon.new(data, "PIDGEOT", 30) }
  for _, mon in ipairs(save.party) do Mon.stampOT(save, mon) end
  save.player.badges = { ZEPHYRBADGE = true, HIVEBADGE = true }
  setOption("gleaming_moveset", "movesets", "GLEAMING")

  setOption("gleaming_difficulty", "difficulty", "normal")
  local normal = fight()
  show("NORMAL", normal)
  local m = find(normal, "MILTANK")
  ok(normal and #normal == 2 and m and m.ev == 0, "NORMAL: Crystal's two, untrained")

  setOption("gleaming_difficulty", "difficulty", "hard")
  local hard = fight()
  show("HARD", hard)
  m = find(hard, "MILTANK")
  ok(hard and #hard == 6 and hard[6].species == "MILTANK", "HARD: Polished's six, Miltank last (%d)",
    hard and #hard or 0)
  local tauros = find(hard, "TAUROS")
  ok(tauros and has(tauros, "HORN_ATTACK"), "a HARD extra on Moveset's moves too")
  ok(m and has(m, "PLAY_ROUGH") and has(m, "DEFENSE_CURL"), "HARD with Moveset: Miltank's Gleaming moves")
  ok(m and m.item == "MINT_BERRY", "the written item (%s)", tostring(m and m.item))
  ok(m and m.ev > 0 and m.ev < 510, "two badges: a share of the spread (%d)", m and m.ev or -1)

  setOption("gleaming_difficulty", "difficulty", "ultra")
  local ultra = fight()
  show("ULTRA", ultra)
  ok(ultra and #ultra == 6, "ULTRA: six (%d)", ultra and #ultra or 0)
  m = find(ultra, "MILTANK")
  ok(m and m.ev == 510 and ultra[6].species == "MILTANK", "Miltank last, full spread")
  local snub = find(ultra, "SNUBBULL")
  ok(snub and has(snub, "PIXIE_SLAP"), "an Ultra extra on Moveset's moves too")

  setOption("gleaming_moveset", "movesets", "CRYSTAL")
  setOption("gleaming_difficulty", "difficulty", "hard")
  local crystal = fight()
  show("HARD, MOVESETS CRYSTAL", crystal)
  m = find(crystal, "MILTANK")
  ok(m and has(m, "MILK_DRINK") and not has(m, "PLAY_ROUGH"), "MOVESETS CRYSTAL: the written Crystal moves")
  setOption("gleaming_moveset", "movesets", "GLEAMING")

  -- The debug rows, by the pad (Crystal only).
  if not onCrystal then return finish() end
  local Debug = loader.exports.gleaming_debug.Debug
  ok(Debug.warp(game, "ROUTE_29"), "warped to Route 29")
  U.wait(60)
  for _ = 1, 30 do
    if top() and top().items then break end
    tapWait("start", 10)
  end
  toDebugRow()
  tapWait("a", 10)
  if not ok(top() and top().screenId == "GleamingDebugList", "the debug menu is open") then return finish() end
  goTo("Mods")
  tapWait("a", 10)
  local page = top()
  page = openCard(page, "Difficulty") or page
  ok(labels(page) == "DIFFICULTY, Boss spread, Boss moves, Preview a boss", "the Difficulty rows (%s)", labels(page))
  goTo("Preview a boss")
  shot("difficulty-1-tab.png")
  tapWait("a", 10)
  local bosses = top()
  print("[difficulty] bosses: " .. labels(bosses))
  ok(goTo("Leader Whitney") or goTo("Whitney"), "Whitney is in the list")
  shot("difficulty-2-bosses.png")
  tapWait("a", 10)
  local team = top()
  print("[difficulty] Whitney's preview: " .. labels(team))
  local saw = false
  for _, r in ipairs(team.rows or {}) do if r.label == "  Play Rough" then saw = true end end
  ok(saw, "the preview shows Miltank's Play Rough")
  goTo("Fight")
  shot("difficulty-3-team.png")
  finish()
end
