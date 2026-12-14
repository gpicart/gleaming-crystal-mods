-- Gleaming IVs PR 1 and 2 in the real game: Crystal from the player's own
-- ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_ivs/tests/drivers/ivs.lua
--
-- Checks: the mod loaded; a Pokemon from before the mod (Crystal's DVs, a
-- Crystal shiny) is converted by the game's own save and keeps its stats or
-- better, its shiny and its gender; a wild Pokemon met in a real battle is
-- on IVs, with stats read from them; won and taken into the party as a catch
-- is (the battle's own record), it is saved and read back from disk with the
-- same IVs, shiny and gender; a shiny female with six 31s made through the
-- exports (what the house's garden wants) is read back the same.
-- Screenshot of the wild battle in SHOT_DIR (ivs-wild.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Save = require("src.core.gen2.Save")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[ivs] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[ivs] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_ivs
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.pokemon and data.pokemon.TOGEPI, "the Crystal world booted") then
    return finish()
  end
  local x = loader.exports and loader.exports.gleaming_ivs
  if not ok(x ~= nil and x.setShiny ~= nil, "the exports are there") then return finish() end

  local function line(s)
    return ("%d/%d/%d/%d/%d/%d"):format(s.hp, s.attack, s.defense, s.speed, s.specialAttack, s.specialDefense)
  end
  local function card(mon)
    return ("%s %s %s %s"):format(mon.species, line(x.get(mon)), tostring(x.isShiny(mon)), tostring(x.gender(mon)))
  end

  -- From before the mod: Crystal's DVs, one of them a Crystal shiny female.
  local function crystal(species, level, dvs)
    local mon = Mon.new(data, species, level, { dvs = dvs })
    Mon.stampOT(save, mon)
    -- With Gleaming Natures a neutral nature, so the stats compared are the
    -- DV and IV formulas alone (saving would otherwise stamp one).
    local natures = game.mods.exports.gleaming_natures
    if natures then natures.set(mon, "Hardy", data) end
    mon.hp = mon.maxHp
    return mon
  end
  local old = crystal("TYPHLOSION", 40, { attack = 12, defense = 7, speed = 15, special = 9 })
  -- Pikachu (half female): Attack 2 is both a shiny and a female in Crystal.
  -- (A shiny Togepi, one in eight female, is always male in Crystal.)
  local oldShiny = crystal("PIKACHU", 20, { attack = 2, defense = 10, speed = 10, special = 10 })
  local oldStats, oldTable = line(old.stats), {}
  for k, v in pairs(old.stats) do oldTable[k] = v end
  ok(oldShiny.shiny and oldShiny.gender == "female", "(Crystal's own shiny female Pikachu: %s %s)",
    tostring(oldShiny.shiny), tostring(oldShiny.gender))
  save.party = { old, oldShiny }
  save.boxes = save.boxes or {}
  ok(game:writeSave() ~= false, "the game saved")
  ok(x.isIvs(old.dvs) and x.isIvs(oldShiny.dvs), "saving converted the party to IVs")
  local better = true
  for _, k in ipairs(x.ORDER) do
    if old.stats[k] < oldTable[k] then better = false end
  end
  ok(better, "Typhlosion %s -> %s, nothing lower", oldStats, line(old.stats))
  ok(x.isShiny(oldShiny) and x.gender(oldShiny) == "female", "Pikachu still a shiny female (%s)", card(oldShiny))

  -- A wild battle.
  local foe = Mon.new(data, "TOGEPI", 5, { wild = true })
  ok(x.isIvs(foe.dvs), "a wild Togepi is on IVs (%s)", card(foe))
  local lead = crystal("TYPHLOSION", 60, { attack = 15, defense = 15, speed = 15, special = 15 })
  lead.moves = { { id = "EMBER", pp = 25, maxPp = 25 } }
  save.party = { lead, old, oldShiny }
  ok(world:startBattle({ wild = foe }), "a wild Togepi battle starts")
  local wild
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then wild = top break end
  end
  if ok(wild ~= nil, "the wild battle opened") then
    local enemy = wild.battle.enemy
    local want = line(Mon.stats(data.pokemon.TOGEPI.baseStats, foe.dvs, 5, foe.statExp))
    ok(enemy and enemy.stats and line(enemy.stats) == want, "the battle's Togepi fights at its IV stats (%s)",
      enemy and enemy.stats and line(enemy.stats) or "?")
    local shot = false
    for _ = 1, 3000 do
      if game.stack:top() ~= wild then break end
      if wild.phase == "menu" and not shot then
        U.wait(10)
        U.shot(game, out .. "/ivs-wild.png")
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

  -- The house's garden: a shiny female with six 31s.
  local gift = Mon.new(data, "TOGEPI", 5)
  Mon.stampOT(save, gift)
  x.set(gift, x.perfect(), data)
  x.setShiny(gift, true, data)
  x.setGender(gift, "female", data)
  save.party[#save.party + 1] = gift
  ok(line(x.get(gift)) == "31/31/31/31/31/31" and x.isShiny(gift) and gift.gender == "female",
    "a shiny female with six 31s (%s)", card(gift))

  local want = { card(old), card(oldShiny), card(foe), card(gift) }
  ok(game:writeSave() ~= false, "the game saved again")
  local back = Save.load(save.version, data)
  if ok(back and back.party and #back.party >= 5, "the save is read back from disk") then
    local got = { card(back.party[2]), card(back.party[3]), card(back.party[4]), card(back.party[5]) }
    for i = 1, 4 do ok(got[i] == want[i], "read back: %s (was %s)", got[i], want[i]) end
  end
  finish()
end
