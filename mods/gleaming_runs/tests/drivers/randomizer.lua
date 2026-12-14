-- Gleaming Runs PR 4 in the real game: RANDOMIZER.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_runs \
--     tools/driver.sh mods/gleaming_runs/tests/drivers/randomizer.lua
--   (VERSION=gold GOLD_ROM=... or VERSION=silver SILVER_ROM=... the same)
--
-- Off (a save without rules): Route 29's grass, Elm's balls and Falkner's
-- team are the game's.  Then NEW GAME on the Run rules screen with
-- RANDOMIZER ALL and seed 01234, saved and loaded: Route 29's slots are the
-- seed's mapping of the game's, 500 rolls through the engine's
-- World:rollEncounter only meet mapped species, Elm's three balls show,
-- cry, name and give the mapped starters and Elm asks with the new name and
-- type, and Falkner's team is mapped, at the same levels, with the new
-- species' moves.  A real battle with Falkner starts (shot).  Another save
-- with WILD and the same seed: the same grass, Crystal's Falkner, Crystal's
-- balls.  Back to a save without rules: everything is the game's again.
-- Shots in SHOT_DIR (randomizer-<n>-<name>.png).
local U = require("tests.drivers.util")
local Encounter = require("src.battle.gen2.Encounter")
local Trainers = require("src.world.gen2.Trainers")
local BattleCore = require("src.battle.gen2.Battle")

local SEED = 1234

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local version = (require("src.core.GameVersion").get()) or os.getenv("GLEAMING_DRIVER_VERSION") or "crystal"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[randomizer] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[randomizer] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(12)
    U.shot(game, ("%s/randomizer-%s-%d-%s.png"):format(out, version, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local runs = loader and loader.exports and loader.exports.gleaming_runs
  if not ok(runs ~= nil, "Gleaming Runs is loaded (%s)", version) then return finish() end
  local data = game.data

  -- ---------------------------------------------------------- what we read
  local function grassSpecies()
    local set, list = {}, {}
    for _, tod in pairs(data.gen2Encounters.grass.ROUTE_29.slots) do
      for _, slot in ipairs(tod) do
        if not set[slot.species] then set[slot.species] = true list[#list + 1] = slot.species end
      end
    end
    table.sort(list)
    return set, list
  end
  local function falkner()
    local world = game.world
    local record = world:trainerParty(1, 1)
    local trainer = { class = record.class, classId = record.classId, memberId = record.id, name = record.name,
      trainerName = record.name, className = record.className, party = Trainers.party(data, record),
      baseMoney = record.baseMoney, attributes = record.attributes, items = record.items }
    local b = BattleCore.new({ data = data, party = {}, save = game.save, trainer = trainer, battleType = 1 })
    return b.enemyParty, trainer
  end
  local function teamText(team)
    local t = {}
    for _, mon in ipairs(team) do
      local moves = {}
      for _, m in ipairs(mon.moves or {}) do moves[#moves + 1] = m.id end
      t[#t + 1] = ("%s L%d [%s]"):format(mon.species, mon.level, table.concat(moves, " "))
    end
    return table.concat(t, ", ")
  end
  local BALLS = { "CHIKORITA", "CYNDAQUIL", "TOTODILE" }
  -- The rows found while the balls are still the game's (afterwards their
  -- gifts no longer name a starter).
  local lab
  local function balls()
    lab = lab or runs.Lab.collect(data)
    local out2 = {}
    for _, id in ipairs(BALLS) do
      local ball = lab and lab.balls[id]
      local got = {}
      for _, h in ipairs(ball and ball.holders or {}) do
        got[#got + 1] = h.args and h.row.args[1] or h.row[h.field]
      end
      out2[id] = { numbers = got, ask = ball and ball.ask and data.gen2Text[ball.ask] }
    end
    return out2
  end
  local function allAre(list, n2)
    if #list == 0 then return false end
    for _, v in ipairs(list) do if v ~= n2 then return false end end
    return true
  end

  -- ---------------------------------------------------------- off
  ok(runs.rules() == nil and runs.mapping() == nil, "the boot save has no rules: no mapping")
  local importSet, importList = grassSpecies()
  print("[randomizer] Route 29 as imported: " .. table.concat(importList, " "))
  local falknerOff = falkner()
  print("[randomizer] Falkner as imported: " .. teamText(falknerOff))
  local ballsOff = balls()
  for _, id in ipairs(BALLS) do
    ok(allAre(ballsOff[id].numbers, data.pokemon[id].index), "%s's ball is %s's (%d rows)", id, id,
      #ballsOff[id].numbers)
  end

  -- ---------------------------------------------------------- a new game
  local Save = require("src.core.gen2.Save")
  local function newGame(mode)
    game:showMainMenu()
    U.wait(30)
    game:newGame()
    U.wait(20)
    local screen = game.stack:top()
    if not ok(screen and screen.screenId == "GleamingRunsRules", "NEW GAME opens the Run rules screen") then
      return false
    end
    local function go(id)
      for i, row in ipairs(screen:visible()) do
        if row.id == id then screen.index = i screen:ensureVisible() return true end
      end
      return false
    end
    go("gleaming_runs.randomizer")
    U.tap(game, "right") U.wait(4)
    if mode == "all" then U.tap(game, "right") U.wait(4) end
    -- The seed, digit by digit: 01234.
    go("gleaming_runs.seed")
    U.tap(game, "a") U.wait(4)
    local want = ("%05d"):format(SEED)
    for at = 1, 5 do
      local have = tonumber(runs.Rules.seedText(screen.rules().seed):sub(at, at))
      local digit = tonumber(want:sub(at, at))
      for _ = 1, (digit - have) % 10 do U.tap(game, "up") U.wait(3) end
      if at < 5 then U.tap(game, "right") U.wait(3) end
    end
    U.tap(game, "a") U.wait(4)
    ok(screen.rules().randomizer == mode and screen.rules().seed == SEED, "RANDOMIZER %s, seed %s (%s)",
      mode:upper(), want, tostring(screen.rules().seed))
    shot(mode .. "-screen")
    go("cancel") U.tap(game, "a") U.wait(30)
    ok(game:writeSave() ~= false, "the game saved")
    local back = Save.load(game.save.version, game.data)
    if not ok(back ~= nil, "the save reads back") then return false end
    game:continueGame(back)
    U.wait(120)
    return true
  end

  if not newGame("all") then return finish() end
  local r = runs.rules()
  ok(r and r.randomizer == "all" and r.seed == SEED, "the loaded save: ALL %s", tostring(r and r.seed))
  local map = runs.mapping()
  if not ok(map ~= nil, "a mapping") then return finish() end
  ok(runs.randomized("MEWTWO") == "MEWTWO", "legendaries stay")

  -- Wild.
  local allSet, allList = grassSpecies()
  print("[randomizer] Route 29 under ALL 01234: " .. table.concat(allList, " "))
  local mapped = true
  for species in pairs(importSet) do if not allSet[map[species] or species] then mapped = false end end
  ok(mapped, "Route 29's grass is the seed's mapping of the game's")
  local changed = 0
  for species in pairs(allSet) do if not importSet[species] then changed = changed + 1 end end
  ok(changed > 0, "%d of its species are new to Route 29", changed)
  local world = game.world
  local onlyMapped, rolled = true, 0
  world.map = world.map or {}
  for _ = 1, 500 do
    local saved = world.map.id
    world.map.id = "ROUTE_29"
    local enc = world:rollEncounter("wild", "grass", { grass = data.gen2Encounters.grass }, function(t, ctx)
      return Encounter.grassSlot(t, ctx.mapId, ctx.daytime, nil)
    end)
    world.map.id = saved
    if enc then
      rolled = rolled + 1
      if not allSet[enc.species] then onlyMapped = false end
    end
  end
  ok(rolled > 0 and onlyMapped, "%d rolls on Route 29 meet only the mapped species", rolled)

  -- Elm's balls.
  local ballsAll = balls()
  for _, id in ipairs(BALLS) do
    local to = map[id] or id
    ok(allAre(ballsAll[id].numbers, data.pokemon[to].index), "%s's ball holds %s", id, to)
    local ask = ballsAll[id].ask or ""
    ok(ask:find(data.pokemon[to].name, 1, true) ~= nil and not ask:find(id, 1, true),
      "Elm asks about %s (%q)", to, ask)
  end

  -- Falkner.
  local team = falkner()
  print("[randomizer] Falkner under ALL 01234: " .. teamText(team))
  local same = #team == #falknerOff
  local swapped = true
  for i, mon in ipairs(team) do
    local was = falknerOff[i]
    if not was or mon.level ~= was.level then same = false end
    if was and mon.species ~= (map[was.species] or was.species) then swapped = false end
  end
  ok(same, "Falkner keeps his team's size and levels")
  ok(swapped, "each of Falkner's Pokemon is the mapping of his own")
  local moveOk = true
  for _, mon in ipairs(team) do
    local learn = {}
    for _, e in ipairs(data.pokemon[mon.species].levelMoves or {}) do learn[e.move] = true end
    for _, m in ipairs(mon.moves or {}) do if not learn[m.id] then moveOk = false end end
  end
  ok(moveOk, "their moves are the new species' own")

  -- A real battle with him, in Violet's gym, with a Pokemon to fight.
  local Mon = require("src.battle.gen2.Mon")
  game.save.party = { Mon.new(data, "GEODUDE", 12) }
  world:warpToMapId("VIOLET_GYM", 5, 4, "up")
  U.wait(200)
  local _, trainer = falkner()
  trainer.party = Trainers.party(data, world:trainerParty(1, 1))
  ok(world:startBattle({ trainer = trainer, battleType = 1 }, function() end), "a battle with Falkner starts")
  local screen
  for _ = 1, 900 do
    local top = game.stack:top()
    if top and top.battle then screen = top break end
    U.wait(1)
  end
  if ok(screen ~= nil, "the battle screen is up") then
    for f = 1, 2000 do
      if screen.phase == "menu" then break end
      if f % 40 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    local enemy = screen.battle and screen.battle.enemy
    ok(enemy and enemy.species == team[1].species, "he sends out %s", tostring(enemy and enemy.species))
    shot("falkner")
    while game.stack:top() and game.stack:top().battle do game.stack:pop() end
  end
  U.wait(30)

  -- WILD, the same seed: the grass, not Falkner nor the balls.
  if not newGame("wild") then return finish() end
  local wildSet = grassSpecies()
  local sameGrass = true
  for s in pairs(allSet) do if not wildSet[s] then sameGrass = false end end
  ok(sameGrass, "WILD with the same seed: the same Route 29")
  local wildTeam = falkner()
  ok(wildTeam[1] and wildTeam[1].species == falknerOff[1].species, "WILD: Falkner's own team (%s)",
    teamText(wildTeam))
  local ballsWild = balls()
  ok(allAre(ballsWild.CHIKORITA.numbers, data.pokemon.CHIKORITA.index), "WILD: Elm's balls are the game's")

  -- A save without rules: the game's again.
  game.save = Save.newGame({ data = game.data })
  game:adoptSave(game.save)
  U.wait(10)
  runs.mapping()  -- the refresh a map, a roll or a battle would do
  local offSet = grassSpecies()
  local restored = true
  for s in pairs(importSet) do if not offSet[s] then restored = false end end
  ok(restored and runs.mapping() == nil, "no rules: Route 29 is the game's again")
  finish()
end
