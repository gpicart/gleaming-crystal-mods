-- Gleaming Runs PR 3 in the real game: the challenges Monotype, Solo,
-- No Items and Inverse, on Crystal (or Gold or Silver, VERSION) from the
-- player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_runs/tests/drivers/challenges.lua
--
-- Each rule is set in the save's bucket the way the New Game screen
-- writes it, then:
--   * MONOTYPE FLYING: a Poke Ball at a wild Sentret is refused (not
--     spent), one at a Pidgey is thrown; a Sentret that joins the party
--     goes to the PC with its line; WITHDRAW refuses it;
--   * SOLO: the first battle's lead is the solo, the party list refuses
--     another Pokemon, Baton Pass finds nobody, only the solo is paid
--     experience (a bench EXP.SHARE gets nothing), a fainted solo leaves
--     nobody to fight;
--   * NO ITEMS: a Potion refused against a trainer, used against a wild
--     Pokemon;
--   * INVERSE: Fire on Grass x0.5, Normal on Ghost x2, and a real
--     Flamethrower on a Bellsprout is "not very effective";
--   * the Hall of Fame marks the run complete, with its line.
-- Shots in SHOT_DIR (challenges-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Bag = require("src.inventory.Bag")
local Boxes = require("src.core.gen2.Boxes")
local Battle = require("src.battle.gen2.Battle")
local Damage = require("src.battle.gen2.Damage")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[challenges] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local said = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[challenges] " .. said .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(90)  -- the line typed out whole
    U.shot(game, ("%s/challenges-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local runs = loader.exports.gleaming_runs
  if not ok(runs ~= nil and runs.challenges ~= nil, "Gleaming Runs is loaded with the challenges") then
    return finish()
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.pokemon.SENTRET, "the world booted") then return finish() end

  local function setRules(rules)
    loader.modSave.gleaming_runs = { rules = rules }
  end
  local dvs = { attack = 15, defense = 15, speed = 15, special = 15 }
  local function mk(species, level, moves, extra)
    local m = Mon.new(data, species, level, { dvs = extra and extra.dvs or dvs })
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    if moves then
      m.moves = {}
      for i, id in ipairs(moves) do m.moves[i] = { id = id, pp = 20, maxPp = 20 } end
    end
    for k, v in pairs(extra or {}) do if k ~= "dvs" then m[k] = v end end
    return m
  end
  local function count(id) return (save.inventory or {})[id] or 0 end
  local function screenUp()
    for _ = 1, 900 do
      local top = game.stack:top()
      if top and top.battle then return top end
      U.wait(1)
    end
  end
  local function toMenu(screen)
    for _ = 1, 1500 do
      if screen.phase == "menu" then return true end
      U.tap(game, "a")
      U.wait(2)
    end
    return false
  end
  local function inside(screen)
    for _, st in ipairs(game.stack.states or {}) do if st == screen then return true end end
    return game.stack:top() == screen
  end
  -- Out of the battle: run from a wild one, or the foe down for a trainer.
  local function leave(screen)
    for _ = 1, 900 do
      if not inside(screen) then return true end
      if screen.phase == "menu" then
        if screen.battle.wild then screen:submit({ kind = "run" }) else screen.battle.enemy.hp = 0 end
      end
      U.tap(game, "a")
      U.wait(2)
    end
    return false
  end
  local function wild(species, level)
    local foe = Mon.new(data, species, level, { wild = true })
    ok(world:startBattle({ wild = foe }), "a wild %s battle starts", species)
    local screen = screenUp()
    ok(screen ~= nil and toMenu(screen), "... at its menu")
    return screen
  end
  local function settle(frames)
    for _ = 1, frames or 60 do U.wait(1) end
  end
  -- The line the world shows now, if any (a text box on the stack or the
  -- world's own), its pages flattened.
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
  local function textUp() return worldText() ~= nil end

  -- ------------------------------------------------------------ MONOTYPE
  setRules({ challenge = "monotype", type = "FLYING" })
  ok(runs.on("monotype"), "MONOTYPE FLYING is on")
  local starter = mk("CYNDAQUIL", 50, { "EMBER" }, { dvs = { attack = 10, defense = 10, speed = 10, special = 10 } })
  save.party = { starter }
  Bag.add(save, "POKE_BALL", 5, data)
  settle(30)
  ok(loader.modSave.gleaming_runs.monotype and loader.modSave.gleaming_runs.monotype.starter ~= nil,
    "the first Pokemon is kept as the starter")
  ok(#save.party == 1, "the starter, a Fire type, stays in the party")

  local screen = wild("SENTRET", 3)
  local balls = count("POKE_BALL")
  screen:useItem("POKE_BALL")
  U.wait(4)
  ok(screen.phase == "refuse-menu" and tostring(screen.message):find("FLYING", 1, true) ~= nil,
    "a ball at Sentret is refused (%s)", tostring(screen.message))
  ok(count("POKE_BALL") == balls, "... and not spent (%d)", count("POKE_BALL"))
  shot("monotype-ball")
  toMenu(screen)
  leave(screen)
  settle(30)

  screen = wild("PIDGEY", 3)
  balls = count("POKE_BALL")
  screen:useItem("POKE_BALL")
  U.wait(4)
  ok(screen.phase ~= "refuse-menu" and count("POKE_BALL") == balls - 1, "a ball at Pidgey is thrown (%d left)",
    count("POKE_BALL"))
  leave(screen)
  settle(60)
  for _ = 1, 200 do
    if not textUp() then break end
    U.tap(game, "a") U.wait(3)
  end

  -- A Sentret joins the party (a gift, a trade): it goes to the PC.
  local before = Boxes.count(save, save.currentBox or 1)
  local gift = mk("SENTRET", 5, nil, { dvs = { attack = 3, defense = 5, speed = 7, special = 9 } })
  save.party[#save.party + 1] = gift
  local line
  for _ = 1, 120 do
    U.wait(1)
    line = worldText()
    if line and line:find("PC", 1, true) then break end
  end
  ok(line and line:find("SENTRET went to", 1, true) ~= nil, "the gift's line: %s", tostring(line))
  local inParty = false
  for _, m in ipairs(save.party) do if m == gift then inParty = true end end
  ok(not inParty, "Sentret left the party")
  shot("monotype-gift")
  for _ = 1, 60 do
    if not textUp() then break end
    U.tap(game, "a") U.wait(3)
  end
  local box = Boxes.box(save, save.currentBox or 1)
  ok(#box == before + 1 and box[#box] == gift, "Sentret is in the current box")
  local okW, reason = Boxes.canWithdraw(save, save.currentBox or 1, #box)
  ok(okW == false and tostring(reason):find("FLYING", 1, true) ~= nil, "WITHDRAW refuses it (%s)", tostring(reason))

  -- ------------------------------------------------------------ SOLO
  setRules({ challenge = "solo" })
  local soloDvs = { attack = 14, defense = 13, speed = 12, special = 11 }
  local solo = mk("TYPHLOSION", 50, { "FLAMETHROWER" }, { dvs = soloDvs })
  local bench = mk("PIDGEY", 30, { "TACKLE" }, { item = "EXP_SHARE" })
  save.party = { solo, bench }
  screen = wild("RATTATA", 10)
  local soloId = loader.modSave.gleaming_runs.solo
  ok(soloId ~= nil and runs.Challenges.find(save.party, soloId) == 1, "the first battle's lead is the solo")
  screen:openParty(false)
  U.wait(10)
  local list = game.stack:top()
  ok(list ~= screen and list.onChoose ~= nil, "the party list opens")
  list.onChoose(2, bench)
  U.wait(10)
  local refused = list.itemResult and list.itemResult.text
  ok(refused and refused:find("SOLO", 1, true) ~= nil, "Pidgey is refused (%s)", tostring(refused))
  shot("solo-party")
  for _ = 1, 40 do
    if game.stack:top() == screen then break end
    U.tap(game, "b") U.wait(4)
  end
  toMenu(screen)
  local record = Battle.moveEffectRecordFor(screen.battle.data, "EFFECT_BATON_PASS")
  local index = screen.battle.playerIndex
  record.run(screen.battle, screen.battle.player)
  screen.battle:takeEvents()
  ok(screen.battle.playerIndex == index and bench.hp > 0, "Baton Pass finds nobody to pass to (bench HP %d)", bench.hp)

  local soloExp, benchExp = solo.experience, bench.experience
  local crystal = Mon.experienceGain(data.pokemon.RATTATA, 10, 1, false, {})
  screen:submit({ kind = "move", move = "FLAMETHROWER", index = 1 })
  for _ = 1, 3000 do
    if not inside(screen) then break end
    U.tap(game, "a") U.wait(2)
  end
  settle(30)
  ok(solo.experience - soloExp == crystal, "the solo is paid Crystal's whole %d (%d)", crystal,
    solo.experience - soloExp)
  ok(bench.experience == benchExp, "the bench's EXP.SHARE gets nothing (%d)", bench.experience - benchExp)
  solo.hp = 0
  ok(Battle.firstHealthy(save.party) == nil, "a fainted solo: nobody left to fight")
  solo.hp = solo.maxHp
  ok(Battle.firstHealthy({ mk("RATTATA", 3) }) == 1, "another party answers as Crystal's")

  -- ------------------------------------------------------------ NO ITEMS
  setRules({ challenge = "noItems" })
  local lead = mk("CYNDAQUIL", 20, { "EMBER" })
  lead.hp = 10
  save.party = { lead }
  Bag.add(save, "POTION", 3, data)
  local trainer = {
    class = 1, classId = "YOUNGSTER", memberId = "JOEY",
    name = "YOUNGSTER JOEY", trainerName = "JOEY", className = "YOUNGSTER",
    party = { Mon.new(data, "RATTATA", 4) }, baseMoney = 12,
  }
  ok(world:startBattle({ trainer = trainer }), "a trainer battle starts")
  screen = screenUp()
  ok(screen and toMenu(screen), "... at its menu")
  local potions = count("POTION")
  screen:useItem("POTION")
  U.wait(4)
  ok(screen.phase == "refuse-menu" and tostring(screen.message):find("No items", 1, true) ~= nil,
    "a Potion is refused against a trainer (%s)", tostring(screen.message))
  ok(count("POTION") == potions and lead.hp == 10, "... not spent, no HP")
  shot("noitems-trainer")
  toMenu(screen)
  leave(screen)
  settle(60)
  for _ = 1, 200 do
    if not textUp() then break end
    U.tap(game, "a") U.wait(3)
  end
  screen = wild("RATTATA", 3)
  screen:useItem("POTION")
  U.wait(4)
  ok(screen.phase ~= "refuse-menu", "a Potion is no problem against a wild Pokemon (%s)", tostring(screen.phase))
  leave(screen)
  settle(30)

  -- ------------------------------------------------------------ INVERSE
  setRules({ challenge = "inverse" })
  save.party = { mk("TYPHLOSION", 50, { "FLAMETHROWER" }) }
  screen = wild("BELLSPROUT", 30)
  local chart = screen.battle.data.type_chart.matchups
  ok(Damage.typeMultiplier("FIRE", { "GRASS" }, chart) == 5, "Fire on Grass is x0.5")
  ok(Damage.typeMultiplier("NORMAL", { "GHOST" }, chart) == 20, "Normal on Ghost is x2")
  ok(Damage.typeMultiplier("GROUND", { "FLYING" }, chart) == 20, "Ground on Flying is x2")
  ok(Damage.typeMultiplier("FIRE", { "GRASS" }, data.type_chart.matchups) == 20, "the game's own chart is untouched")
  screen:submit({ kind = "move", move = "FLAMETHROWER", index = 1 })
  local seen, notVery, shotDone = "", false, false
  for _ = 1, 3000 do
    if not inside(screen) then break end
    local m = screen.message and tostring(screen.message) or ""
    if m ~= seen then
      seen = m
      if m:lower():find("not very", 1, true) then
        notVery = true
        if not shotDone then shot("inverse-not-very") shotDone = true end
      end
    end
    U.tap(game, "a") U.wait(2)
    if screen.phase == "menu" then leave(screen) end
  end
  ok(notVery, "Flamethrower on Bellsprout is not very effective")
  settle(30)

  -- ------------------------------------------------------------ the HoF
  local HallOfFame = require("src.core.gen2.HallOfFame")
  HallOfFame.record(save).entered = true
  require("src.mods.Runtime").emit("map.entered", { mapId = world.map and world.map.id })
  line = nil
  for _ = 1, 300 do
    U.wait(1)
    line = worldText()
    if line and line:find("complete", 1, true) then break end
  end
  ok(line and line:find("INVERSE run", 1, true) ~= nil, "the Hall of Fame line: %s", tostring(line))
  ok(runs.completed().inverse == true, "INVERSE is marked complete")
  shot("hof")
  finish()
end
