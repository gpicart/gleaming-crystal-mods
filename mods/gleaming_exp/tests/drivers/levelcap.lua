-- Gleaming Exp PR 3 in the real game: LEVEL CAP, on Crystal from the
-- player's own ROM, with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_exp" \
--     tools/driver.sh mods/gleaming_exp/tests/drivers/levelcap.lua
--
-- Checks: the leaders' aces read from Crystal's own trainer data (Falkner
-- 9, Whitney 20, Lance 50, Red 81...); the row reads "ON  LV 20" with two
-- badges; a Typhlosion 50 over the cap defeats a wild Rattata in a real
-- battle and gains nothing, with one "is at the level cap!" line and no
-- "gained" line; a Cyndaquil 19 near the cap stops at 20's first point;
-- the Rare Candy is refused at the cap; Red's defeat lifts the cap; the
-- debug menu's Exp tab.  Screenshots in SHOT_DIR (levelcap-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[levelcap] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[levelcap] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end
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

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_exp
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.pokemon, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_exp
  local LevelCap = exports.LevelCap

  -- The aces, from Crystal's own data.
  local want = { FALKNER = 9, BUGSY = 16, WHITNEY = 20, MORTY = 25, CHUCK = 30, JASMINE = 35, PRYCE = 31,
    CLAIR = 40, CHAMPION = 50, BROCK = 44, MISTY = 47, LT_SURGE = 46, ERIKA = 46, JANINE = 39, SABRINA = 48,
    BLAINE = 50, BLUE = 58, RED = 81 }
  for _, row in ipairs({ "FALKNER", "BUGSY", "WHITNEY", "MORTY", "CHUCK", "JASMINE", "PRYCE", "CLAIR", "CHAMPION",
      "BROCK", "MISTY", "LT_SURGE", "ERIKA", "JANINE", "SABRINA", "BLAINE", "BLUE", "RED" }) do
    local level = LevelCap.crystalAce(data, row)
    ok(level == want[row], "%s's ace is %s (want %d)", row, tostring(level), want[row])
  end

  local function setOption(key, value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_exp = loader.modOptions.gleaming_exp or {}
    loader.modOptions.gleaming_exp[key] = value
  end
  ok(exports.cap() == nil, "LEVEL CAP starts OFF")
  save.player.badges = { ZEPHYR = true, HIVE = true }
  setOption("levelCap", true)
  ok(exports.cap() == 20, "two badges, ON: the cap is Whitney's 20 (%s)", tostring(exports.cap()))
  local schema = loader.optionSchemas and loader.optionSchemas.gleaming_exp
  local row
  for _, r in ipairs(schema or {}) do if r.key == "levelCap" then row = r end end
  ok(row and row.choices[2][1] == "ON  LV 20", "the row reads %s", tostring(row and row.choices[2][1]))

  -- The debug menu's Exp tab.
  local debug = loader.exports.gleaming_debug
  if debug and debug.Debug then
    save.party = { Mon.new(data, "TYPHLOSION", 50), Mon.new(data, "CHIKORITA", 12), Mon.new(data, "PIDGEY", 8) }
    for _, mon in ipairs(save.party) do Mon.stampOT(save, mon) end
    setOption("expShare", "party")
    local savedParty = save.party
    ok(debug.Debug.warp(game, "ROUTE_29"), "warped to Route 29")
    U.wait(60)
    for _ = 1, 30 do
      if top() and top().items then break end
      tapWait("start", 10)
    end
    toDebugRow()
    tapWait("a", 10)
    local function goTo(label)
      -- Back from a mod's page on the Mods page's cards: B to the root first.
      if top() and top().cards then tapWait("b", 10) end
      local page = top()
      local want2
      for i, rr in ipairs(page.rows or {}) do if rr.label == label then want2 = i end end
      if not want2 then return false end
      for _ = 1, 300 do
        if page.index == want2 then return true end
        tapWait(page.index < want2 and "down" or "up", 2)
      end
      return page.index == want2
    end
    if ok(top() and top().screenId == "GleamingDebugList", "the debug menu is open") then
      goTo("Mods")
      tapWait("a", 10)
      local page = top()
      page = openCard(page, "Exp") or page
      local value
      for _, rr in ipairs(page.rows or {}) do if rr.label == "Cap now" then value = rr.value end end
      ok(value == "20  Whitney", "Cap now: %s", tostring(value))
      ok(U.shot(game, out .. "/levelcap-3-debug-tab.png"), "shot levelcap-3-debug-tab.png")
      goTo("Fight for EXP")
      tapWait("a", 10)
      local fightPage = top()
      local vals = {}
      for _, rr in ipairs(fightPage.rows or {}) do
        vals[#vals + 1] = tostring(rr.label) .. "=" .. tostring(rr.value)
      end
      print("[levelcap] fight rows: " .. table.concat(vals, ", "))
      ok(fightPage.title == "Fight for EXP" and #vals == 5, "the Fight for EXP page")
      ok(U.shot(game, out .. "/levelcap-4-debug-fight.png"), "shot levelcap-4-debug-fight.png")
    end
    for _ = 1, 20 do
      if not top() then break end
      tapWait("b", 8)
    end
    save.party = savedParty
    setOption("expShare", "held")
  else
    print("[levelcap] note: gleaming_debug not installed, the debug tab is not checked")
  end

  -- The mod's options page, as the player opens it.
  local okScreens, Screens = pcall(require, "src.ui.Screens")
  if okScreens then
    local pushed = pcall(Screens.push, game, "ManagerState")
    U.wait(20)
    local ms = top()
    local m
    for _, cand in ipairs(ms and ms.status and ms.status.available or {}) do
      if cand.id == "gleaming_exp" then m = cand end
    end
    if pushed and m and ms.openOptions then
      ms:openOptions(m)
      U.wait(20)
      ok(U.still(game, out .. "/levelcap-1-options.png"), "shot levelcap-1-options.png")
    else
      print("[levelcap] note: the options page could not be opened here")
    end
    for _ = 1, 20 do
      if top() ~= ms then break end
      tapWait("b", 6)
    end
  end

  -- A real battle: `lead` defeats a wild Rattata 10 with its move.
  local function fight(lead, move, shotName)
    lead.hp = lead.maxHp
    save.party = { lead }
    local foe = Mon.new(data, "RATTATA", 10, { wild = true })
    ok(world:startBattle({ wild = foe }), "a wild Rattata battle starts")
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local t = top()
      if t and t.battle then screen = t break end
    end
    local lines, shot = {}, false
    if ok(screen ~= nil, "the battle opened") then
      for _ = 1, 600 do
        if screen.phase == "menu" then break end
        tapWait("a", 2)
      end
      screen:submit({ kind = "move", move = move, index = 1 })
      local seen = ""
      for frame = 1, 6000 do
        if top() ~= screen then break end
        local message = screen.message and tostring(screen.message) or ""
        if message ~= "" and message ~= seen then
          seen = message
          local line = message:gsub("[\n\v]", " ")
          lines[#lines + 1] = line
          if shotName and not shot and line:find("level cap", 1, true) then
            U.wait(150)
            shot = U.still(game, ("%s/%s"):format(out, shotName))
          end
        end
        if frame % 8 == 0 then U.tap(game, "a") end
        U.wait(1)
      end
      ok(top() ~= screen, "the battle ended")
    end
    U.wait(30)
    return lines, shot
  end
  local function count(lines, text)
    local n = 0
    for _, l in ipairs(lines) do if l:find(text, 1, true) then n = n + 1 end end
    return n
  end

  local typh = Mon.new(data, "TYPHLOSION", 50)
  Mon.stampOT(save, typh)
  typh.moves = { { id = "FLAMETHROWER", pp = 15, maxPp = 15 } }
  local before = typh.experience
  local lines, shot = fight(typh, "FLAMETHROWER", "levelcap-2-battle.png")
  ok(typh.experience == before, "over the cap: Typhlosion 50 gained nothing (%d)", typh.experience - before)
  ok(count(lines, "level cap") == 1, "one cap line (%s)", table.concat(lines, " | "))
  ok(count(lines, "EXP") == 0, "no \"gained\" line")
  ok(shot, "shot levelcap-2-battle.png")

  local cynda = Mon.new(data, "CYNDAQUIL", 19)
  Mon.stampOT(save, cynda)
  cynda.moves = { { id = "EMBER", pp = 25, maxPp = 25 } }
  local growth = Mon.growthFor(data, data.pokemon.CYNDAQUIL.growthRate)
  local at20 = Mon.experienceForLevel(growth, 20)
  cynda.experience = at20 - 5
  for _ = 1, 3 do
    if cynda.level >= 20 then break end
    fight(cynda, "EMBER")
  end
  ok(cynda.level == 20 and cynda.experience == at20, "under the cap: Cyndaquil stops at 20's first point (%d, %d/%d)",
    cynda.level, cynda.experience, at20)

  -- The Rare Candy.
  local ItemEffects = require("src.core.gen2.ItemEffects")
  local r = ItemEffects.useOnMon("RARE_CANDY", cynda, data, { game = game })
  ok(r and r.used == false and tostring(r.text):find("level cap", 1, true), "the Rare Candy is refused: %s",
    tostring(r and r.text))
  ok(cynda.level == 20, "and Cyndaquil stays at 20")

  -- Red beaten: no cap.
  save.player.badges = { ZEPHYR = true, HIVE = true, PLAIN = true, FOG = true, STORM = true, MINERAL = true,
    GLACIER = true, RISING = true }
  ok(exports.cap() == 50, "eight badges: Lance's 50 (%s)", tostring(exports.cap()))
  save.hallOfFame = { count = 1, teams = {} }
  ok(exports.cap() == 39, "after the Hall of Fame: Janine's 39 (%s)", tostring(exports.cap()))
  save.player.kantoBadges = { BOULDER = true, CASCADE = true, THUNDER = true, RAINBOW = true, SOUL = true,
    MARSH = true, VOLCANO = true, EARTH = true }
  ok(exports.cap() == 81, "sixteen badges: Red's 81 (%s)", tostring(exports.cap()))
  loader.modSave = loader.modSave or {}
  loader.modSave.gleaming_exp = loader.modSave.gleaming_exp or {}
  loader.modSave.gleaming_exp.redBeaten = true
  ok(exports.cap() == nil, "Red beaten: no cap")
  loader.modSave.gleaming_exp.redBeaten = nil
  save.player.badges, save.player.kantoBadges, save.hallOfFame = { ZEPHYR = true, HIVE = true }, {}, nil

  setOption("levelCap", false)
  setOption("expShare", "held")
  finish()
end
