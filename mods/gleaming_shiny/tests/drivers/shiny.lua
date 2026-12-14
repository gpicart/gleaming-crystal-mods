-- Gleaming Shiny PR 1 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader, wild battles opened through the
-- world's own World:startBattle with Pokemon built as Crystal builds them.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_shiny/tests/drivers/shiny.lua
--
-- Checks: the mod loaded and SHINY ODDS reads 1/512; ALWAYS makes Route
-- 29's wild Pokemon shiny with Crystal's shiny DVs and the battle screen
-- shows them shiny; CRYSTAL adds nothing; 1/2 gives about half; the
-- catching tutorial's Rattata and the red Gyarados keep Crystal's DVs; a
-- roaming Raikou is rolled at its first meeting, its slot keeps the shiny
-- DVs and a later meeting (with CRYSTAL) brings it back shiny.  Screenshots in SHOT_DIR
-- (shiny-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local Roamers = require("src.core.gen2.Roamers")
local Odds = require("mods.gleaming_shiny.src.Odds")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[shiny] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[shiny] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_shiny
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.pokemon, "the Crystal world booted") then return finish() end
  local exports = loader.exports and loader.exports.gleaming_shiny
  ok(exports and exports.odds() == 512, "SHINY ODDS is 1/512 by default (%s)", tostring(exports and exports.odds()))

  local function setOdds(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_shiny = loader.modOptions.gleaming_shiny or {}
    loader.modOptions.gleaming_shiny.shinyOdds = value
  end

  -- Gleaming DexNav's chain gives a run of the same species more shiny
  -- tries (up to 8 at 1/2 is nearly always shiny).  On Crystal Gleaming
  -- Unlocks keeps the chain shut until the NAV BOOSTER; on Gold and Silver,
  -- which have no Unlocks, it is open, so it is switched off here: these
  -- checks count SHINY ODDS' own roll.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_dexnav = loader.modOptions.gleaming_dexnav or {}
  loader.modOptions.gleaming_dexnav.chain = "off"

  save.party = { Mon.new(data, "TYPHLOSION", 40) }
  for _, mon in ipairs(save.party) do Mon.stampOT(save, mon) end

  local function isCrystalShiny(dvs)
    return dvs and dvs.defense == 10 and dvs.speed == 10 and dvs.special == 10 and Mon.vanillaShiny(dvs)
  end
  -- With Gleaming IVs installed (the driver runs with every mod), a
  -- Pokemon on IVs is shiny by its mark, its DVs keys being the top bits
  -- of its IVs.
  local ivsMod = loader.exports and loader.exports.gleaming_ivs
  local function shinyDvs(dvs)
    if ivsMod and ivsMod.isIvs(dvs) then return ivsMod.isShiny({ dvs = dvs }) end
    return isCrystalShiny(dvs)
  end

  -- Opens a wild battle on the world's own path, waits for the screen, shoots
  -- it at the menu when asked, and ends it (the foe fainted).
  local function fight(opts, shot)
    -- HP and PP back before each fight: seventy fights use up the first
    -- move (Flame Charge has 20 PP), and A on an empty move would leave
    -- the battle open.
    for _, mon in ipairs(save.party) do
      mon.hp = mon.maxHp
      Mon.restoreAllPp(mon, data)
    end
    world:startBattle(opts)
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then screen = top break end
    end
    if not screen then return nil end
    local enemy = screen.battle.enemy
    local seen = { shiny = enemy.shiny, dvs = enemy.dvs, species = enemy.species, hp = enemy.hp, maxHp = enemy.maxHp }
    if shot then
      for _ = 1, 400 do
        if screen.phase == "menu" then break end
        U.tap(game, "a")
        U.wait(2)
      end
      U.wait(10)
      U.shot(game, out .. "/shiny-" .. shot .. ".png")
    end
    for _ = 1, 2000 do
      if game.stack:top() ~= screen then break end
      if screen.phase == "menu" then screen.battle.enemy.hp = 0 end
      U.tap(game, "a")
      U.wait(2)
    end
    U.wait(20)
    return seen
  end

  local function wild(species, level, monOpts)
    local o = monOpts or {}
    o.wild = true
    return Mon.new(data, species, level, o)
  end

  -- ALWAYS: the battle shows a shiny with Crystal's shiny DVs.
  setOdds(Odds.ALWAYS)
  do
    local seen = fight({ wild = wild("SENTRET", 4, { dvs = { attack = 1, defense = 4, speed = 5, special = 9 } }) },
      "always-sentret")
    if ok(seen ~= nil, "a wild battle opened") then
      ok(seen.shiny and shinyDvs(seen.dvs), "ALWAYS: Route 29's Sentret is shiny with Crystal's DVs "
        .. "(Atk %d Def %d Spd %d Spc %d)", seen.dvs.attack, seen.dvs.defense, seen.dvs.speed, seen.dvs.special)
      ok(seen.hp == seen.maxHp, "at full health (%d/%d)", seen.hp or -1, seen.maxHp or -1)
    end
    local pidgey = fight({ wild = wild("PIDGEY", 3) })
    ok(pidgey and pidgey.shiny, "and Pidgey")
    local fish = fight({ wild = wild("MAGIKARP", 10), battleType = "fish" })
    ok(fish and fish.shiny, "a rod's bite too")
  end

  -- The exceptions.
  do
    local gy = fight({ wild = wild("GYARADOS", 30, { dvs = { attack = 14, defense = 10, speed = 10, special = 10 } }),
      battleType = Battle.BATTLETYPE_FORCESHINY })
    ok(gy and gy.dvs.attack == 14 and gy.shiny, "the red Gyarados keeps Crystal's own DVs (Attack %s)",
      tostring(gy and gy.dvs.attack))
    local rattata = wild("RATTATA", 5, { dvs = { attack = 1, defense = 4, speed = 5, special = 9 } })
    local b = Battle.new({ data = data, party = {}, wild = rattata, battleType = Battle.BATTLETYPE_TUTORIAL })
    ok(b and not rattata.shiny, "the catching tutorial's Rattata is left alone")
  end

  -- A roaming Raikou: the world's own roam slots, met on this map.
  do
    save.roamers = nil
    Roamers.init(save, { data = data, force = true })
    local slot = Roamers.slot(save, 1)
    if ok(slot and slot.species, "the roam slots (%s)", tostring(slot and slot.species)) then
      slot.map = world.map.id
      slot.hp = 0
      local species = slot.species
      -- Battle.new announces battle.started as the world's battle does; no
      -- screen, so the beast is neither beaten nor caught and stays roaming.
      local met = Roamers.checkEncounter(save, world.map.id, false, function() return 1 end)
      local beast = met and Roamers.beginBattle(save, 1, data)
      if beast then Battle.new({ data = data, party = save.party, wild = beast, roaming = 1, save = save }) end
      ok(beast and beast.shiny and shinyDvs(slot.dvs), "%s at its first meeting is shiny and its slot keeps "
        .. "the DVs", tostring(species))
      ok(beast and slot.hp == math.min(Roamers.MAX_STORED_HP, beast.maxHp), "the slot banked its new full HP (%s)",
        tostring(slot.hp))
      setOdds(Odds.CRYSTAL)
      met = Roamers.checkEncounter(save, world.map.id, false, function() return 1 end)
      beast = met and Roamers.beginBattle(save, 1, data)
      local seen = beast and fight({ wild = beast, roaming = 1 }, "roamer-later")
      ok(seen and seen.shiny, "a later meeting (now CRYSTAL) brings it back shiny")
    end
  end

  -- CRYSTAL adds nothing; 1/2 about half.  Pokemon built as Crystal's
  -- tryWildEncounter builds them (random DVs) and fought.
  setOdds(Odds.CRYSTAL)
  do
    local shinies = 0
    for _ = 1, 30 do
      local s = fight({ wild = wild("SENTRET", 4, { dvs = { attack = 1, defense = 4, speed = 5, special = 9 } }) })
      if s and s.shiny then shinies = shinies + 1 end
    end
    ok(shinies == 0, "CRYSTAL: 30 plain Sentret stay plain (%d shiny)", shinies)
  end
  setOdds(2)
  do
    local shinies, n = 0, 40
    for _ = 1, n do
      local s = fight({ wild = wild("SENTRET", 4, { dvs = { attack = 1, defense = 4, speed = 5, special = 9 } }) })
      if s and s.shiny then shinies = shinies + 1 end
    end
    ok(shinies >= 8 and shinies <= 32, "1/2: %d of %d shiny", shinies, n)
  end
  setOdds(Odds.DEFAULT)
  finish()
end
