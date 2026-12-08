-- Gleaming Exp PR 1 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_exp/tests/drivers/exp.lua
--
-- Checks: the mod loaded with EXP RATE 100% and EXP SHARE HELD; at each
-- rate (100%, 75%, 50%, 25%) a Typhlosion defeats a wild Rattata 10 in a
-- real battle, with a real move, and is paid Crystal's amount times the
-- rate, floored; the battle's line says the same number.  Then, with two
-- Pokemon on the bench, EXP SHARE HELD (the bench gets nothing), PARTY
-- (half, one line for the rest) and REDUCED (a quarter).  Screenshots in
-- SHOT_DIR (exp-<rate>.png, share-<mode>.png).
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

  local function setShare(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_exp = loader.modOptions.gleaming_exp or {}
    loader.modOptions.gleaming_exp.expShare = value
  end
  ok(exports.share() == "held", "EXP SHARE starts at HELD")

  -- A real battle: Typhlosion (and `bench`, Pokemon that never fight)
  -- defeats a wild Rattata 10 with Flamethrower.  Returns the lead, the
  -- bench, every battle line seen (newlines as spaces), and whether the
  -- shot `shotName` was written (at the first line holding `shotAt`).
  local function fight(tag, benchSpecies, shotName, shotAt)
    local lead = Mon.new(data, "TYPHLOSION", 50, { dvs = dvs })
    Mon.stampOT(save, lead)
    lead.moves = { { id = "FLAMETHROWER", pp = 15, maxPp = 15 } }
    lead.hp = lead.maxHp
    local party, bench = { lead }, {}
    for _, species in ipairs(benchSpecies or {}) do
      local mon = Mon.new(data, species, 30, { dvs = dvs })
      Mon.stampOT(save, mon)
      mon.hp = mon.maxHp
      party[#party + 1] = mon
      bench[#bench + 1] = mon
    end
    save.party = party
    local foe = Mon.new(data, "RATTATA", 10, { wild = true })
    ok(world:startBattle({ wild = foe }), "%s: a wild Rattata battle starts", tag)
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then screen = top break end
    end
    local lines, shot = {}, false
    if ok(screen ~= nil, "%s: the battle opened", tag) then
      for _ = 1, 600 do
        if screen.phase == "menu" then break end
        U.tap(game, "a")
        U.wait(2)
      end
      screen:submit({ kind = "move", move = "FLAMETHROWER", index = 1 })
      local seen = ""
      for frame = 1, 6000 do
        if game.stack:top() ~= screen then break end
        local message = screen.message and tostring(screen.message) or ""
        if message ~= "" and message ~= seen then
          seen = message
          local line = message:gsub("[\n\v]", " ")
          lines[#lines + 1] = line
          if not shot and line:find(shotAt, 1, true) then
            U.wait(150)
            shot = U.still(game, ("%s/%s.png"):format(out, shotName))
          end
        end
        if frame % 8 == 0 then U.tap(game, "a") end
        U.wait(1)
      end
      ok(game.stack:top() ~= screen, "%s: the battle ended", tag)
    end
    U.wait(30)
    return lead, bench, lines, shot
  end

  local function find(lines, text)
    for _, line in ipairs(lines) do
      if line:find(text, 1, true) then return line end
    end
    return nil
  end

  local growth = Mon.growthFor(data, data.pokemon.TYPHLOSION.growthRate)
  for _, percent in ipairs({ 100, 75, 50, 25 }) do
    setRate(percent)
    local tag = percent .. "%"
    local lead, _, lines, shot = fight(tag, nil, "exp-" .. percent, "EXP")
    local want = percent == 100 and crystal or math.max(1, math.floor(crystal * percent / 100))
    local gained = lead.experience - Mon.experienceForLevel(growth, 50)
    ok(gained == want, "%s: Typhlosion was paid %d (Crystal %d)", tag, gained, crystal)
    local line = find(lines, "EXP")
    ok(line ~= nil and line:find(tostring(want), 1, true) ~= nil, "%s: the line says it: %s", tag, tostring(line))
    ok(shot, "%s: shot exp-%d.png", tag, percent)
  end
  setRate(100)

  -- EXP SHARE: the lead fights, Chikorita and Cyndaquil (level 30) never do.
  local function statTotal(mon)
    local n = 0
    for _, v in pairs(mon.statExp or {}) do n = n + (tonumber(v) or 0) end
    return n
  end
  for _, case in ipairs({ { "held", 0 }, { "party", math.max(1, math.floor(crystal / 2)) },
                          { "reduced", math.max(1, math.floor(crystal / 4)) } }) do
    local mode, restWant = case[1], case[2]
    setShare(mode)
    local tag = "EXP SHARE " .. mode:upper()
    local lead, bench, lines, shot = fight(tag, { "CHIKORITA", "CYNDAQUIL" }, "share-" .. mode,
      mode == "held" and "EXP" or "team gained EXP")
    local leadPaid = lead.experience - Mon.experienceForLevel(growth, 50)
    ok(leadPaid == crystal, "%s: the fighter is paid Crystal's whole %d (%d)", tag, crystal, leadPaid)
    for _, mon in ipairs(bench) do
      local g = Mon.growthFor(data, data.pokemon[mon.species] and data.pokemon[mon.species].growthRate)
      local paid = mon.experience - Mon.experienceForLevel(g, 30)
      ok(paid == restWant, "%s: %s on the bench is paid %d (want %d)", tag, mon.species, paid, restWant)
    end
    local rest = find(lines, "rest of your")
    if mode == "held" then
      ok(rest == nil, "%s: no line for the rest", tag)
      ok(statTotal(bench[1]) == 0, "%s: the bench earns no stat experience", tag)
    else
      ok(rest ~= nil, "%s: the line: %s", tag, tostring(rest))
      ok(statTotal(bench[1]) > 0, "%s: the bench earns stat experience / EVs (%d)", tag, statTotal(bench[1]))
    end
    ok(shot, "%s: shot share-%s.png", tag, mode)
  end
  setShare("held")
  setRate(100)
  finish()
end
