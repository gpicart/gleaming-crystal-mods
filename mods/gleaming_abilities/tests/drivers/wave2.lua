-- Gleaming Abilities wave 2 (pull request 5) in the real game.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_abilities/tests/drivers/wave2.lua
--
-- Three wild battles with a Pikachu in front, each move chosen on the
-- battle screen:
--   * Thunder Wave at a hurt Jolteon: "Enemy JOLTEON's Volt Absorb!", it
--     heals, it is not paralyzed; then the Pikachu runs.
--   * Growl at a Tentacool: "Clear Body!", "Its stats were not lowered!",
--     its Attack stays 0.
--   * A Wobbuffet: RUN answers "Can't escape!" and the battle goes on (Shadow
--     Tag); with ABILITIES OFF the Pikachu gets away.
-- Shots in SHOT_DIR (wave2-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[wave2] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[wave2] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader.mods.gleaming_abilities
  if not ok(entry and entry.state == "loaded", "the mod loaded") then return finish() end
  local data, save, world = game.data, game.save, game.world
  local function setOn(v)
    loader.modOptions.gleaming_abilities = loader.modOptions.gleaming_abilities or {}
    loader.modOptions.gleaming_abilities.abilities = v
  end
  setOn(true)

  local lead = Mon.new(data, "PIKACHU", 40)
  Mon.stampOT(save, lead)
  lead.moves = { { id = "THUNDER_WAVE", pp = 20, maxPp = 20 }, { id = "GROWL", pp = 40, maxPp = 40 } }
  lead.hp = lead.maxHp
  lead.abilitySlot = 1
  save.party = { lead }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local function open(species, level)
    local foe = Mon.new(data, species, level, { wild = true })
    foe.abilitySlot = 1
    if not ok(world:startBattle({ wild = foe }), "a wild %s battle starts", species) then return nil end
    local screen
    for _ = 1, 900 do
      local top = game.stack:top()
      if top and top.battle then screen = top break end
      U.wait(1)
    end
    if not ok(screen ~= nil, "the battle screen is up") then return nil end
    for _ = 1, 900 do
      if screen.phase == "menu" then break end
      U.tap(game, "a")
      U.wait(2)
    end
    ok(screen.phase == "menu", "%s: the battle menu", species)
    return screen, foe
  end

  -- Plays one action; the lines seen until the menu comes back or the
  -- battle closes.  `shotAt`: the first line holding it is shot.
  local function act(screen, action, shotName, shotAt)
    screen:submit(action)
    local lines, seen = {}, ""
    for frame = 1, 4000 do
      if game.stack:top() ~= screen then break end
      if frame > 30 and screen.phase == "menu" then break end
      local message = screen.message and tostring(screen.message) or ""
      if message ~= "" and message ~= seen then
        seen = message
        local line = message:gsub("[\n\v]", " ")
        lines[#lines + 1] = line
        if shotName and shotAt and line:find(shotAt, 1, true) then
          U.wait(60)
          U.still(game, ("%s/wave2-%s.png"):format(out, shotName))
          shotName = nil
        end
      end
      if frame % 8 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    return table.concat(lines, " | ")
  end
  local function leave(screen)
    for _ = 1, 3 do
      if game.stack:top() ~= screen then break end
      act(screen, { kind = "run" })
    end
    for _ = 1, 300 do
      if game.stack:top() ~= screen then break end
      U.tap(game, "a")
      U.wait(2)
    end
    U.wait(60)
    return game.stack:top() ~= screen
  end

  -- Volt Absorb.
  local screen, foe = open("JOLTEON", 15)
  if not screen then return finish() end
  foe.hp = math.max(1, foe.maxHp - 20)
  local before = foe.hp
  local lines = act(screen, { kind = "move", move = "THUNDER_WAVE", index = 1 }, "volt-absorb", "Volt Absorb!")
  ok(lines:find("Volt Absorb!", 1, true) ~= nil, "Volt Absorb's line (%s)", lines)
  ok(foe.status == nil, "the Jolteon is not paralyzed")
  ok(foe.hp > before, "it healed (%d > %d)", foe.hp, before)
  ok(leave(screen), "the Pikachu runs")
  lead.hp, lead.status = lead.maxHp, nil

  -- Clear Body.
  screen, foe = open("TENTACOOL", 15)
  if not screen then return finish() end
  lines = act(screen, { kind = "move", move = "GROWL", index = 2 }, "clear-body", "not lowered")
  ok(lines:find("Clear Body!", 1, true) and lines:find("Its stats were not lowered!", 1, true),
    "Clear Body's lines (%s)", lines)
  ok(screen.battle.stages.enemy.attack == 0, "its Attack stays 0")
  ok(leave(screen), "the Pikachu runs")
  lead.hp, lead.status = lead.maxHp, nil

  -- Shadow Tag.
  screen, foe = open("WOBBUFFET", 10)
  if not screen then return finish() end
  lines = act(screen, { kind = "run" }, "shadow-tag", "escape")
  ok(lines:find("Can't escape!", 1, true) ~= nil and game.stack:top() == screen,
    "Shadow Tag: no escape (%s)", lines)
  setOn(false)
  ok(leave(screen), "ABILITIES OFF: the Pikachu gets away")
  setOn(true)
  finish()
end
