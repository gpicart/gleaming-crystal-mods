-- Gleaming Runs PR 6 in the real game: HARDCORE and what the other mods
-- show, on Crystal (or Gold or Silver, VERSION) from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_runs/tests/drivers/hardcore.lua
--
-- The rules are set in the save's bucket the way the New Game screen
-- writes them, then:
--   * HARDCORE holds the Nuzlocke and No Items on;
--   * a trainer battle's style is SET, whatever OPTIONS holds; the OPTIONS
--     row shows SET and does not step;
--   * with Gleaming Exp, LEVEL CAP is held on (its row locked) until the
--     Nuzlocke ends;
--   * the Hall of Fame: a run whose Nuzlocke ended is not complete; a
--     complete one marks hardcore and nuzlocke, with the HARDCORE line only;
--   * with Gleaming Records, RECORDS 2 has the run's marks;
--   * with Gleaming Card (Crystal), the licence has the Seed line, inside
--     the licence beside Battle Points;
--   * with Gleaming Debug, the Runs tab is there.
-- Shots in SHOT_DIR (hardcore-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Runtime = require("src.mods.Runtime")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[hardcore] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local said = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[hardcore] " .. said .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name, still)
    n = n + 1
    U.wait(90)
    local path = ("%s/hardcore-%d-%s.png"):format(out, n, name)
    if still then U.still(game, path) else U.shot(game, path) end
  end

  U.wait(60)
  local loader = game.mods
  local runs = loader.exports.gleaming_runs
  local exp = loader.exports.gleaming_exp
  local records = loader.exports.gleaming_records
  local card = loader.exports.gleaming_card
  local frontier = loader.exports.gleaming_frontier
  if not ok(runs ~= nil, "Gleaming Runs is loaded") then return finish() end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.pokemon.RATTATA, "the world booted") then return finish() end

  local function setRules(rules, extra)
    local bucket = { rules = rules }
    for k, v in pairs(extra or {}) do bucket[k] = v end
    loader.modSave.gleaming_runs = bucket
    runs.relabel()
  end
  local dvs = { attack = 12, defense = 11, speed = 10, special = 9 }
  local function mk(species, level)
    local m = Mon.new(data, species, level, { dvs = dvs })
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  local function screenUp()
    for _ = 1, 900 do
      local top = game.stack:top()
      if top and top.battle then return top end
      U.wait(1)
    end
  end
  local function inside(screen)
    for _, st in ipairs(game.stack.states or {}) do if st == screen then return true end end
    return game.stack:top() == screen
  end
  local function flat(v, acc, depth)
    if depth > 4 then return acc end
    if type(v) == "string" then acc[#acc + 1] = v
    elseif type(v) == "table" then for _, x in ipairs(v) do flat(x, acc, depth + 1) end end
    return acc
  end
  local function worldText()
    for _, box in ipairs({ game.stack:top() or false, world.textbox or false }) do
      if box and box.pages then return table.concat(flat(box.pages, {}, 0), " ") end
    end
    return nil
  end
  local function clearText()
    for _ = 1, 300 do
      if not worldText() then return end
      U.tap(game, "a") U.wait(3)
    end
  end

  -- ------------------------------------------------------------ the rules
  setRules({ challenge = "hardcore" })
  ok(runs.on("hardcore") and runs.on("nuzlocke") and runs.on("noItems"), "HARDCORE holds the Nuzlocke and No Items")
  local r = runs.rules()
  ok(r and r.nuzlocke == true, "the rules read NUZLOCKE on")

  -- ------------------------------------------------------------ SET
  game.options = game.options or {}
  game.options.battleStyle = "SHIFT"
  save.party = { mk("CYNDAQUIL", 20) }
  local trainer = {
    class = 1, classId = "YOUNGSTER", memberId = "JOEY",
    name = "YOUNGSTER JOEY", trainerName = "JOEY", className = "YOUNGSTER",
    party = { Mon.new(data, "RATTATA", 4), Mon.new(data, "PIDGEY", 4) }, baseMoney = 12,
  }
  ok(world:startBattle({ trainer = trainer }), "a trainer battle starts")
  local screen = screenUp()
  ok(screen and screen:battleStyle() == "set", "the battle style is SET with OPTIONS at SHIFT (%s)",
    tostring(screen and screen:battleStyle()))
  ok(screen and screen:shiftOfferAllowed() == false, "... no switch offered when a foe faints")
  for _ = 1, 900 do
    if not (screen and inside(screen)) then break end
    if screen.phase == "menu" then
      for _, foe in ipairs(screen.battle.enemyParty or {}) do foe.hp = 0 end
      screen.battle.enemy.hp = 0
    end
    U.tap(game, "a") U.wait(2)
  end
  U.wait(60)
  clearText()

  -- The OPTIONS row: through the same hook the screen builds its rows with.
  local rows = Runtime.call("ui.options.rows", function(_, rs) return rs end, game, {
    { id = "battleStyle", key = "battleStyle", rom = 5, values = { "SHIFT", "SET" },
      display = { SHIFT = "Options_BattleStyle.Shift", SET = "Options_BattleStyle.Set" }, romDisplay = true },
  })
  local style
  for _, row in ipairs(rows or {}) do if row.key == "battleStyle" then style = row end end
  ok(style and style.values == nil and style.value and style.value(game) == "SET", "the OPTIONS row shows SET")
  if style and style.step then style.step(game, 1) end
  ok(game.options.battleStyle == "SHIFT", "... steps nothing, and OPTIONS itself is not written")
  ok(style and style.gleamingLocked == "Set", "... locked in Gleaming's look")
  -- The real screen, on its Battle page.
  game:showOptions()
  U.wait(30)
  local menu = game.stack:top()
  local page = menu and menu.focusRow and menu:focusRow("battleStyle")
  ok(page ~= nil, "OPTIONS has BATTLE STYLE")
  if page then shot("options-battle-style", true) end
  for _ = 1, 6 do
    if game.stack:top() == game.overworld or game.stack:top() == nil then break end
    U.tap(game, "b") U.wait(20)
  end

  -- ------------------------------------------------------------ LEVEL CAP
  if exp and exp.capHeld then
    ok(exp.capHeld() == "Hardcore holds it on.", "LEVEL CAP held on (%s)", tostring(exp.capHeld()))
    ok(exp.cap() ~= nil, "... a cap in play (Lv %s)", tostring(exp.cap()))
  else
    print("[hardcore] SKIP no Gleaming Exp")
  end

  -- ------------------------------------------------------------ an ended run
  setRules({ challenge = "hardcore" }, { nuzlocke = { met = {}, fallen = {}, ended = os.time() } })
  ok(not runs.on("nuzlocke") and runs.on("noItems"), "an ended Nuzlocke: No Items stays")
  if exp and exp.capHeld then ok(exp.capHeld() == nil, "... LEVEL CAP let go") end
  local HallOfFame = require("src.core.gen2.HallOfFame")
  HallOfFame.record(save).entered = true
  Runtime.emit("map.entered", { mapId = world.map and world.map.id })
  U.wait(120)
  ok(not runs.completed().hardcore, "an ended Nuzlocke does not complete HARDCORE")
  clearText()

  -- ------------------------------------------------------------ the HoF
  setRules({ challenge = "hardcore", randomizer = "wild", seed = 4242 })
  if exp and exp.capHeld then ok(exp.capHeld() ~= nil, "a new run holds LEVEL CAP again") end
  Runtime.emit("map.entered", { mapId = world.map and world.map.id })
  local lines = {}
  for _ = 1, 600 do
    U.wait(1)
    local line = worldText()
    if line and line ~= lines[#lines] then lines[#lines + 1] = line end
    if line then U.tap(game, "a") U.wait(2) end
    if #lines > 0 and not line and runs.completed().hardcore then
      U.wait(60)
      if not worldText() then break end
    end
  end
  local said = table.concat(lines, " | ")
  ok(said:find("HARDCORE run", 1, true) ~= nil, "the Hall of Fame line: %s", said)
  ok(said:find("NUZLOCKE run", 1, true) == nil, "... and no NUZLOCKE line")
  local c = runs.completed()
  ok(c.hardcore == true and c.nuzlocke == true, "both marked complete")
  if exp and exp.capHeld then ok(exp.capHeld() ~= nil, "a complete run keeps LEVEL CAP held") end

  -- ------------------------------------------------------------ RECORDS 2
  if records and records.marks then
    local got = {}
    for _, m in ipairs(records.marks()) do got[m.label] = m.met end
    ok(got.Hardcore == true and got.Nuzlocke == true, "RECORDS 2: Hardcore and Nuzlocke met")
    ok(got.Monotype == false and got.Inverse == false, "... the other runs not")
  else
    print("[hardcore] SKIP no Gleaming Records")
  end

  -- ------------------------------------------------------------ the card
  if card and card.open and (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") == "crystal" then
    if frontier and frontier.set then frontier.set(1234) end
    local player = save.player
    player.name, player.id, player.money = "GOLD", 31337, 48350
    local sc = card.open(game)
    U.wait(30)
    local last = card.last()
    local view = last and last.view or {}
    ok(view.seed == 4242, "the card's view has the seed (%s)", tostring(view.seed))
    local CV = card.CardView
    local cl = CV.lines(view)
    ok(cl[#cl][1] == "Seed" and cl[#cl][2] == "04242", "Seed last: %s", cl[#cl] and tostring(cl[#cl][2]) or "?")
    local lowest = 0
    for _, d in ipairs(last.list or {}) do
      if d.small and d.y and d.y > lowest and d.y < CV.LICENCE_END then lowest = d.y end
    end
    ok(lowest + 7 <= CV.LICENCE_END, "the last line ends inside the licence (y %d, %d lines)", lowest, #cl)
    shot("card-seed", true)
    if sc and game.stack:top() == sc then game.stack:pop() end
  end

  -- ------------------------------------------------------------ debug
  local debug = loader.exports.gleaming_debug
  if debug and debug.Debug then
    ok(debug.Debug.pages and debug.Debug.pages.gleaming_runs ~= nil, "the debug menu has the Runs tab")
  end
  finish()
end
