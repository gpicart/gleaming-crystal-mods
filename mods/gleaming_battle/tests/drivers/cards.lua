-- Gleaming Battle PR 1 in the real game: Crystal from the player's own ROM,
-- the mods loaded by gen1recomp's loader, Gmarc's Gen 2 Voxel Mod beside
-- them (another author's mod, unpacked from its own Release, never
-- committed here).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_battle/tests/drivers/cards.lua <voxel mod folder>
--
-- PR 2 adds the move box (its tab with the category from gleaming_split,
-- the type, power and accuracy; a move with no PP greyed) and the weather
-- chip for each weather.
--
-- Checks, in a 3D battle: the cards replace the voxel mod's HP boxes (the
-- mod's own HUD draw is the one replaced, and the screen's status HUD is
-- itself again after it), at the battle menu, in the move list, with a
-- status on each side and a shiny foe; a trainer's balls before its first
-- send-out; BATTLE HUD CRYSTAL gives the voxel mod's own HUD back; the flat
-- screen draws no card.  A 16:9 window as well as the default.  Shots in SHOT_DIR (battle-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[battle] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[battle] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_battle
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local voxel = loader and loader.mods and loader.mods.gmarcs_gen2_voxel_mod
  local voxelOk = voxel ~= nil and voxel.state == "loaded"
  if not ok(voxelOk, "the voxel mod is installed (%s)", tostring(voxel and voxel.state)) then
    return finish()
  end
  local exports = loader.exports.gleaming_battle
  ok(exports and exports.on() == true, "BATTLE HUD is GLEAMING by default")
  ok(exports and exports.installed == true, "the cards are in place over the voxel mod's HUD")
  if not exports then return finish() end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local Pipelines = require("src.render.Pipelines")
  local function setHud(value)
    loader.modOptions.gleaming_battle = loader.modOptions.gleaming_battle or {}
    loader.modOptions.gleaming_battle.hud = value
  end

  local n = 0
  -- Cards drawn over a few frames, then the shot.
  local function shoot(name)
    n = n + 1
    U.wait(3)
    local before = exports.drawn()
    U.wait(20)
    local drawn = exports.drawn() - before
    U.shot(game, ("%s/battle-%d-%s.png"):format(out, n, name))
    return drawn
  end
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
  local function leave(screen)
    screen.battle.enemy.hp = 0
    for _ = 1, 900 do
      local inside = false
      for _, st in ipairs(game.stack.states or {}) do if st == screen then inside = true end end
      if not inside then return end
      U.tap(game, "a")
      U.wait(2)
    end
  end

  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  local lead = mk("CYNDAQUIL", 14)
  lead.nickname = nil
  -- A physical, a special and a status move, and one that never misses.
  lead.moves = {
    { id = "TACKLE", pp = 35, maxPp = 35 }, { id = "EMBER", pp = 25, maxPp = 25 },
    { id = "SMOKESCREEN", pp = 20, maxPp = 20 }, { id = "SWIFT", pp = 20, maxPp = 20 },
  }
  save.party = { lead, mk("PIDGEOTTO", 17) }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  Pipelines.setLevel("voxel", 1)
  U.wait(60)

  -- A wild battle in 3D.
  local wild = Mon.new(data, "SENTRET", 6, { wild = true, shiny = true })
  ok(world:startBattle({ wild = wild }), "a wild battle starts")
  local screen = screenUp()
  if not ok(screen ~= nil, "the battle screen is up") then return finish() end
  ok(toMenu(screen), "reached the battle menu")
  U.wait(90)
  ok(screen:bgMode() == "voxel", "the battle is staged in 3D (%s)", tostring(screen:bgMode()))
  ok(shoot("menu") >= 2, "the two cards are drawn at the menu")
  ok(screen:statusHUDVisible() == true, "the screen's own status HUD answers as before")
  ok(rawget(screen, "statusHUDVisible") == nil, "nothing of this mod's left on the screen")

  screen.battle.enemy.status = "poison"
  screen.battle.player.status = "burn"
  if screen.shownStatus then screen.shownStatus.enemy, screen.shownStatus.player = "poison", "burn" end
  screen.battle.player.hp = math.floor(screen.battle.player.maxHp / 3)
  if screen.shownHp then screen.shownHp.player = screen.battle.player.hp end
  loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
  loader.modOptions.gleaming_comforts.statTags = true
  if screen.battle.stages then
    screen.battle.stages.enemy.attack = 2
    screen.battle.stages.enemy.speed = -1
    screen.battle.stages.player.defense = 1
  end
  ok(shoot("status") >= 2, "with a status on each side and the player at a third of its HP")
  ok(exports.drawsHud(screen) == true, "Gleaming Comforts is told to leave its stat tags off the cards")

  -- INFO (PR 3): the chip at the menu, START opens the panel, B closes it.
  local function infoCheck(where, scr)
    local chipBefore = exports.chipDrawn()
    U.wait(20)
    ok(exports.chipDrawn() > chipBefore, "%s: the START Info chip on the menu", where)
    scr.battle.weather, scr.battle.weatherTurns = "rain", 3
    scr.battle.enemy.volatile = scr.battle.enemy.volatile or {}
    scr.battle.enemy.volatile.confuseCount = 2
    scr.battle.enemy.volatile.leechSeed = true
    scr.battle.screens.player.reflect = 3
    U.tap(game, "start")
    U.wait(10)
    ok(exports.infoOpen(scr) == true, "%s: START opens the INFO panel", where)
    local before = exports.infoDrawn()
    shoot(where .. "-info")
    ok(exports.infoDrawn() > before, "%s: the panel is drawn", where)
    U.tap(game, "a")
    U.wait(10)
    ok(exports.infoOpen(scr) == false and scr.phase == "menu", "%s: A closes it, back on the menu", where)
    scr.battle.weather, scr.battle.weatherTurns = nil, 0
    scr.battle.enemy.volatile.confuseCount, scr.battle.enemy.volatile.leechSeed = nil, nil
    scr.battle.screens.player.reflect = nil
  end
  -- Gleaming Comforts' LAST ITEM remembers a POTION, three in the bag.
  loader.modSave.gleaming_comforts = loader.modSave.gleaming_comforts or {}
  loader.modSave.gleaming_comforts.lastBattleItem = "POTION"
  save.inventory = save.inventory or {}
  save.inventory.POTION = 3
  local quickBefore = exports.quickDrawn()
  local buttonsBefore = exports.buttonsDrawn()
  U.wait(10)
  ok(exports.buttonsDrawn() > buttonsBefore, "3d: the menu as the coloured buttons")
  -- Gleaming Comforts (SELECT's item) and Gleaming Split (the category
  -- mark) are for Crystal only: on Gold and Silver they are not there.
  local function loaded(id)
    local e = loader.mods and loader.mods[id]
    return e ~= nil and e.state == "loaded"
  end
  local comforts, hasSplit = loaded("gleaming_comforts"), loaded("gleaming_split")
  if comforts then ok(exports.quickDrawn() > quickBefore, "3d: SELECT's item beside them") end
  ok(rawget(screen, "bottomUIVisible") == nil, "the screen's own bottom answers as before")
  U.tap(game, "right")
  U.wait(10)
  ok(screen.menuIndex == 2, "the engine's cursor moves over the buttons")
  shoot("buttons-pokemon")
  U.tap(game, "left")
  U.wait(10)
  infoCheck("3d", screen)

  U.tap(game, "a")
  for _ = 1, 60 do
    if screen.phase == "moves" then break end
    U.wait(1)
  end
  ok(screen.phase == "moves", "the move list is open")
  loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
  loader.modOptions.gleaming_comforts.effectiveness = true
  local movesBefore = exports.movesDrawn()
  ok(shoot("moves") >= 2, "the cards stay over the move list")
  ok(exports.movesDrawn() > movesBefore, "the move box is drawn as a card")
  ok(screen:bottomUIVisible() == true and rawget(screen, "bottomUIVisible") == nil,
    "the screen's own bottom answers as before")
  ok(exports.drawsMoveBox(screen) == true, "gleaming_split is told this mod draws the move box")
  -- The cursor on the second move (EMBER is not learnt by level 14: give
  -- the lead a few moves of different kinds).
  local split = loader.exports.gleaming_split
  if hasSplit then
    ok(split and split.mark ~= nil, "gleaming_split is installed with its mark (%s)", tostring(split ~= nil))
  end
  U.tap(game, "down")
  U.wait(10)
  ok(screen.moveIndex == 2, "the cursor on the second move")
  shoot("moves-second")
  screen.battle.player.moves[1].pp = 0
  U.wait(5)
  shoot("moves-no-pp")
  screen.battle.player.moves[1].pp = 35
  U.tap(game, "b")
  U.wait(20)

  -- The weather chip at the menu.
  local weatherBefore = exports.weatherDrawn()
  for _, w in ipairs({ "rain", "sun", "sandstorm", "hail" }) do
    screen.battle.weather = w
    shoot("weather-" .. w)
  end
  ok(exports.weatherDrawn() - weatherBefore >= 4, "the weather square drawn for rain, sun, sandstorm and hail")
  screen.battle.weather = nil

  -- A wide window: the player's card stays at the right, over the menu.
  love.window.setMode(1280, 720, { resizable = true })
  if love.resize then love.resize(1280, 720) end
  U.wait(10)
  ok(shoot("wide") >= 2, "the cards in a 16:9 window")
  love.window.setMode(1024, 768, { resizable = true })
  if love.resize then love.resize(1024, 768) end
  U.wait(10)

  setHud("crystal")
  ok(shoot("crystal") == 0, "BATTLE HUD CRYSTAL: no card, the voxel mod's own HUD")
  setHud("gleaming")
  ok(shoot("gleaming-again") >= 2, "and GLEAMING again at once")
  leave(screen)
  U.wait(60)

  -- A trainer: the balls before the send-out.
  local trainer = {
    class = 1, classId = "YOUNGSTER", memberId = "JOEY",
    name = "YOUNGSTER JOEY", trainerName = "JOEY", className = "YOUNGSTER",
    party = { Mon.new(data, "RATTATA", 4), Mon.new(data, "PIDGEY", 5) },
    baseMoney = 12,
  }
  ok(world:startBattle({ trainer = trainer }), "a trainer battle starts")
  local tscreen = screenUp()
  if ok(tscreen ~= nil, "the trainer battle screen is up") then
    local balls = false
    for _ = 1, 900 do
      if tscreen.ballRows and tscreen.ballRows.enemy and tscreen:statusHUDVisible() then balls = true break end
      U.wait(1)
    end
    if ok(balls, "the trainer's balls are up") then
      local before = exports.drawn()
      U.wait(10)
      ok(exports.drawn() > before, "drawn as a card")
      U.shot(game, ("%s/battle-%d-%s.png"):format(out, n + 1, "trainer-balls"))
      n = n + 1
    end
    ok(toMenu(tscreen), "the trainer battle reaches its menu")
    U.wait(60)
    ok(shoot("trainer") >= 2, "the trainer's Pokemon on a card")
    leave(tscreen)
    U.wait(60)
  end

  -- The flat screen: Crystal's HUD.
  Pipelines.setLevel("voxel", 0)
  U.wait(30)
  ok(world:startBattle({ wild = Mon.new(data, "GEODUDE", 5, { wild = true }) }), "a wild battle on the flat screen")
  local flat = screenUp()
  if ok(flat ~= nil and toMenu(flat), "its menu") then
    U.wait(60)
    ok(flat:bgMode() ~= "voxel", "not staged in 3D (%s)", tostring(flat:bgMode()))
    if flat.battle.stages then
      flat.battle.stages.enemy.attack = 1
      flat.battle.stages.player.defense = 1
    end
    local hudBefore = exports.hudDrawn()
    ok(shoot("flat") == 0, "no 3D card on the flat screen")
    ok(exports.hudDrawn() > hudBefore, "the flat screen's HP boxes are cards")
    infoCheck("flat", flat)
    local flatButtons = exports.buttonsDrawn()
    U.wait(10)
    ok(exports.buttonsDrawn() > flatButtons, "flat: the menu as the coloured buttons too")
    if comforts then ok(exports.quickDrawn() > quickBefore, "flat: SELECT's item over them") end
    shoot("flat-buttons")
    U.tap(game, "a")
    for _ = 1, 60 do
      if flat.phase == "moves" then break end
      U.wait(1)
    end
    ok(flat.phase == "moves", "the flat screen's move list is open")
    local before = exports.movesDrawn()
    shoot("flat-moves")
    ok(exports.movesDrawn() > before, "the move box is a card on the flat screen too")
    ok(exports.drawsMoveBox(flat) == true, "and the other mods are told so")
    U.tap(game, "b")
    U.wait(20)
    leave(flat)
  end

  finish()
end
