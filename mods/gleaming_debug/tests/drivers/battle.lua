-- Gleaming Debug's battles, switches and "Copy a trainer's team" in the
-- real game (plan, PR 3): Crystal from the player's own ROM, the menu
-- driven with the pad.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_debug/tests/drivers/battle.lua
--
-- Checks: the Battle page and its tabs; Falkner's battle opens from the
-- Bosses tab, and after a loss the player stands where they were, with the
-- party, the money and the flags as before; the Wild tab's level, moves
-- and shiny reach the wild Pokemon; the three switches (no encounter rolls,
-- a wall walked through, a trainer's sight ignored); "Copy a trainer's
-- team" makes the party Falkner's.  Screenshots of every page
-- (battle-*.png in SHOT_DIR).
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
  local function shot(name) ok(U.shot(game, out .. "/" .. name), "shot %s", name) end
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
  -- START, DEBUG, the root.
  local opened = false
  local function openDebug()
    for _ = 1, 30 do
      if top() and top().items then break end
      tapWait("start", 10)
    end
    -- The cursor stays where it was (wBattleAndStartSavedMenuItem): up
    -- from the first row the first time, DEBUG already after that.
    if not opened then tapWait("up", 8) end
    opened = true
    tapWait("a", 10)
    return top() and top().screenId == "GleamingDebugList" and top() or nil
  end
  -- The battle screen, at its menu.
  local function battleScreen()
    local screen
    for _ = 1, 900 do
      U.wait(1)
      local t = top()
      if t and t.battle then screen = t break end
    end
    if not screen then return nil end
    for _ = 1, 900 do
      if screen.phase == "menu" then break end
      U.tap(game, "a")
      U.wait(2)
    end
    return screen
  end
  -- Ends the battle with `outcome` and waits for the overworld.
  local function endBattle(screen, outcome)
    screen.battle.outcome = outcome
    screen:finishBattle()
    for _ = 1, 900 do
      U.wait(1)
      if not (top() and top().battle) and not game.world.battleActive then break end
    end
    U.wait(30)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_debug
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map, "the Crystal world booted") then return finish() end

  local a, b = Mon.new(data, "CYNDAQUIL", 30), Mon.new(data, "PIDGEY", 20)
  Mon.stampOT(save, a)
  Mon.stampOT(save, b)
  save.party = { a, b }
  save.player.money = 4321
  local mapBefore, xBefore, yBefore = world.map.id, world.player.cellX, world.player.cellY

  -- ---------------------------------------------------------- Battle, Bosses
  local root = openDebug()
  if not ok(root, "the debug menu is open") then return finish() end
  ok(labels(root):find("Battle, Switches", 1, true), "Battle and Switches on the root (%s)", labels(root))
  shot("battle-0-root.png")
  goTo("Battle")
  tapWait("a", 10)
  local page = top()
  ok(page.title == "Battle" and #page.tabs == 3, "the Battle page, three tabs (%s)", table.concat(page.tabs or {}, ","))
  print("[battle] bosses: " .. labels(page))
  ok(labels(page):find("Leader Falkner", 1, true) and labels(page):find("Elite Four Karen", 1, true)
    and labels(page):find("Champion Lance", 1, true), "the bosses' tab has Falkner, Karen and Lance")
  shot("battle-1-bosses.png")
  tapWait("select")
  print("[battle] trainers: " .. labels(top()):sub(1, 300))
  ok(labels(top()):find("Youngster", 1, true), "the trainers' tab")
  shot("battle-2-trainers.png")
  tapWait("select")
  ok(labels(top()) == "Party after, Species, Level, Moves, Shiny, Fight", "the wild tab (%s)", labels(top()))
  tapWait("select")
  ok(goTo("Leader Falkner"), "Falkner is a row")
  tapWait("a", 10)
  local screen = battleScreen()
  if not ok(screen ~= nil, "Falkner's battle is up") then return finish() end
  ok(screen.battle.trainer and screen.battle.trainer.classId == "FALKNER", "against Falkner (%s)",
    tostring(screen.battle.trainer and screen.battle.trainer.classId))
  shot("battle-3-falkner.png")
  -- The battle changes things; a loss puts them back.
  a.hp, a.level = 1, 31
  save.player.money = 0
  endBattle(screen, "lose")
  ok(not (top() and top().battle), "the battle is over")
  ok(world.map.id == mapBefore and world.player.cellX == xBefore and world.player.cellY == yBefore,
    "a loss leaves the player where they stood (%s %d,%d)", tostring(world.map.id), world.player.cellX,
    world.player.cellY)
  ok(a.hp == a.maxHp and a.level == 30 and save.party[1] == a, "the party as before (%d/%d Lv %d)", a.hp, a.maxHp,
    a.level)
  ok(save.player.money == 4321, "the money as before (%d)", save.player.money)
  shot("battle-4-after.png")

  -- ---------------------------------------------------------- Battle, Wild
  openDebug()
  goTo("Battle")
  tapWait("a", 10)
  tapWait("select") tapWait("select")
  goTo("Level")
  tapWait("a", 10)
  for _ = 1, 3 do tapWait("left") end   -- 50 -> 20
  tapWait("a", 10)
  goTo("Moves")
  tapWait("a", 10)
  ok(top().title == "Moves" and labels(top()):find("Move 1", 1, true), "the wild moves' page (%s)", labels(top()))
  goTo("Move 1")
  tapWait("a", 10)
  tapWait("select")
  ok(goTo("Surf"), "Surf on the All tab")
  tapWait("a", 10)
  shot("battle-5-wild-moves.png")
  tapWait("b", 10)
  goTo("Shiny")
  tapWait("a", 10)
  shot("battle-6-wild.png")
  goTo("Fight")
  tapWait("a", 10)
  screen = battleScreen()
  if not ok(screen ~= nil, "the wild battle is up") then return finish() end
  local wild = screen.battle.enemy
  ok(wild.species == "PIKACHU" and wild.level == 20, "a wild Pikachu Lv 20 (%s Lv %s)", tostring(wild.species),
    tostring(wild.level))
  ok(wild.moves[1].id == "SURF", "it knows Surf first (%s)", tostring(wild.moves[1].id))
  ok(Mon.vanillaShiny(wild.dvs), "it is shiny")
  U.wait(30)
  shot("battle-7-wild-fight.png")
  endBattle(screen, "win")
  ok(not (top() and top().battle) and #save.party == 2, "back on the map, the party of two")

  -- ---------------------------------------------------------- Switches
  root = openDebug()
  goTo("Switches")
  tapWait("a", 10)
  ok(top().title == "Switches" and #top().rows == 3, "the switches' page (%s)", labels(top()))
  for i = 1, 3 do
    top().index = i
    tapWait("a", 6)
  end
  ok(labels(root) and top().rows[1].value == "On" and top().rows[3].value == "On", "all three on")
  shot("battle-8-switches.png")
  local Switches = require("mods.gleaming_debug.src.Switches")
  ok(Switches.count() == 3, "three on")
  ok(world:tryWildEncounter() == false, "no wild encounter")
  ok(world:checkTrainerBattle() == false, "no trainer sees the player")
  game.stack:clear()
  U.wait(10)
  -- A wall beside the player: the player walks into it.
  local map, px, py = world.map, world.player.cellX, world.player.cellY
  local dirs = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
  local wallDir
  for _, dir in ipairs({ "up", "left", "right", "down" }) do
    local d = dirs[dir]
    if map:inBounds(px + d[1], py + d[2]) and not map:isWalkable(px + d[1], py + d[2]) then wallDir = dir break end
  end
  if not wallDir then
    -- Find a walkable cell with a wall above it and stand there.
    for y = 2, map.heightCells - 2 do
      for x = 1, map.widthCells - 2 do
        if not wallDir and map:isWalkable(x, y) and not map:isWalkable(x, y - 1) then
          world:warpToMapId(map.id, x, y, "up")
          wallDir = "up"
        end
      end
    end
    U.wait(60)
    px, py = world.player.cellX, world.player.cellY
  end
  if ok(wallDir ~= nil, "a wall beside the player (%s)", tostring(wallDir)) then
    local d = dirs[wallDir]
    U.hold(game, wallDir, 24)
    U.wait(20)
    local mx, my = world.player.cellX - px, world.player.cellY - py
    ok((d[1] ~= 0 and mx * d[1] >= 1 and my == 0) or (d[2] ~= 0 and my * d[2] >= 1 and mx == 0),
      "the player walked through the wall (%d,%d -> %d,%d)", px, py, world.player.cellX, world.player.cellY)
    shot("battle-9-in-the-wall.png")
  end
  Switches.reset()

  -- ---------------------------------------------------------- Copy a team
  openDebug()
  goTo("Party")
  tapWait("a", 10)
  ok(goTo("Copy a trainer's team"), "the party's page has Copy a trainer's team (%s)", labels(top()))
  tapWait("a", 10)
  ok(top().title == "Copy a team", "the copy's page")
  shot("battle-10-copy.png")
  ok(goTo("Leader Falkner"), "Falkner is a row")
  tapWait("a", 10)
  ok(#save.party == 2 and save.party[1].species == "PIDGEY" and save.party[2].species == "PIDGEOTTO",
    "the party is Falkner's (%s, %s)", tostring(save.party[1] and save.party[1].species),
    tostring(save.party[2] and save.party[2].species))
  ok(save.party[2].hp == save.party[2].maxHp and save.party[2].otId == save.player.id, "healed, the player's")
  tapWait("b", 10)
  shot("battle-11-copied.png")
  finish()
end
