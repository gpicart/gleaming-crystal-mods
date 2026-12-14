-- Gleaming Scaling PRs 1 to 3 in the real game: Crystal from the player's own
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
-- PR 3, WILD SCALING at reference 50 on Crystal's own tables, through the
-- real hooks: Route 29's grass (OFF, ON, Sweet Scent), Route 41's water and
-- Super Rod, a Route 29 tree, a Route 40 rock, the contest, and every
-- `loadwildmon` row of Crystal's scripts (printed, raised or kept); a wild
-- battle against the raised rare slot.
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

  -- PR 3: WILD SCALING on Crystal's own tables, through the real hooks and
  -- the two patched engine functions.  Reference 50.
  local Encounter = require("src.battle.gen2.Encounter")
  local BugContest = require("src.core.gen2.BugContest")
  local World = require("src.world.gen2.World")
  setOption("levelScaling", "bosses")
  for _, mon in ipairs(save.party) do
    mon.level = 50
    Mon.refreshStats(mon, data)
  end
  local enc = world.encounters
  local function grassRolls(mapId, kind)
    local rolls = {}
    for slot = 1, 7 do
      local ctx = { mapId = mapId, terrain = "grass", kind = kind or "wild", daytime = "DAY",
        tables = enc, data = data }
      rolls[slot] = Runtime.call("encounter.roll", function(tables, c)
        local cell = tables.grass[c.mapId].slots.DAY[slot]
        return { species = cell.species, level = cell.level, slot = slot }
      end, enc, ctx)
    end
    return rolls
  end
  local function show(rolls)
    local t = {}
    for i, r in ipairs(rolls) do t[i] = r.species .. " " .. r.level end
    return table.concat(t, ", ")
  end
  -- The game's own Route 29 table (Crystal's, Gold's or Silver's): the
  -- claims are worked out from it, the species ones are Crystal's.
  local crystal = (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") == "crystal"
  setOption("wildScaling", false)
  local off = grassRolls("ROUTE_29")
  print("[scaling] Route 29 by day, OFF: " .. show(off))
  local plain = true
  for i, r in ipairs(off) do
    if r.level ~= enc.grass.ROUTE_29.slots.DAY[i].level then plain = false end
  end
  ok(plain, "WILD SCALING OFF: Route 29's own levels (%s)", show(off))
  if crystal then
    ok(off[3].level == 3 and off[3].species == "PIDGEY", "Crystal's Route 29 (%s)", show(off))
  end
  setOption("wildScaling", true)
  local on = grassRolls("ROUTE_29")
  print("[scaling] Route 29 by day, ON: " .. show(on))
  local top, offTop = 0, Scaling.highest(enc.grass.ROUTE_29.slots.DAY)
  for _, r in ipairs(on) do top = math.max(top, r.level) end
  ok(top == 40, "ON: Route 29's highest at reference - 10 (%d)", top)
  local same = true
  for i, r in ipairs(on) do
    if r.level ~= Scaling.wildLevel(off[i].level, offTop, 50) then same = false end
  end
  ok(same, "every slot by the same amount (%s)", show(on))
  if crystal then
    ok(on[1].level == 39 and on[3].level == 40, "Crystal's slots at 39 and 40 (%s)", show(on))
    ok(on[1].species == "PIDGEOTTO", "a common Pidgey at 39 is a Pidgeotto, Pidgeot only 10 levels late (%s)",
      on[1].species)
    ok(on[7].species ~= "HOPPIP", "the rare Hoppip at 40 evolved (%s)", on[7].species)
  end
  local scent = grassRolls("ROUTE_29", "sweet_scent")
  ok(scent[3].level == on[3].level, "Sweet Scent's roll goes up too (%d)", scent[3].level)

  -- Water: Route 41's.
  do
    local ctx = { mapId = "ROUTE_41", terrain = "water", kind = "wild", daytime = "DAY", tables = enc, data = data }
    local rolls = {}
    for slot = 1, 3 do
      rolls[slot] = Runtime.call("encounter.roll", function(tables, c)
        local cell = tables.water[c.mapId].slots[slot]
        return { species = cell.species, level = cell.level, slot = slot }
      end, enc, ctx)
    end
    print("[scaling] Route 41 surfing, ON: " .. show(rolls))
    local wtop = 0
    for _, r in ipairs(rolls) do wtop = math.max(wtop, r.level) end
    ok(wtop == 40, "water: Route 41's highest at 40 (%s)", show(rolls))
  end

  -- A rod: Route 41's Super Rod list (the ocean group).
  do
    local groups = enc.fishGroups
    local def = world.maps and world.maps.ROUTE_41
    local groupId = Encounter.fishGroupFor(enc, (def and def.fishGroup) or "FISHGROUP_OCEAN", nil)
    local group = groups[groupId]
    -- The engine's own link gets the whole group; the mod's hook the rod's list.
    local bite = Runtime.call("encounter.fishing", function(_, _, candidates)
      local first = (candidates.super or candidates)[1]
      return { species = first.species, level = first.level }
    end, "SUPER_ROD", "ROUTE_41", group,
      { fishGroup = groupId, encounters = enc, data = data, tod = "DAY", daytime = "DAY" })
    print(("[scaling] Super Rod on Route 41 (%s), ON: %s %d"):format(tostring(groupId), bite.species, bite.level))
    ok(bite.level > 40 - 10 and bite.level <= 40, "a rod's bite goes up to its list's raise (%d)", bite.level)
  end

  -- Headbutt (Route 29's trees) and Rock Smash (Route 40's rocks).
  do
    local i = 0
    local roll = Encounter.treeSlot(enc, "ROUTE_29", 0, 0, function() i = i + 1 return 0 end, { otId = 0 })
    ok(roll ~= nil and roll.level == 40, "Headbutt on Route 29: %s %s", roll and roll.species or "-",
      roll and roll.level or "-")
    local fake = setmetatable({ game = game, map = { id = "ROUTE_40" }, encounters = enc,
      rockmonRandom = function() return 0 end }, { __index = World })
    local index = fake:rockMonEncounter()
    local temp = fake.tempWildMon
    local name
    for k, d in pairs(data.pokemon) do if type(d) == "table" and d.index == index then name = k end end
    ok(temp ~= nil and temp.level == 40, "Rock Smash on Route 40: %s %s", tostring(name), temp and temp.level or "-")
  end

  -- The Bug-Catching Contest: from the top of its ranges, never evolved.
  do
    local roll = Runtime.call("encounter.roll", function(_, ctx) return BugContest.chooseWild(ctx.data) end,
      nil, { mapId = "NATIONAL_PARK_BUG_CONTEST", terrain = "grass", kind = "contest", data = data })
    print(("[scaling] contest, ON: %s %d"):format(roll.species, roll.level))
    ok(roll.level <= 40 and roll.level >= 29, "the contest's Pokemon go up (%s %d)", roll.species, roll.level)
  end

  -- The scripted battles: Crystal's own `loadwildmon` rows.
  do
    local idx = {}
    for k, d in pairs(data.pokemon) do if type(d) == "table" and d.index then idx[d.index] = k end end
    local rows, found = {}, {}
    for _, script in pairs(data.gen2Scripts or {}) do
      for _, cmd in pairs(type(script) == "table" and script or {}) do
        if type(cmd) == "table" and cmd.op == "loadwildmon" and not found[cmd] then
          found[cmd] = true
          rows[#rows + 1] = cmd
        end
      end
    end
    local raised, unchanged = {}, {}
    for _, cmd in ipairs(rows) do
      local got
      Runtime.call("script.command", function(_, _, _, r) got = r.level end, {}, "loadwildmon", cmd.args or {}, cmd)
      local name = tostring(idx[cmd.species]) .. " " .. tostring(cmd.level) .. " -> " .. tostring(got)
      if got ~= cmd.level then raised[#raised + 1] = name else unchanged[#unchanged + 1] = name end
    end
    table.sort(raised); table.sort(unchanged)
    print("[scaling] loadwildmon raised: " .. table.concat(raised, ", "))
    print("[scaling] loadwildmon kept: " .. table.concat(unchanged, ", "))
    ok(#rows >= 15, "Crystal's loadwildmon rows found (%d)", #rows)
    local gy
    for _, n in ipairs(raised) do if n:match("^GYARADOS 30") then gy = n end end
    ok(gy == "GYARADOS 30 -> 40", "the red Gyarados goes from 30 to 40 (%s)", tostring(gy))
    local tut = true
    for _, n in ipairs(raised) do if n:match("^RATTATA") then tut = false end end
    ok(tut, "the catching tutorial's Rattata keeps its level")
    local back = true
    for _, cmd in ipairs(rows) do if idx[cmd.species] == "GYARADOS" and cmd.level ~= 30 then back = false end end
    ok(back, "the script rows keep the game's levels")
    local legends = 0
    for _, cmd in ipairs(rows) do
      local sp = idx[cmd.species]
      if sp == "HO_OH" or sp == "LUGIA" then
        legends = legends + 1
        ok(Scaling.isScripted(sp, cmd.level), "%s %d is a row WILD SCALING raises", sp, cmd.level)
      end
    end
    ok(legends > 0, "Ho-Oh's and Lugia's rows found (%d)", legends)
  end

  -- A wild battle at the raised level, for the picture.
  do
    local roll = on[7]
    local wild = Mon.new(data, roll.species, roll.level, { wild = true })
    for _, mon in ipairs(save.party) do mon.hp = mon.maxHp end
    world:startBattle({ wild = wild })
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local t = game.stack:top()
      if t and t.battle then screen = t break end
    end
    if ok(screen ~= nil, "a wild battle with the raised %s %d opened", roll.species, roll.level) then
      for _ = 1, 400 do
        if screen.phase == "menu" then break end
        U.tap(game, "a")
        U.wait(2)
      end
      U.wait(10)
      U.shot(game, out .. "/scaling-wild-route29.png")
    end
  end
  setOption("wildScaling", false)
  finish()
end
