-- Gleaming Natures PR 4 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader (with every other mod of this
-- repository unless DRIVER_MODS says otherwise).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_natures/tests/drivers/breed.lua
--
-- Checks: two Pokemon left at Route 34's Day-Care, one holding an
-- Everstone, and the Egg Crystal decides for them carries that parent's
-- nature (after Gleaming IVs, Gleaming Shiny and Gleaming Abilities have
-- had their say on it); taken from the Day-Care Man, hatched, saved and
-- read back from disk, it still has it.  Without the Everstone the Eggs'
-- natures vary.  With Gleaming Abilities, an Abra leading with Synchronize
-- gives about half the wild Pokemon its nature, and a real wild battle
-- opens on one.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Save = require("src.core.gen2.Save")
local Breeding = require("src.core.gen2.Breeding")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[breed] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[breed] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_natures
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s)", tostring(entry and entry.state))
  local world, data, save = game.world, game.data, game.save
  if not ok(world and data and data.pokemon and data.pokemon.DITTO, "the Crystal world booted") then
    return finish()
  end
  local x = loader.exports.gleaming_natures
  local abilities = loader.exports.gleaming_abilities
  print(("[breed] with gleaming_ivs: %s, gleaming_shiny: %s, gleaming_abilities: %s"):format(
    tostring(loader.exports.gleaming_ivs ~= nil), tostring(loader.exports.gleaming_shiny ~= nil),
    tostring(abilities ~= nil)))

  local function own(species, level, item)
    local mon = Mon.new(data, species, level)
    Mon.stampOT(save, mon)
    mon.hp, mon.item = mon.maxHp, item
    return mon
  end

  -- Leaves two Pokemon at the Day-Care the way its menu does, and answers
  -- the Egg Crystal decides for them.
  local function egg(item1, item2)
    save.dayCare = nil
    local parent = own("MARILL", 30, item1)
    local ditto = own("DITTO", 30, item2)
    -- Never "too alike" (Crystal's sentinel): different Attack DVs.
    ditto.dvs.attack = (parent.dvs.attack + 5) % 16
    x.set(parent, "Modest", data)
    x.set(ditto, "Jolly", data)
    save.party = { own("TYPHLOSION", 50), parent, ditto }
    assert(Breeding.deposit(data, save, "man", 2))
    assert(Breeding.deposit(data, save, "lady", 2))
    Breeding.initBreeding(data, save, {})
    local dc = Breeding.dayCare(save)
    return dc and dc.egg
  end

  local e = egg("EVERSTONE", nil)
  if not ok(e ~= nil, "two Pokemon at the Day-Care: Crystal decided an Egg") then return finish() end
  ok(x.get(e) == "Modest", "the Marill holding an Everstone passed Modest to the Egg (%s)", tostring(x.get(e)))
  if loader.exports.gleaming_ivs then
    ok(loader.exports.gleaming_ivs.isIvs(e.dvs), "on the Egg Gleaming IVs built (it ran first)")
  end
  local fromDitto = egg(nil, "EVERSTONE")
  ok(fromDitto and x.get(fromDitto) == "Jolly", "a Ditto holding one passes its own (%s)",
    tostring(fromDitto and x.get(fromDitto)))
  local seen, kinds = {}, 0
  for _ = 1, 12 do
    local r = egg(nil, nil)
    local name = r and x.get(r)
    if name and not seen[name] then seen[name], kinds = true, kinds + 1 end
  end
  ok(kinds >= 4, "without an Everstone the Eggs roll their own (%d natures in 12 Eggs)", kinds)

  -- The Everstone Egg: handed over, hatched, saved, read back.
  ok(egg("EVERSTONE", nil) ~= nil, "(another Everstone Egg decided)")
  local dc = Breeding.dayCare(save)
  dc.hasEgg = true
  save.party = { own("TYPHLOSION", 50) }
  local got, carried = Breeding.collectEgg(data, save, { game = game })
  ok(got and carried and carried.isEgg and x.get(carried) == "Modest", "the Day-Care Man hands over a Modest Egg")
  carried.eggSteps = 0
  local hatched = carried and Breeding.hatch(data, save, #save.party, nil, {})
  ok(hatched and x.get(hatched) == "Modest", "it hatches a Modest Marill (%s %s)",
    tostring(hatched and hatched.species), tostring(hatched and x.get(hatched)))
  ok(game:writeSave() ~= false, "the game saved")
  local back = Save.load(save.version, data)
  local readBack = back and back.party and back.party[#back.party]
  ok(readBack and x.get(readBack) == "Modest", "read back from disk: still Modest")

  -- Synchronize.
  if abilities then
    local abra = own("ABRA", 20)
    abilities.setSlot(abra, 1)
    ok(abilities.of(abra) == "SYNCHRONIZE", "(an Abra with Synchronize)")
    x.set(abra, "Timid", data)
    save.party = { abra }
    local same = 0
    for _ = 1, 300 do
      if x.get(Mon.new(data, "RATTATA", 5, { wild = true })) == "Timid" then same = same + 1 end
    end
    ok(same >= 120 and same <= 180, "Synchronize lead: %d of 300 wild Rattata are Timid (about half)", same)
    abilities.setSlot(abra, 2)
    local other = 0
    for _ = 1, 300 do
      if x.get(Mon.new(data, "RATTATA", 5, { wild = true })) == "Timid" then other = other + 1 end
    end
    ok(other <= 30, "with Inner Focus instead: %d of 300 (about one in 25)", other)
    abilities.setSlot(abra, 1)

    local foe
    for _ = 1, 20 do
      foe = Mon.new(data, "RATTATA", 5, { wild = true })
      if x.get(foe) == "Timid" then break end
    end
    abra.moves = { { id = "TELEPORT", pp = 20, maxPp = 20 } }
    ok(world:startBattle({ wild = foe }), "a wild battle starts on a Timid Rattata")
    local battle
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then battle = top break end
    end
    ok(battle and battle.battle.enemy and x.get(battle.battle.enemy) == "Timid",
      "the battle's Rattata is Timid")
  else
    print("[breed] gleaming_abilities not installed: Synchronize skipped")
  end
  finish()
end
