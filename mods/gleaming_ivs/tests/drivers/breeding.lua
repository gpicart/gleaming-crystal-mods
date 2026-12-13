-- Gleaming IVs PR 4 in the real game: a Day-Care Egg from two known parents.
-- Crystal from the player's own ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_ivs/tests/drivers/breeding.lua
--
-- Checks: two Pikachu with known IVs (one shiny) left at the Day-Care are
-- compatible even when Crystal would call them "too alike"; walking (the
-- engine's own step) gives the Egg; it is on IVs with three or more of its
-- parents' IVs, a gender and a shiny mark; collected and hatched it keeps
-- them; the save is read back from disk the same.  A Ditto with a
-- genderless Magnemite breeds too.
local Mon = require("src.battle.gen2.Mon")
local Save = require("src.core.gen2.Save")
local Breeding = require("src.core.gen2.Breeding")

return function(game)
  local U = require("tests.drivers.util")
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[ivs-breeding] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[ivs-breeding] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_ivs
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s)", tostring(entry and entry.state))
  local data, save = game.data, game.save
  if not ok(data and data.pokemon and data.pokemon.PIKACHU and save, "the Crystal world booted") then
    return finish()
  end
  local x = loader.exports and loader.exports.gleaming_ivs
  if not ok(x ~= nil, "the exports are there") then return finish() end

  local function line(s)
    return ("%d/%d/%d/%d/%d/%d"):format(s.hp, s.attack, s.defense, s.speed, s.specialAttack, s.specialDefense)
  end
  local function card(mon)
    return ("%s %s %s %s"):format(mon.species, line(x.get(mon)), tostring(x.isShiny(mon)), tostring(x.gender(mon)))
  end
  local function parent(species, gender, ivs, shiny)
    local mon = Mon.new(data, species, 30)
    Mon.stampOT(save, mon)
    x.set(mon, ivs, data)
    x.setShiny(mon, shiny == true, data)
    if gender then x.setGender(mon, gender, data) end
    Mon.refreshStats(mon, data)
    mon.hp = mon.maxHp
    return mon
  end

  -- Crystal's "too alike": the top bits of Defense and Special Attack match.
  local MOTHER = { hp = 2, attack = 4, defense = 20, speed = 8, specialAttack = 10, specialDefense = 12 }
  local FATHER = { hp = 31, attack = 30, defense = 21, speed = 29, specialAttack = 11, specialDefense = 27 }
  local mother = parent("PIKACHU", "female", MOTHER, false)
  local father = parent("PIKACHU", "male", FATHER, true)
  ok(Breeding.dvsMatch(mother, father), "(Crystal would call the pair too alike)")

  save.party = { parent("TYPHLOSION", "male", x.perfect()) }
  save.dayCare = nil
  local dc = Breeding.dayCare(save)
  dc.man.mon, dc.lady.mon = father, mother
  ok(Breeding.initBreeding(data, save, {}), "the pair is compatible")
  local egg = dc.egg
  if not ok(egg ~= nil and x.isIvs(egg.dvs), "the Egg is decided, on IVs") then return finish() end
  local ivs, inherited = x.get(egg), 0
  for _, k in ipairs(x.ORDER) do
    if ivs[k] == MOTHER[k] or ivs[k] == FATHER[k] then inherited = inherited + 1 end
  end
  ok(inherited >= 3, "%d of its IVs are a parent's (%s)", inherited, card(egg))
  ok(x.gender(egg) == "male" or x.gender(egg) == "female", "it has a gender (%s)", tostring(x.gender(egg)))

  local steps = 0
  while not dc.hasEgg and steps < 200000 do
    Breeding.step(data, save)
    steps = steps + 1
  end
  ok(dc.hasEgg, "walking gives the Egg (%d steps)", steps)
  local want = card(egg)
  local got, collected = Breeding.collectEgg(data, save, { game = game })
  ok(got and collected and card(collected) == want and collected.hp == 0, "collected the same (%s)",
    collected and card(collected) or "?")
  local slot = #save.party
  save.party[slot].eggSteps = 0
  local hatched = Breeding.hatch(data, save, slot, nil, {})
  ok(hatched and card(hatched) == want and hatched.hp == hatched.maxHp, "it hatches the same (%s)",
    hatched and card(hatched) or "?")

  -- A Ditto and a genderless Pokemon.
  save.dayCare = nil
  dc = Breeding.dayCare(save)
  dc.man.mon = parent("MAGNEMITE", nil, FATHER)
  dc.lady.mon = parent("DITTO", nil, MOTHER)
  ok(Breeding.initBreeding(data, save, {}) and dc.egg and dc.egg.species == "MAGNEMITE"
    and x.gender(dc.egg) == "unknown", "a Ditto and a Magnemite give a genderless Egg (%s)",
    dc.egg and card(dc.egg) or "?")

  if hatched then
    ok(game:writeSave() ~= false, "the game saved")
    local back = Save.load(save.version, data)
    local again = back and back.party and back.party[slot]
    ok(again and card(again) == want, "read back from disk: %s", again and card(again) or "?")
  end
  finish()
end
