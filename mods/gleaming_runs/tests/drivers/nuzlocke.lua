-- Gleaming Runs PR 2 in the real game: the Nuzlocke.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_runs/tests/drivers/nuzlocke.lua
--
-- A save with the Nuzlocke on, on Route 29:
--   * the first wild Pokemon (Sentret) counts; a Master Ball catches it and
--     the naming screen opens with no YES/NO question (nuzlocke-1-naming);
--   * the second (Pidgey) is refused: the line in the battle's box, the
--     ball not spent (nuzlocke-2-refused);
--   * a shiny there may still be caught (its ball goes through);
--   * on Route 30 a Furret is a dupe of the caught Sentret (refused, the
--     map still free);
--   * a fainted party member is released after the battle, with its line on
--     the map (nuzlocke-3-gone) and its held item back in the bag;
--   * a loss with a boxed reserve: the party released, the boxed one joins;
--   * a loss with nobody left: "Your NUZLOCKE run has ended."
--     (nuzlocke-4-ended), the party kept, on("nuzlocke") false, OPTIONS
--     reads ENDED.
-- Shots in SHOT_DIR.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[nuzlocke] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[nuzlocke] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_runs
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local runs = loader.exports.gleaming_runs
  local world, data, save = game.world, game.data, game.save
  if not ok(runs and world and world.map and data, "the world booted") then return finish() end

  -- The rules, as START GAME writes them.
  loader.modSave.gleaming_runs = loader.modSave.gleaming_runs or {}
  loader.modSave.gleaming_runs.rules = { nuzlocke = true, challenge = "off", randomizer = "off", starter = "classic" }
  loader.modSave.gleaming_runs.nuzlocke = nil
  ok(runs.on("nuzlocke"), "the save's Nuzlocke is on")

  -- The lines shown on the map.
  local shown = {}
  local showText = world.showText
  world.showText = function(self, body, ...)
    shown[#shown + 1] = body
    return showText(self, body, ...)
  end

  save.pokedex = { seen = {}, caught = {} }
  save.inventory = save.inventory or {}
  save.inventory.POKE_BALL, save.inventory.MASTER_BALL = 10, 5
  local function newMon(species, level, extra)
    local m = Mon.new(data, species, level, extra or {})
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  local lead = newMon("TYPHLOSION", 60)
  save.party = { lead }
  save.boxes = {}
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  ok(world.map.id == "ROUTE_29", "on Route 29 (%s)", tostring(world.map.id))

  local function battle(foe)
    world:startBattle({ wild = foe })
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then screen = top break end
    end
    if not screen then return nil end
    for _ = 1, 900 do
      if screen.phase == "menu" and (screen.messageTimer or 0) <= 0 then break end
      U.tap(game, "a")
      U.wait(3)
    end
    U.wait(20)
    return screen
  end
  -- Back on the map, every line read.
  local function backToMap(button)
    for _ = 1, 2400 do
      if game.stack:top() == game.overworld and not (world.busy and world:busy()) and #runs.nuzlockePending() == 0 then
        break
      end
      U.tap(game, button or "a")
      U.wait(4)
    end
    U.wait(30)
  end
  local function lastShown(pattern)
    for i = #shown, 1, -1 do
      if tostring(shown[i]):find(pattern, 1, true) then return shown[i] end
    end
    return nil
  end
  local function rec() return loader.modSave.gleaming_runs.nuzlocke or {} end

  -- ------------------------------------------- the first: caught, named
  local screen = battle(Mon.new(data, "SENTRET", 3, { wild = true }))
  if not ok(screen ~= nil, "a wild Sentret battle opened") then return finish() end
  ok(screen.gleamingRunsVerdict == "counts", "the first on Route 29 counts (%s)", tostring(screen.gleamingRunsVerdict))
  screen:useItem("MASTER_BALL")
  local naming
  for i = 1, 1500 do
    U.wait(1)
    local top = game.stack:top()
    if top ~= screen and top ~= game.overworld and top and not top.battle then naming = top break end
    if screen.phase == "ask-nickname" then break end
    if i % 6 == 0 then U.tap(game, "a") end
  end
  ok(screen.phase ~= "ask-nickname", "no YES/NO question for the nickname")
  ok(naming ~= nil, "the naming screen opens by itself (%s)", tostring(naming and (naming.screenId or naming.name)))
  if naming then
    U.wait(20)
    U.shot(game, out .. "/nuzlocke-1-naming.png")
  end
  ok(save.pokedex.caught.SENTRET == true, "the Sentret is caught")
  backToMap("start")
  ok(rec().met and rec().met.ROUTE_29 == "SENTRET", "Route 29's catch: Sentret")

  -- ------------------------------------------- a hatched egg: named
  local egg = newMon("TOGEPI", 5)
  egg.isEgg, egg.eggSteps = true, 0
  save.party = { lead, egg }
  world:hatchEggs()
  local hatchNaming
  for i = 1, 1500 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.screenId and top.screenId:find("Nam") then hatchNaming = top break end
    if i % 6 == 0 then U.tap(game, "a") end
  end
  ok(hatchNaming ~= nil, "the hatch opens the naming screen with no question (%s)",
    tostring(hatchNaming and hatchNaming.screenId))
  if hatchNaming then U.shot(game, out .. "/nuzlocke-1b-hatch-naming.png") end
  backToMap("start")
  save.party = { lead }

  -- ------------------------------------------- the second: refused
  screen = battle(Mon.new(data, "PIDGEY", 3, { wild = true }))
  if ok(screen ~= nil, "a wild Pidgey battle opened") then
    ok(screen.gleamingRunsVerdict == "taken",
      "the second on Route 29: taken (%s)", tostring(screen.gleamingRunsVerdict))
    local balls = save.inventory.POKE_BALL
    screen:useItem("POKE_BALL")
    U.wait(4)
    ok(tostring(screen.message):find("SENTRET was", 1, true) ~= nil,
      "the refusal names Sentret (%q)", tostring(screen.message))
    U.wait(200)
    U.still(game, out .. "/nuzlocke-2-refused.png")
    ok(save.inventory.POKE_BALL == balls, "the ball is not spent (%s)", tostring(save.inventory.POKE_BALL))
    for _ = 1, 200 do
      if screen.phase == "menu" then break end
      U.wait(2)
    end
    U.tap(game, "a")
    for _ = 1, 200 do
      if screen.phase == "menu" then break end
      U.wait(2)
    end
    ok(screen.phase == "menu", "back to the battle menu, no turn taken (%s)", tostring(screen.phase))
    ok(save.pokedex.caught.PIDGEY ~= true, "no Pidgey caught")
    screen.battle.outcome = "run"
    screen:finishBattle()
    backToMap()
  end

  -- ------------------------------------------- a shiny: always
  local shiny = Mon.new(data, "HOOTHOOT", 3, { wild = true })
  shiny.dvs = { attack = 10, defense = 10, speed = 10, special = 10 }
  screen = battle(shiny)
  if ok(screen ~= nil, "a wild shiny Hoothoot battle opened") then
    ok(screen.gleamingRunsVerdict == "shiny", "a shiny: always (%s)", tostring(screen.gleamingRunsVerdict))
    screen.battle.outcome = "run"
    screen:finishBattle()
    backToMap()
  end

  -- ------------------------------------------- a dupe, Route 30
  world:warpToMapId("ROUTE_30", 7, 30, "up")
  U.wait(200)
  screen = battle(Mon.new(data, "FURRET", 6, { wild = true }))
  if ok(screen ~= nil, "a wild Furret battle opened on Route 30 (%s)", tostring(world.map.id)) then
    ok(screen.gleamingRunsVerdict == "dupe",
      "Sentret caught: Furret is a dupe (%s)", tostring(screen.gleamingRunsVerdict))
    ok(rec().met.ROUTE_30 == nil, "... and Route 30 is still free")
    screen:useItem("POKE_BALL")
    U.wait(4)
    ok(tostring(screen.message):find("already caught", 1, true) ~= nil,
      "the dupe's line (%q)", tostring(screen.message))
    screen.battle.outcome = "run"
    screen:finishBattle()
    backToMap()
  end

  -- ------------------------------------------- a fainted one is released
  local pidgey = newMon("PIDGEY", 5)
  pidgey.nickname = "WINGS"
  pidgey.item = "BERRY"
  save.party = { lead, pidgey }
  local berries = save.inventory.BERRY or 0
  screen = battle(Mon.new(data, "CATERPIE", 4, { wild = true }))
  if ok(screen ~= nil, "a wild Caterpie battle opened") then
    pidgey.hp = 0
    screen.battle.outcome = "run"
    screen:finishBattle()
    for _ = 1, 600 do
      if lastShown("WINGS") then break end
      U.wait(2)
    end
    U.wait(120)
    U.shot(game, out .. "/nuzlocke-3-gone.png")
    backToMap()
    ok(#save.party == 1 and save.party[1] == lead, "the fainted Pidgey left the party (%d)", #save.party)
    ok(lastShown("WINGS\nis gone...") ~= nil, "its line was shown")
    local fallen = runs.fallen()
    ok(fallen[#fallen] and fallen[#fallen].name == "WINGS", "it is in the memorial")
    ok((save.inventory.BERRY or 0) == berries + 1, "its Berry is back in the bag")
  end

  -- ------------------------------------------- a loss with a reserve
  local weak = newMon("PIDGEY", 2)
  weak.hp = 1
  local boxed = newMon("MAREEP", 5)
  save.party = { weak }
  save.boxes = { [1] = { boxed } }
  screen = battle(Mon.new(data, "RATICATE", 50, { wild = true }))
  if ok(screen ~= nil, "a wild Raticate battle opened (a loss)") then
    backToMap()
    ok(#save.party == 1 and save.party[1].species == "MAREEP", "the boxed Mareep joined (%s)",
      tostring(save.party[1] and save.party[1].species))
    ok(lastShown("MAREEP left") ~= nil, "... with its line")
    ok(runs.on("nuzlocke"), "the run goes on")
  end

  -- ------------------------------------------- a loss with nobody left
  save.party[1].hp = 1
  save.party[1].level = 2
  save.boxes = { [1] = {} }
  screen = battle(Mon.new(data, "RATICATE", 50, { wild = true }))
  if ok(screen ~= nil, "a second Raticate battle opened (the end)") then
    for _ = 1, 2400 do
      if lastShown("has ended") then break end
      U.tap(game, "a")
      U.wait(4)
    end
    U.wait(120)
    U.shot(game, out .. "/nuzlocke-4-ended.png")
    backToMap()
    ok(lastShown("Your NUZLOCKE run\nhas ended.") ~= nil, "the run has ended")
    ok(#save.party == 1, "the party is kept")
    ok(not runs.on("nuzlocke"), "on(\"nuzlocke\") is false now")
    ok(rec().ended ~= nil, "the record says when")
    screen = battle(Mon.new(data, "SPEAROW", 3, { wild = true }))
    if ok(screen ~= nil, "a wild battle after the end") then
      ok(screen.gleamingRunsVerdict == nil, "no verdict: a normal game")
      screen.battle.outcome = "run"
      screen:finishBattle()
      backToMap()
    end
  end
  finish()
end
