-- Gleaming Abilities wave 3 (pull request 6) in the real game.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_abilities/tests/drivers/wave3.lua
--
-- A wild battle: Politoed (Drizzle, its hidden slot) against a Yanma (Speed
-- Boost).  Checks: Drizzle's line and the rain after "Go!"; one turn of
-- Growl; at the turn's end the rain goes on and the Yanma's Speed is +1
-- with its line.  Then a Porygon (Trace) against a wild Snubbull
-- (Intimidate): Trace copies Intimidate and uses it.  Shots in SHOT_DIR
-- (wave3-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[wave3] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[wave3] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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

  local function battle(wild)
    ok(world:startBattle({ wild = wild }), "a wild %s battle starts", wild.species)
    for _ = 1, 900 do
      local top = game.stack:top()
      if top and top.battle then return top end
      U.wait(1)
    end
  end
  -- Plays the box until the menu, keeping every line seen.
  local function toMenu(screen, tag)
    local seen, shot = {}, false
    for f = 1, 3000 do
      if screen.phase == "menu" and f > 30 then break end
      local text = screen.message
      if type(text) == "string" and seen[#seen] ~= text then
        seen[#seen + 1] = text
        if tag and not shot and text:find(tag, 1, true) then
          U.wait(45); U.shot(game, ("%s/wave3-%s.png"):format(out, tag:gsub("%W", ""):lower())); shot = true
        end
      end
      if f % 40 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    return table.concat(seen, " | "):gsub("[\n\v]", " ")
  end

  save.party = { mk("POLITOED", 30, 3, { "GROWL" }) }
  local yanma = Mon.new(data, "YANMA", 20, { wild = true })
  yanma.abilitySlot = 1
  local screen = battle(yanma)
  if not ok(screen ~= nil, "the battle screen is up") then return finish() end
  local opening = toMenu(screen, "Drizzle!")
  local go = opening:find("Go!", 1, true)
  local drizzle = opening:find("Drizzle!", 1, true)
  ok(go and drizzle and go < drizzle, "Drizzle's line after Go! (%s)", opening)
  ok(screen.battle.weather == "rain", "it rains (%s)", tostring(screen.battle.weather))
  -- One turn: FIGHT, the first move.
  U.tap(game, "a"); U.wait(20); U.tap(game, "a")
  local turn = toMenu(screen, "Speed Boost!")
  ok(turn:find("Speed Boost!", 1, true) ~= nil, "Speed Boost's line at the turn's end (%s)", turn)
  ok(screen.battle.stages.enemy.speed == 1, "Yanma's Speed +1 (%s)", tostring(screen.battle.stages.enemy.speed))
  ok(screen.battle.weather == "rain", "the rain goes on")
  screen.battle:endBattle("draw")
  for _ = 1, 600 do
    local top = game.stack:top()
    if not (top and top.battle) then break end
    if _ % 30 == 0 then U.tap(game, "a") end
    U.wait(1)
  end
  U.wait(60)

  save.party = { mk("PORYGON", 30, 1, { "TACKLE" }) }
  local snub = Mon.new(data, "SNUBBULL", 20, { wild = true })
  snub.abilitySlot = 1
  screen = battle(snub)
  if not ok(screen ~= nil, "the second battle is up") then return finish() end
  local t = toMenu(screen, "traced")
  ok(t:find("traced the foe's", 1, true) ~= nil, "Trace's line (%s)", t)
  ok(ab.active(screen.battle, screen.battle.player) == "INTIMIDATE", "Porygon has Intimidate now")
  ok(screen.battle.stages.enemy.attack == -1 and screen.battle.stages.player.attack == -1,
    "both Attacks at -1 (%s/%s)", tostring(screen.battle.stages.player.attack),
    tostring(screen.battle.stages.enemy.attack))
  U.shot(game, out .. "/wave3-trace-menu.png")
  finish()
end
