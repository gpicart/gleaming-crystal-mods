-- Trial Isle's run, pull request 5's half of the game side (src/Run.lua's
-- `env`): the bosses' battles, the ??? rooms' vendor and trainee nurse,
-- and the tenth floor's prize.  main.lua builds the rest of `env`.
--
-- The boss battle is the engine's World:startBattle with the boss's own
-- class (its picture, its music, its AI's attributes) and a member id no
-- roster has, so Gleaming Scaling leaves the team alone (decision 12: the
-- tower sets its own levels); Gleaming Difficulty still trains a boss
-- class's team on HARD and ULTRA as it trains any boss's.
local MODULE = ...
local ROOT = (MODULE or "src.RunEnv"):match("^(.-)[^%.]+$")
local R = require(ROOT .. "Rules")
local Bosses = require(ROOT .. "Bosses")

local RunEnv = {}
RunEnv.MEMBER = "GLEAMING_TRIAL_ISLE_BOSS"
-- Crystal's DVs for a trainer's Pokemon.
RunEnv.DVS = { attack = 9, defense = 8, speed = 8, special = 8 }
RunEnv.KRIS_MEETING = 8
RunEnv.PARTY_MAX = 6

-- Gleaming Difficulty above NORMAL.
function RunEnv.hard(exportsOf)
  local ex = exportsOf("gleaming_difficulty")
  local level = ex and type(ex.difficulty) == "function" and ex.difficulty() or nil
  return level == "hard" or level == "ultra"
end

-- Each Pokemon its ability from `map` ({ [species] = id }) through
-- Gleaming Abilities' exports `ab`; `hidden`: slot 3 for all instead.
function RunEnv.giveAbilities(party, ab, map, hidden)
  if type(ab) ~= "table" or not (ab.list and ab.setSlot) then return 0 end
  local n = 0
  for _, mon in ipairs(party) do
    local list = ab.list(mon.species)
    local want = map and map[mon.species]
    for slot = 1, 3 do
      local hit = list and (hidden and slot == 3 and list[3] ~= nil or not hidden and want and list[slot] == want)
      if hit then
        if ab.setSlot(mon, slot) then n = n + 1 end
        break
      end
    end
  end
  return n
end

-- A party member of the game's roster: by id, or by number.
local function member(classes, classId, id)
  local c = classes[classId]
  for i, t in ipairs(c and c.trainers or {}) do
    if t.id == id or (type(id) == "number" and i == id) then return t end
  end
  return nil
end
RunEnv.member = member

function RunEnv.install(env, deps)
  local Mon = require("src.battle.gen2.Mon")
  local game, exportsOf = deps.game, deps.exportsOf
  local function data() local g = game() return g and g.data or {} end
  local function save() local g = game() return g and g.save end
  local function world() local g = game() return g and g.world end

  local function rivals()
    local r = exportsOf("gleaming_rivals")
    if r and type(r.member) == "function" and r.KrisTrainer and r.KrisTrainer.classFor then return r end
    return nil
  end
  local function gender()
    local s = save()
    return s and s.player and s.player.gender
  end
  -- Cap and Laser as floor 10's bosses: { CAP = { sprite, palette, who } }.
  local function capLaser()
    local r = exportsOf("gleaming_rivals")
    if r and type(r.rivalBoss) == "function" then return r end
    return nil
  end
  function env.rivalLooks()
    local r = capLaser()
    if not r then return nil end
    local out = {}
    for _, key in ipairs({ "cap", "laser" }) do
      local ok, b = pcall(r.rivalBoss, key)
      if ok and type(b) == "table" then out[key:upper()] = { sprite = b.sprite, palette = b.palette, who = b.who } end
    end
    return out
  end
  function env.hasKris()
    local r = rivals()
    local classes = data().trainers and data().trainers.classes or {}
    return r ~= nil and classes[r.KrisTrainer.classFor(gender())] ~= nil
  end

  -- The player's starter, by Elm's flags.
  local function playerStarter()
    local ok, ids = pcall(require("src.core.gen2.FlagIds").events, data().gen2Constants)
    local w = world()
    if not (ok and ids and w and w.events) then return nil end
    for _, s in ipairs(Bosses.B.STARTERS) do
      local id = ids["EVENT_GOT_" .. s .. "_FROM_ELM"]
      if id and w.events:get(id) == true then return s end
    end
    return nil
  end

  local function build(row, level)
    local d = data()
    local species = row.species
    if level > (tonumber(row.level) or level) then species = env.evolve(species, level) end
    local moves
    if row.moves then
      moves = {}
      for slot, id in ipairs(row.moves) do
        local def = d.moves and d.moves[id]
        local max = def and def.pp or 0
        moves[slot] = { id = id, pp = max, maxPp = max }
      end
    end
    local dvs = {}
    for k, v in pairs(RunEnv.DVS) do dvs[k] = v end
    local mon = Mon.new(d, species, level, { moves = moves, item = row.item, dvs = dvs })
    -- Gleaming Difficulty's own spread for a written HARD row.
    if mon and row.evs then mon.gleamingTeamRow = { species = species, evs = row.evs } end
    return mon
  end

  -- The boss's party at `level` (the ace's), or nil; and the trainer record.
  function env.bossParty(boss, level)
    local d = data()
    local classes = d.trainers and d.trainers.classes or {}
    local rows, classId, memberId = Bosses.rows(boss, {
      hard = RunEnv.hard(exportsOf),
      playerStarter = playerStarter(),
      rom = function(cid, id)
        local t = member(classes, cid, id)
        return t and t.party
      end,
      kris = function()
        local r = rivals()
        local m = r and r.member(RunEnv.KRIS_MEETING)
        return m and { classId = r.KrisTrainer.classFor(gender()), member = m.member } or nil
      end,
      rival = function(key)
        local r = capLaser()
        local ok, b = pcall(function() return r and r.rivalBoss(key) end)
        return ok and b and { classId = b.classId, member = b.id } or nil
      end,
    })
    classId = classId or boss.class
    local rec = classes[classId]
    if not (rows and rec) then return nil end
    local levels = {}
    for i, r in ipairs(rows) do levels[i] = r.level end
    local shifted = R.shiftLevels(levels, level)
    local party = {}
    for i, r in ipairs(rows) do
      local mon = build(r, shifted[i])
      if mon then party[#party + 1] = mon end
    end
    RunEnv.giveAbilities(party, exportsOf("gleaming_abilities"), Bosses.abilities(boss))
    -- Cap's and Laser's moves, nicknames and EVs from their story battle.
    local r = (boss.key == "CAP" or boss.key == "LASER") and capLaser()
    if r and type(r.dressRival) == "function" then pcall(r.dressRival, classId, memberId, party) end
    local name
    if boss.key == "SILVER" then
      local s = save()
      name = s and s.rival and s.rival.name
    end
    local first = rec.trainers and rec.trainers[1]
    name = name or (first and first.name) or boss.key
    return party, {
      class = rec.index, classId = classId, memberId = RunEnv.MEMBER,
      className = rec.name, trainerName = name,
      name = rec.name and (rec.name .. " " .. name) or name,
      attributes = rec.attributes, baseMoney = 0, items = {},
    }
  end

  function env.bossBattle(vm, boss, level, beaten)
    local party, trainer = env.bossParty(boss, level)
    if not (party and #party > 0) then return "win" end
    trainer.party = party
    trainer.winText = beaten
    return deps.battle(vm, { battleType = deps.CANLOSE, trainer = trainer })
  end

  -- ---------------------------------------------------------- ??? rooms

  function env.vendorSprite() return deps.clerkSprite(data()) end
  -- `list`: { { item, BP } }, the items the game has, in the BP shop.
  function env.vendorShop(vm, list)
    local items = data().items or {}
    local rows = {}
    for _, r in ipairs(list) do
      if items[r[1]] then rows[#rows + 1] = { id = r[1], bp = r[2] } end
    end
    deps.S.block(vm, function(done)
      if not deps.openRows(rows, function() done(true) end) then done(false) end
    end)
  end
  function env.pickMon(vm)
    local w, s = world(), save()
    if not (w and w.selectPartyMon and s and s.party) then return nil end
    local index = deps.S.block(vm, function(done) w:selectPartyMon("choose", function(i) done(i or 0) end) end)
    local mon = s.party[tonumber(index) or 0]
    if type(mon) ~= "table" or mon.isEgg then return nil end
    return mon
  end
  function env.healOne(mon)
    mon.hp = mon.maxHp or mon.hp
    mon.status, mon.statusTurns = nil, nil
    Mon.restoreAllPp(mon, data())
  end
  function env.speciesName(species)
    local def = data().pokemon and data().pokemon[species]
    return def and def.name or species
  end
  function env.monName(mon) return mon.nickname or env.speciesName(mon.species) end

  -- ---------------------------------------------------------- the prize

  function env.caught(species)
    local s = save()
    return s and s.pokedex and s.pokedex.caught and s.pokedex.caught[species] == true or false
  end
  -- "party", "box", or nil (no room anywhere: nothing given).
  function env.givePrize(vm, species, level)
    local Boxes = require("src.core.gen2.Boxes")
    local d, s, w = data(), save(), world()
    local def = d.pokemon and d.pokemon[species]
    if not (def and s and w and w.givePoke) then return nil end
    s.party = s.party or {}
    local full = #s.party >= RunEnv.PARTY_MAX
    if full and Boxes.isFull(s, s.currentBox) then return nil end
    local mon = w:givePoke(def.index, level, 0)
    if not mon then return nil end
    local where = "party"
    if full then
      table.insert(Boxes.box(s, s.currentBox), 1, mon)
      Boxes.enterBox(mon, d)
      where = "box"
    end
    RunEnv.giveAbilities({ mon }, exportsOf("gleaming_abilities"), nil, true)
    if vm and deps.askNickname then pcall(deps.askNickname, vm, mon) end
    return where
  end
end

return RunEnv
