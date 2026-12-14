-- Gleaming EVs PR 1 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_evs/tests/drivers/evs.lua
--
-- Checks: the mod loaded; Crystal's real Typhlosion with maxed stat
-- experience gives the same stats as 252 EVs in each stat; a party trained
-- on Crystal's stat experience is converted by the game's own save (the
-- start menu's SAVE path, Game2:writeSave), a lightly trained one keeping
-- exactly its stats and a maxed one cut to 510; a trainer battle fights
-- with the converted stats; a wild Geodude defeated in a real battle gives
-- its yield (1 Defense) and a level 100 Pokemon's Defense rises when the
-- battle ends.  Screenshots of both battles in SHOT_DIR (evs-battle.png,
-- evs-wild.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Trainers = require("src.world.gen2.Trainers")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[evs] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[evs] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_evs
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.pokemon and data.pokemon.TYPHLOSION, "the Crystal world booted") then
    return finish()
  end
  local exports = loader.exports and loader.exports.gleaming_evs
  local Evs = exports and exports.Evs
  if not ok(Evs ~= nil, "the exports are there") then return finish() end

  local function line(s)
    return ("%d/%d/%d/%d/%d/%d"):format(s.hp, s.attack, s.defense, s.speed, s.specialAttack, s.specialDefense)
  end
  local base = data.pokemon.TYPHLOSION.baseStats
  local dvs = { attack = 15, defense = 15, speed = 15, special = 15 }
  local maxedExp = { hp = 65535, attack = 65535, defense = 65535, speed = 65535, special = 65535 }
  local crystal = Mon.stats(base, dvs, 100, maxedExp)
  local ev252 = Mon.stats(base, dvs, 100, { hp = 252, attack = 252, defense = 252, speed = 252,
    specialAttack = 252, specialDefense = 252 })
  ok(line(crystal) == line(ev252), "Typhlosion 100: maxed stat exp %s = 252 EVs %s", line(crystal), line(ev252))

  -- A party trained on Crystal's stat experience, as a save from before the mod.
  local function trained(species, level, statExp)
    local mon = Mon.new(data, species, level, { dvs = dvs })
    Mon.stampOT(save, mon)
    mon.statExp = statExp
    -- With Gleaming Natures a neutral nature, so the stats are Crystal's
    -- formula alone (saving would otherwise stamp one from the DVs).
    local natures = loader.exports.gleaming_natures
    if natures then natures.set(mon, "Hardy", data) end
    Mon.refreshStats(mon, data)
    mon.hp = mon.maxHp
    return mon
  end
  local light = trained("TYPHLOSION", 40, { hp = 3600, attack = 400, defense = 0, speed = 8100, special = 12100 })
  local heavy = trained("FERALIGATR", 100, maxedExp)
  local lightBefore = line(light.stats)
  save.party = { light, heavy }
  save.boxes = save.boxes or {}

  local written = game:writeSave()
  ok(written ~= false, "the game saved (%s)", tostring(written))
  ok(Evs.isEvs(light.statExp) and Evs.isEvs(heavy.statExp), "saving converted the party to EVs")
  -- With Gleaming IVs the DVs turn into IVs on the same save, and the IV
  -- formula rounds its own way: a point either side is allowed then.
  local function near(a, b)
    if a == b then return true end
    if not loader.exports.gleaming_ivs then return false end
    local sa, sb = {}, {}
    for n in a:gmatch("%d+") do sa[#sa + 1] = tonumber(n) end
    for n in b:gmatch("%d+") do sb[#sb + 1] = tonumber(n) end
    for i = 1, #sa do if math.abs(sa[i] - sb[i]) > 1 then return false end end
    return #sa == #sb
  end
  ok(near(line(light.stats), lightBefore), "light training keeps its stats (%s, was %s)", line(light.stats),
    lightBefore)
  lightBefore = line(light.stats)
  ok(line(light.statExp) == "60/20/0/90/110/110", "its EVs are ceil(sqrt(exp)) (%s)", line(light.statExp))
  ok(Evs.total(heavy.statExp) == 510, "a maxed Feraligatr is cut to 510 (%s)", line(heavy.statExp))
  ok(heavy.stats.attack < Mon.stats(data.pokemon.FERALIGATR.baseStats, dvs, 100, maxedExp).attack,
    "and fights weaker than Crystal's maxed one (Attack %d)", heavy.stats.attack)

  -- A trainer battle fights with those stats.
  local class = data.trainers and data.trainers.classes and data.trainers.classes.YOUNGSTER
  local rec
  for i, row in pairs(class and class.trainers or {}) do
    if row.id == "JOEY1" then rec = Trainers.lookup(data.trainers, class.index, i) end
  end
  if ok(rec ~= nil, "Youngster Joey is in Crystal's trainer table") then
    world:startScriptedBattle(rec, nil, function() end)
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then screen = top break end
    end
    if ok(screen ~= nil, "the battle opened") then
      local player = screen.battle.player
      ok(player and player.stats and line(player.stats) == lightBefore,
        "Typhlosion fights at %s", player and player.stats and line(player.stats) or "?")
      for _ = 1, 400 do
        if screen.phase == "menu" then break end
        U.tap(game, "a")
        U.wait(2)
      end
      U.wait(10)
      U.shot(game, out .. "/evs-battle.png")
      for _ = 1, 2000 do
        if game.stack:top() ~= screen then break end
        if screen.phase == "menu" then
          for _, m in ipairs(screen.battle.enemyParty or {}) do m.hp = 0 end
          screen.battle.enemy.hp = 0
        end
        U.tap(game, "a")
        U.wait(2)
      end
      ok(game.stack:top() ~= screen, "the battle ended")
    end
  end

  -- PR 2: a wild Geodude defeated in a real battle.  Typhlosion is at level
  -- 100 with 3 Defense EVs, so the one Geodude gives is the fourth: one more
  -- point of Defense, seen only when the battle is over.
  local lead = Mon.new(data, "TYPHLOSION", 100, { dvs = dvs })
  Mon.stampOT(save, lead)
  lead.statExp = { hp = 0, attack = 0, defense = 3, speed = 0, specialAttack = 0, specialDefense = 0 }
  lead.moves = { { id = "EARTHQUAKE", pp = 10, maxPp = 10 } }
  Mon.refreshStats(lead, data)
  lead.hp = lead.maxHp
  save.party = { lead }
  local defBefore = lead.stats.defense
  local foe = Mon.new(data, "GEODUDE", 2, { wild = true })
  ok(world:startBattle({ wild = foe }), "a wild Geodude battle starts")
  local wild
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then wild = top break end
  end
  if ok(wild ~= nil, "the wild battle opened") then
    local shot = false
    for _ = 1, 3000 do
      if game.stack:top() ~= wild then break end
      if wild.phase == "menu" and not shot then
        U.wait(10)
        U.shot(game, out .. "/evs-wild.png")
        shot = true
      end
      U.tap(game, "a")
      U.wait(2)
    end
    ok(game.stack:top() ~= wild, "the wild battle ended (%s)", tostring(wild.battle and wild.battle.outcome))
    ok(foe.hp == 0 or (wild.battle and wild.battle.outcome == "win"), "Geodude was defeated")
    ok(line(lead.statExp) == "0/0/4/0/0/0", "Geodude gave 1 Defense EV (%s)", line(lead.statExp))
    ok(lead.stats.defense == defBefore + 1, "Defense rose when the battle ended: %d -> %d", defBefore,
      lead.stats.defense)
    ok(lead.stats.defense == Mon.stats(data.pokemon.TYPHLOSION.baseStats, dvs, 100, lead.statExp).defense,
      "the stats are the EV formula's")
  end
  finish()
end
