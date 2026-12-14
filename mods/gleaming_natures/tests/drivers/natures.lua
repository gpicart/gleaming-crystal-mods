-- Gleaming Natures PR 1 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader (with every other mod of this
-- repository unless DRIVER_MODS says otherwise).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_natures/tests/drivers/natures.lua
--
-- Checks: the mod loaded; a Pokemon from before the mod (Crystal's DVs, no
-- nature) gets the nature of its DVs and trainer ID from the game's own
-- save, with its stats worked out on it; with Gleaming IVs and Gleaming EVs
-- installed the nature lands on top of their formula; a wild Pokemon met in
-- a real battle has a nature and fights at the stats it gives; won and
-- taken into the party, it is saved and read back from disk with the same
-- nature and stats; a nature written through the exports is read back the
-- same.  Screenshot of the wild battle in SHOT_DIR (natures-wild.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Save = require("src.core.gen2.Save")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[natures] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[natures] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_natures
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.pokemon and data.pokemon.TOGEPI, "the Crystal world booted") then
    return finish()
  end
  local x = loader.exports and loader.exports.gleaming_natures
  if not ok(x ~= nil and x.get ~= nil, "the exports are there") then return finish() end
  local ivs = loader.exports.gleaming_ivs
  local evs = loader.exports.gleaming_evs
  print(("[natures] with gleaming_ivs: %s, gleaming_evs: %s"):format(tostring(ivs ~= nil), tostring(evs ~= nil)))

  local function line(s)
    return ("%d/%d/%d/%d/%d/%d"):format(s.hp, s.attack, s.defense, s.speed, s.specialAttack, s.specialDefense)
  end
  -- The stats the rest of the chain gives without the nature, and the nature on them.
  local function expected(mon)
    local bare = {}
    for k, v in pairs(mon.dvs) do bare[k] = v end
    bare.natUp, bare.natDown = nil, nil
    local s = Mon.stats(data.pokemon[mon.species].baseStats, bare, mon.level, mon.statExp)
    local up, down = x.effect(x.get(mon))
    if up then
      s[up] = math.floor(s[up] * 11 / 10)
      s[down] = math.floor(s[down] * 9 / 10)
    end
    return line(s)
  end
  local function card(mon)
    return ("%s %s %s"):format(mon.species, tostring(x.get(mon)), line(mon.stats))
  end

  -- From before the mod: Crystal's DVs, no nature.
  local function crystal(species, level, dvs)
    local mon = Mon.new(data, species, level, { dvs = dvs })
    Mon.stampOT(save, mon)
    mon.hp = mon.maxHp
    return mon
  end
  local old = crystal("TYPHLOSION", 40, { attack = 12, defense = 7, speed = 15, special = 9 })
  ok(not x.hasNature(old.dvs), "(a Typhlosion from before the mod, no nature)")
  save.party = { old }
  save.boxes = save.boxes or {}
  ok(game:writeSave() ~= false, "the game saved")
  ok(x.hasNature(old.dvs), "saving gave it a nature: %s", tostring(x.get(old)))
  ok(line(old.stats) == expected(old), "its stats are worked out on it (%s, want %s)", line(old.stats), expected(old))
  if ivs then
    ok(ivs.isIvs(old.dvs), "Gleaming IVs converted it too, and the nature is on top of the IV formula")
  end

  -- A wild battle.
  local foe = Mon.new(data, "TOGEPI", 5, { wild = true })
  ok(x.hasNature(foe.dvs), "a wild Togepi has a nature (%s)", card(foe))
  ok(line(foe.stats) == expected(foe), "its stats carry it (%s)", line(foe.stats))
  local lead = crystal("TYPHLOSION", 60, { attack = 15, defense = 15, speed = 15, special = 15 })
  lead.moves = { { id = "EMBER", pp = 25, maxPp = 25 } }
  save.party = { lead, old }
  ok(world:startBattle({ wild = foe }), "a wild Togepi battle starts")
  local wild
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then wild = top break end
  end
  if ok(wild ~= nil, "the wild battle opened") then
    local enemy = wild.battle.enemy
    ok(enemy and enemy.stats and line(enemy.stats) == expected(foe),
      "the battle's Togepi fights at its nature's stats (%s)", enemy and enemy.stats and line(enemy.stats) or "?")
    local shot = false
    for _ = 1, 3000 do
      if game.stack:top() ~= wild then break end
      if wild.phase == "menu" and not shot then
        U.wait(10)
        U.shot(game, out .. "/natures-wild.png")
        shot = true
        for _, m in ipairs(wild.battle.enemyParty or {}) do m.hp = 0 end
        wild.battle.enemy.hp = 0
      end
      U.tap(game, "a")
      U.wait(2)
    end
    ok(game.stack:top() ~= wild, "the wild battle ended")
  end
  -- Taken in as a catch takes it: the same record, by reference.
  foe.hp = foe.maxHp
  Mon.stampOT(save, foe)
  save.party[#save.party + 1] = foe

  -- A nature written through the exports (the mint tea's way).
  local gift = Mon.new(data, "TOGEPI", 5)
  Mon.stampOT(save, gift)
  ok(x.set(gift, "Modest", data) == "Modest", "set Modest through the exports")
  save.party[#save.party + 1] = gift
  ok(line(gift.stats) == expected(gift), "Modest Togepi's stats (%s)", line(gift.stats))

  local want = { card(old), card(foe), card(gift) }
  ok(game:writeSave() ~= false, "the game saved again")
  local back = Save.load(save.version, data)
  if ok(back and back.party and #back.party >= 4, "the save is read back from disk") then
    local got = {}
    for i = 2, 4 do
      local mon = back.party[i]
      Mon.refreshStats(mon, data)
      got[#got + 1] = card(mon)
    end
    for i = 1, 3 do ok(got[i] == want[i], "read back: %s (was %s)", got[i], want[i]) end
  end
  finish()
end
