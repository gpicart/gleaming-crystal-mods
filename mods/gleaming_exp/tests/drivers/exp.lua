-- Gleaming Exp PR 1 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_exp/tests/drivers/exp.lua
--
-- Checks: the mod loaded with EXP RATE 100%; at each rate (100%, 75%, 50%,
-- 25%) a Typhlosion defeats a wild Rattata 10 in a real battle, with a real
-- move, and is paid Crystal's amount times the rate, floored; the battle's
-- line says the same number.  Screenshots of each line in SHOT_DIR
-- (exp-<rate>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[exp] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[exp] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_exp
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.pokemon and data.pokemon.RATTATA, "the Crystal world booted") then
    return finish()
  end
  local exports = loader.exports and loader.exports.gleaming_exp
  if not ok(exports ~= nil and exports.rate() == 100, "EXP RATE starts at 100%%") then return finish() end

  local function setRate(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_exp = loader.modOptions.gleaming_exp or {}
    loader.modOptions.gleaming_exp.expRate = value
  end

  local dvs = { attack = 15, defense = 15, speed = 15, special = 15 }
  local crystal = Mon.experienceGain(data.pokemon.RATTATA, 10, 1, false, {})
  print(("[exp] Crystal pays %d for a wild Rattata 10"):format(crystal))

  for _, percent in ipairs({ 100, 75, 50, 25 }) do
    setRate(percent)
    local lead = Mon.new(data, "TYPHLOSION", 50, { dvs = dvs })
    Mon.stampOT(save, lead)
    lead.moves = { { id = "FLAMETHROWER", pp = 15, maxPp = 15 } }
    lead.hp = lead.maxHp
    save.party = { lead }
    local before = lead.experience
    local foe = Mon.new(data, "RATTATA", 10, { wild = true })
    ok(world:startBattle({ wild = foe }), "%d%%: a wild Rattata battle starts", percent)
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then screen = top break end
    end
    if ok(screen ~= nil, "%d%%: the battle opened", percent) then
      for _ = 1, 600 do
        if screen.phase == "menu" then break end
        U.tap(game, "a")
        U.wait(2)
      end
      screen:submit({ kind = "move", move = "FLAMETHROWER", index = 1 })
      local seen, line, shot = "", nil, false
      for frame = 1, 6000 do
        if game.stack:top() ~= screen then break end
        local message = screen.message and tostring(screen.message) or ""
        if message ~= "" and message ~= seen then
          seen = message
          if message:find("EXP", 1, true) then
            line = message:gsub("\n", " ")
            if not shot then
              U.wait(150)
              shot = U.still(game, ("%s/exp-%d.png"):format(out, percent))
            end
          end
        end
        if frame % 8 == 0 then U.tap(game, "a") end
        U.wait(1)
      end
      ok(game.stack:top() ~= screen, "%d%%: the battle ended", percent)
      local want = percent == 100 and crystal or math.max(1, math.floor(crystal * percent / 100))
      local gained = lead.experience - before
      ok(gained == want, "%d%%: Typhlosion was paid %d (Crystal %d)", percent, gained, crystal)
      ok(line ~= nil and line:find(tostring(want), 1, true) ~= nil, "%d%%: the line says it: %s", percent,
        tostring(line))
      ok(shot, "%d%%: shot exp-%d.png", percent, percent)
    end
    U.wait(30)
  end
  setRate(100)
  finish()
end
