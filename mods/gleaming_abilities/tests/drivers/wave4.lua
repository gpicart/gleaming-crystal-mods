-- Gleaming Abilities PR 7 (wave 4) in the real game, with every mod of the
-- repository installed (Gleaming Moveset's wraps beside this mod's).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_abilities/tests/drivers/wave4.lua
--
-- Four wild battles, Gyarados or Rattata in front:
--   * Ditto with Imposter: after "Go!", it is drawn as a Ditto, then
--     transforms into Gyarados and has Intimidate;
--   * Weezing with Neutralizing Gas: no Intimidate, the gas line;
--   * Aerodactyl with Pressure: its line; Tackle spends two PP;
--   * Espeon with Magic Bounce: Rattata's Growl comes back to it.
-- Shots in SHOT_DIR (wave4-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[wave4] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[wave4] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader.mods.gleaming_abilities
  if not ok(entry and entry.state == "loaded", "the mod loaded") then return finish() end
  local ab = loader.exports.gleaming_abilities
  local data, save, world = game.data, game.save, game.world
  local function mk(sp, lv, slot, moves)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    m.abilitySlot = slot
    if moves then
      m.moves = {}
      for i, id in ipairs(moves) do m.moves[i] = { id = id, pp = 30, maxPp = 30 } end
    end
    return m
  end
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  -- Starts a wild battle and plays its opening to the menu, calling
  -- seen(text, screen) on every line shown.
  local function battle(wild, seen)
    ok(world:startBattle({ wild = wild }), "a wild %s battle starts", wild.species)
    local screen
    for _ = 1, 900 do
      local top = game.stack:top()
      if top and top.battle then screen = top break end
      U.wait(1)
    end
    if not ok(screen ~= nil, "the battle screen is up") then return nil end
    local last
    for f = 1, 3000 do
      if screen.phase == "menu" then break end
      local text = screen.message
      if type(text) == "string" and text ~= last then
        last = text
        print("[wave4] line: " .. text:gsub("[\n\v]", " "))
        if seen then seen(text, screen) end
      end
      if f % 40 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    ok(screen.phase == "menu", "reached the battle menu")
    return screen
  end

  -- FIGHT, the first move, and the turn played to the menu again.
  local function firstMove(screen, seen)
    U.tap(game, "a"); U.wait(30)
    U.tap(game, "a"); U.wait(30)
    local last
    for f = 1, 3000 do
      if screen.phase == "menu" or game.stack:top() ~= screen then break end
      local text = screen.message
      if type(text) == "string" and text ~= last then
        last = text
        print("[wave4] line: " .. text:gsub("[\n\v]", " "))
        if seen then seen(text, screen) end
      end
      if f % 40 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
  end

  local function run(screen)
    screen.battle:endBattle("run")
    for _ = 1, 600 do
      if game.stack:top() ~= screen then break end
      U.tap(game, "a")
      U.wait(5)
    end
    U.wait(60)
  end

  -- Imposter.
  save.party = { mk("GYARADOS", 30, 1) }
  local ditto = mk("DITTO", 25, 3)
  local goSeen, dittoShown, transformLine = false, false, false
  local screen = battle(ditto, function(text, s)
    if text:find("Go!", 1, true) then goSeen = true end
    if text:find("Imposter!", 1, true) then
      dittoShown = s.shownMon and s.shownMon.enemy and s.shownMon.enemy.species == "DITTO"
      U.shot(game, out .. "/wave4-imposter-line.png")
    end
    if text:lower():find("transformed", 1, true) then transformLine = goSeen end
  end)
  if screen then
    ok(dittoShown, "the Ditto is drawn as itself at its Imposter line")
    ok(transformLine, "it transforms after Go!")
    ok(ditto.species == "GYARADOS", "into Gyarados (%s)", tostring(ditto.species))
    ok(ab.active(screen.battle, ditto) == "INTIMIDATE", "with its Intimidate")
    U.shot(game, out .. "/wave4-imposter-menu.png")
    run(screen)
  end

  -- Neutralizing Gas.
  save.party = { mk("GYARADOS", 30, 1) }
  local gas, intimidate = false, false
  screen = battle(mk("WEEZING", 25, 2), function(text)
    if text:find("filled the area", 1, true) then gas = true; U.shot(game, out .. "/wave4-gas.png") end
    if text:find("Intimidate!", 1, true) then intimidate = true end
  end)
  if screen then
    ok(gas, "the gas line")
    ok(not intimidate and screen.battle.stages.enemy.attack == 0, "no Intimidate under the gas")
    run(screen)
  end

  -- Pressure.
  save.party = { mk("SNORLAX", 50, 1, { "TACKLE" }) }
  local pressure = false
  screen = battle(mk("AERODACTYL", 20, 2), function(text)
    if text:find("Pressure!", 1, true) then pressure = true; U.shot(game, out .. "/wave4-pressure.png") end
  end)
  if screen then
    ok(pressure, "Pressure's line")
    firstMove(screen)
    local pp = save.party[1].moves[1].pp
    ok(pp == 28, "Tackle spent two PP (%s)", tostring(pp))
    if game.stack:top() == screen then run(screen) end
  end

  -- Magic Bounce.
  save.party = { mk("RATTATA", 30, 1, { "GROWL" }) }
  screen = battle(mk("ESPEON", 20, 3))
  if screen then
    local bounced = false
    firstMove(screen, function(text)
      if text:find("bounced back", 1, true) then bounced = true; U.shot(game, out .. "/wave4-bounce.png") end
    end)
    ok(bounced, "the bounce line")
    ok(screen.battle.stages.player.attack == -1 and screen.battle.stages.enemy.attack == 0,
      "Growl came back (%s/%s)", tostring(screen.battle.stages.player.attack),
      tostring(screen.battle.stages.enemy.attack))
    if game.stack:top() == screen then run(screen) end
  end
  finish()
end
