-- Gleaming Scaling PRs 1 and 2 in the real game: Crystal from the player's own
-- ROM, the mod loaded by gen1recomp's loader, trainer battles opened from
-- the game's own trainer table.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_scaling/tests/drivers/scaling.lua
--
-- Checks: the mod loaded; with a party at level 30, LEVEL SCALING BOSSES
-- raises Falkner to 32 and leaves a Youngster alone; ALL raises the
-- Youngster to 25 with his new level's moves; the rival's Cherrygrove
-- battle keeps Crystal's levels; his second battle goes up; OFF gives
-- Crystal's levels back; SCALE FROM PARTY+BOX reads a boxed level 60.
-- PR 2: Falkner's Pidgey and Joey's Rattata evolve on the way (Joey's with
-- Raticate's moves); at reference 60 Bugsy's three evolve (Scyther a
-- Scizor); and every trainer of Crystal's table at
-- reference 100 under ALL builds with real species (Red's and the
-- Pokefans' Pikachu kept), printed as a summary.
-- Screenshots of the battles in SHOT_DIR (scaling-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Trainers = require("src.world.gen2.Trainers")
local Runtime = require("src.mods.Runtime")
local Scaling = require("mods.gleaming_scaling.src.Scaling")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[scaling] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[scaling] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_scaling
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.trainers, "the Crystal world booted") then return finish() end

  local function setOption(key, value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_scaling = loader.modOptions.gleaming_scaling or {}
    loader.modOptions.gleaming_scaling[key] = value
  end

  -- The member `id` of a class's roster, through the game's own lookup.
  local function record(classId, memberId)
    local class = data.trainers.classes[classId]
    if not class then return nil end
    for i, row in pairs(class.trainers or {}) do
      if row.id == memberId then return Trainers.lookup(data.trainers, class.index, i), row end
    end
    return nil
  end
  local function levels(party)
    local t = {}
    for i, mon in ipairs(party or {}) do t[i] = tostring(mon.level) end
    return table.concat(t, ",")
  end
  local function moveIds(mon)
    local t = {}
    for i, m in ipairs(mon and mon.moves or {}) do t[i] = m.id end
    return table.concat(t, ",")
  end

  -- Opens the battle, reads the team the battle fights with, shoots it and
  -- ends it (the foe's team fainted).
  local function fight(classId, memberId, shot)
    local rec, row = record(classId, memberId)
    if not ok(rec ~= nil, "%s %s is in Crystal's trainer table", classId, memberId) then return nil end
    for _, mon in ipairs(save.party) do mon.hp = mon.maxHp end
    world:startScriptedBattle(rec, nil, function() end)
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then screen = top break end
    end
    if not ok(screen ~= nil, "%s's battle opened", memberId) then return nil end
    local party = {}
    for i, mon in ipairs(screen.battle.enemyParty or {}) do
      party[i] = { level = mon.level, moves = mon.moves, hp = mon.hp, maxHp = mon.maxHp, species = mon.species }
    end
    if shot then
      for _ = 1, 400 do
        if screen.phase == "menu" then break end
        U.tap(game, "a")
        U.wait(2)
      end
      U.wait(10)
      U.shot(game, out .. "/scaling-" .. shot .. ".png")
    end
    for _ = 1, 2000 do
      if game.stack:top() ~= screen then break end
      if screen.phase == "menu" then
        for _, m in ipairs(screen.battle.enemyParty or {}) do m.hp = 0 end
        screen.battle.enemy.hp = 0
      end
      U.tap(game, "a")
      U.wait(2)
    end
    ok(game.stack:top() ~= screen, "%s's battle ended", memberId)
    U.wait(20)
    return party, row
  end

  save.party = { Mon.new(data, "TYPHLOSION", 30), Mon.new(data, "PIDGEOTTO", 30), Mon.new(data, "GEODUDE", 30) }
  for _, mon in ipairs(save.party) do Mon.stampOT(save, mon) end
  save.boxes = {}

  setOption("levelScaling", "bosses")
  setOption("scaleFrom", "party")
  local falkner, row = fight("FALKNER", "FALKNER1", "falkner-bosses")
  if falkner then
    local rom = {}
    for i, r in ipairs(row.party) do rom[i] = tostring(r.level) end
    print("[scaling] Falkner in Crystal: " .. table.concat(rom, ","))
    ok(falkner[#falkner].level == 32, "BOSSES: Falkner's highest is reference + 2 (%s)", levels(falkner))
    local raise = falkner[1].level - row.party[1].level
    ok(raise > 0 and falkner[#falkner].level - row.party[#row.party].level == raise,
      "every Pokemon up by the same amount (%d)", raise)
    ok(falkner[1].species == "PIDGEOTTO", "Falkner's Pidgey evolved on the way (%s)", tostring(falkner[1].species))
    ok(falkner[#falkner].hp == falkner[#falkner].maxHp, "at full health (%d/%d)",
      falkner[#falkner].hp or -1, falkner[#falkner].maxHp or -1)
    local given = {}
    for i, id in ipairs(row.party[#row.party].moves or {}) do given[i] = id end
    if #given > 0 then
      ok(moveIds(falkner[#falkner]) == table.concat(given, ","), "Falkner's given moves are kept (%s)",
        moveIds(falkner[#falkner]))
    end
  end
  local joey = fight("YOUNGSTER", "JOEY1")
  if joey then ok(levels(joey) == "4", "BOSSES: Youngster Joey keeps level 4 (%s)", levels(joey)) end

  setOption("levelScaling", "all")
  joey = fight("YOUNGSTER", "JOEY1", "joey-all")
  if joey then
    ok(levels(joey) == "25", "ALL: Joey's Rattata at reference - 5 (%s)", levels(joey))
    ok(joey[1].species == "RATICATE", "and evolved into Raticate (%s)", tostring(joey[1].species))
    local def = data.pokemon[joey[1].species]
    local want = {}
    for i, m in ipairs(Mon.movesAtLevel(def, 25, data.moves)) do want[i] = m.id end
    ok(moveIds(joey[1]) == table.concat(want, ","), "with its level 25 moves (%s)", moveIds(joey[1]))
  end
  local rival = fight("RIVAL1", "RIVAL1_1_CHIKORITA", "rival-cherrygrove")
  if rival then
    ok(levels(rival) == "5", "the rival's Cherrygrove battle keeps Crystal's level 5 (%s)", levels(rival))
  end
  local rival2 = fight("RIVAL1", "RIVAL1_2_CHIKORITA")
  if rival2 then
    ok(rival2[#rival2].level >= 32, "his Azalea battle goes up (%s)", levels(rival2))
  end

  setOption("levelScaling", "off")
  falkner = fight("FALKNER", "FALKNER1")
  if falkner then ok(levels(falkner) == "7,9", "OFF: Falkner's Crystal levels (%s)", levels(falkner)) end

  setOption("levelScaling", "bosses")
  save.boxes = { { Mon.new(data, "ONIX", 60) } }
  falkner = fight("FALKNER", "FALKNER1")
  if falkner then ok(falkner[#falkner].level == 32, "SCALE FROM PARTY: the box is not read (%s)", levels(falkner)) end
  setOption("scaleFrom", "boxes")
  falkner = fight("FALKNER", "FALKNER1", "falkner-boxes")
  if falkner then
    ok(falkner[#falkner].level == 42, "SCALE FROM PARTY+BOX: reference 40 (60, 30, 30), Falkner to 42 (%s)",
      levels(falkner))
  end

  -- Reference 60: Bugsy and Red.
  save.boxes = {}
  setOption("scaleFrom", "party")
  setOption("levelScaling", "bosses")
  for _, mon in ipairs(save.party) do
    mon.level = 60
    Mon.refreshStats(mon, data)
  end
  local bugsy = fight("BUGSY", "BUGSY1", "bugsy-evolved")
  if bugsy then
    local names = {}
    for i, mon in ipairs(bugsy) do names[i] = mon.species end
    local got = table.concat(names, ",")
    ok(got == "BUTTERFREE,BEEDRILL,SCIZOR", "Bugsy's team evolved: %s (%s)", got, levels(bugsy))
  end

  -- Every trainer in Crystal's table, reference 100, ALL: built through the
  -- hook with no battle.  Each evolution printed once.
  setOption("levelScaling", "all")
  for _, mon in ipairs(save.party) do mon.level = 100 end
  local teams, evolved, bad, seen, kept = 0, 0, 0, {}, 0
  for classId, class in pairs(data.trainers.classes) do
    for i, member in pairs(class.trainers or {}) do
      local rec = Trainers.lookup(data.trainers, class.index, i)
      local party = rec and Trainers.party(data, rec)
      if party and #party > 0 then
        party = Runtime.call("trainer.party", function(_, _, p) return p end, classId, member.id, party) or party
        teams = teams + 1
        for _, mon in ipairs(party) do
          if not data.pokemon[mon.species] or mon.name ~= data.pokemon[mon.species].name then bad = bad + 1 end
          local keep = Scaling.NEVER_EVOLVE[classId]
          if keep and mon.gleamingRaisedFrom then
            if keep[mon.gleamingEvolvedFrom or ""] then bad = bad + 1 end
            if keep[mon.species] then kept = kept + 1 end
          end
          if mon.gleamingEvolvedFrom then
            evolved = evolved + 1
            local key = mon.gleamingEvolvedFrom .. " -> " .. mon.species
            seen[key] = (seen[key] or 0) + 1
          end
        end
      end
    end
  end
  local keys = {}
  for k in pairs(seen) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do print(("[scaling] evolved %s x%d"):format(k, seen[k])) end
  ok(teams > 400 and evolved > 0, "all of Crystal's trainers at reference 100: %d teams, %d Pokemon evolved",
    teams, evolved)
  ok(kept > 0, "Red's and the Pokefans' raised Pikachu stay Pikachu (%d kept)", kept)
  ok(bad == 0, "every raised Pokemon is a real species with its own name (%d wrong)", bad)
  finish()
end
