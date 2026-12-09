-- Abilities outside battle (docs/dev/abilities-plan.md, pull request 12),
-- as the later games have them.  Everything reads the LEAD: the first
-- Pokemon of the party, fainted or not, never an Egg.  ABILITIES OFF is
-- Crystal exactly.
--
--   Pickup                       after a battle, a Pokemon with Pickup and
--                                no held item may be holding one (silent)
--   Stench, Quick Feet,          wild Pokemon half as often
--   Infiltrator
--   Illuminate, Arena Trap,      twice as often
--   No Guard
--   Intimidate, Keen Eye         a wild Pokemon five or more levels below
--                                the lead is turned away half the time
--   Hustle, Pressure,            half the time the wild Pokemon comes at
--   Vital Spirit                 the table's top level
--   Static, Lightning Rod /      half the time the encounter is one of the
--   Magnet Pull / Flash Fire /   table's Electric / Steel / Fire / Grass
--   Harvest                      species, when it has any
--   Cute Charm                   two times in three the wild Pokemon is of
--                                the lead's other gender
--   Compound Eyes, Super Luck    a wild Pokemon's held item is likelier
--   Suction Cups, Sticky Hold    a rod bites more often
--   Flame Body, Magma Armor      anywhere in the party: Eggs hatch in half
--                                the steps
--
-- Honey Gather and Synchronize do nothing here (Crystal has no Honey and no
-- natures); they are counted as done.
local Field = {}

Field.WORKS = { "PICKUP", "HONEY_GATHER" }

Field.HALF = { STENCH = true, QUICK_FEET = true, INFILTRATOR = true }
Field.DOUBLE = { ILLUMINATE = true, ARENA_TRAP = true, NO_GUARD = true }
Field.TURN_AWAY = { INTIMIDATE = true, KEEN_EYE = true }
Field.TURN_AWAY_GAP = 5
Field.TOP_LEVEL = { HUSTLE = true, PRESSURE = true, VITAL_SPIRIT = true }
Field.MAGNET = {
  STATIC = "ELECTRIC", LIGHTNING_ROD = "ELECTRIC", MAGNET_PULL = "STEEL",
  FLASH_FIRE = "FIRE", HARVEST = "GRASS",
}
Field.ITEM_LUCK = { COMPOUND_EYES = true, SUPER_LUCK = true }
Field.FISHING = { SUCTION_CUPS = true, STICKY_HOLD = true }
Field.EGGS = { FLAME_BODY = true, MAGMA_ARMOR = true }

-- A wild Pokemon's held item with Compound Eyes: 60 in 100 its first item,
-- 20 in 100 its second (Crystal: about 23 and 2).
Field.ITEM1_ODDS, Field.ITEM2_ODDS = 60, 20

-- Pickup: one in ten per holder.  The item comes from a band of nine
-- common items by level (one band per ten levels), weighted 30, 10 x 6,
-- 4, 4, or one of two rare ones (1 and 1).  Our own lists, of Crystal's
-- items; never a Ball better than the Ultra Ball, never a key item.
Field.PICKUP_ODDS = 10
Field.PICKUP_COMMON = {
  "POTION", "POKE_BALL", "ANTIDOTE", "SUPER_POTION", "GREAT_BALL", "REPEL",
  "ESCAPE_ROPE", "FULL_HEAL", "HYPER_POTION", "ULTRA_BALL", "REVIVE", "RARE_CANDY",
  "SUN_STONE", "MOON_STONE", "FULL_RESTORE", "MAX_REVIVE", "PP_UP", "MAX_ELIXER",
}
Field.PICKUP_RARE = {
  "HYPER_POTION", "NUGGET", "KINGS_ROCK", "FULL_RESTORE", "ETHER", "STAR_PIECE",
  "LEFTOVERS", "LUCKY_EGG", "MAX_ELIXER", "BRIGHTPOWDER", "PP_UP",
}
Field.PICKUP_WEIGHTS = { 30, 10, 10, 10, 10, 10, 10, 4, 4 }  -- then 1, 1 rare

local function default(n) return math.random(n) - 1 end

-- The lead: the first Pokemon of the party that is not an Egg.
function Field.lead(party, isEgg)
  for _, mon in ipairs(type(party) == "table" and party or {}) do
    if type(mon) == "table" and not isEgg(mon) then return mon end
  end
  return nil
end

-- The encounter rate with the lead's ability (0 .. 255).
function Field.rate(rate, ability)
  if type(rate) ~= "number" then return rate end
  if Field.HALF[ability] then return math.floor(rate / 2) end
  if Field.DOUBLE[ability] then return math.min(255, rate * 2) end
  return rate
end

-- The slots a grass/cave or water roll was made from, or nil.
function Field.slots(tables, mapId, terrain, daytime)
  if type(tables) ~= "table" or mapId == nil then return nil end
  if terrain == "water" then
    local entry = tables.water and tables.water[mapId]
    return entry and entry.slots
  end
  local entry = tables.grass and tables.grass[mapId]
  if not (entry and entry.slots) then return nil end
  local key = daytime == "DARK" and "NITE" or (daytime or "DAY")
  return entry.slots[key] or entry.slots.DAY
end

local function hasType(def, kind)
  local types = type(def) == "table" and def.types or {}
  return types[1] == kind or types[2] == kind
end

-- The roll as the lead's ability changes it, before anything else changes
-- the level (Gleaming Scaling raises it after): a type magnet, then the
-- table's top level.  `enc` is { species, level, slot }; a new table.
function Field.shape(enc, ability, slots, pokemon, roll)
  if type(enc) ~= "table" or type(slots) ~= "table" then return enc end
  roll = roll or default
  local kind = Field.MAGNET[ability]
  if kind and roll(2) == 0 then
    local pick = {}
    for i, slot in ipairs(slots) do
      if slot.species and hasType(pokemon and pokemon[slot.species], kind) then pick[#pick + 1] = i end
    end
    if #pick > 0 then
      local i = pick[roll(#pick) + 1]
      enc = { species = slots[i].species, level = slots[i].level, slot = i }
    end
  end
  if Field.TOP_LEVEL[ability] and roll(2) == 0 then
    local top = enc.level or 0
    for _, slot in ipairs(slots) do
      if slot.species and (slot.level or 0) > top then top = slot.level end
    end
    if top ~= enc.level then
      enc = { species = enc.species, level = top, slot = enc.slot }
    end
  end
  return enc
end

-- True when the lead's Intimidate or Keen Eye turns the encounter away.
function Field.turnsAway(enc, ability, lead, roll)
  if not Field.TURN_AWAY[ability] or type(enc) ~= "table" or type(lead) ~= "table" then return false end
  if (lead.level or 0) - (enc.level or 0) < Field.TURN_AWAY_GAP then return false end
  return (roll or default)(2) == 0
end

-- A wild Pokemon's held item with Compound Eyes or Super Luck.
function Field.wildItem(def, roll)
  local items = (def and def.items) or {}
  local r = (roll or default)(100)
  if r < Field.ITEM2_ODDS then return items[2] end
  if r < Field.ITEM2_ODDS + Field.ITEM1_ODDS then return items[1] end
  return nil
end

-- DVs for a wild Pokemon of gender `want`, or nil (a species with one
-- gender, or no luck in 64 tries).  `genderOf(dvs)` -> "male"/"female"/...
function Field.charmDVs(want, genderOf, randomDVs)
  for _ = 1, 64 do
    local dvs = randomDVs()
    if genderOf(dvs) == want then return dvs end
  end
  return nil
end

-- Pickup's item for a holder of `level`, or nil (nine in ten).
function Field.pickupItem(level, roll)
  roll = roll or default
  if roll(Field.PICKUP_ODDS) ~= 0 then return nil end
  local band = math.max(0, math.min(9, math.floor(((level or 1) - 1) / 10)))
  local r = roll(100)
  for i, weight in ipairs(Field.PICKUP_WEIGHTS) do
    if r < weight then return Field.PICKUP_COMMON[band + i] end
    r = r - weight
  end
  return Field.PICKUP_RARE[band + 1 + (r >= 1 and 1 or 0)]
end

local function empty(item) return item == nil or item == "NO_ITEM" or item == 0 end

-- Pickup over the party after a battle: the Pokemon that found an item.
function Field.pickup(party, abilityOf, isEgg, roll)
  local found = {}
  for _, mon in ipairs(type(party) == "table" and party or {}) do
    if type(mon) == "table" and not isEgg(mon) and empty(mon.item) and abilityOf(mon) == "PICKUP" then
      local item = Field.pickupItem(mon.level, roll)
      if item then
        mon.item = item
        found[#found + 1] = mon
      end
    end
  end
  return found
end

-- Whether a Flame Body or Magma Armor Pokemon (not an Egg) is in the party.
function Field.warmsEggs(party, abilityOf, isEgg)
  for _, mon in ipairs(type(party) == "table" and party or {}) do
    if type(mon) == "table" and not isEgg(mon) and Field.EGGS[abilityOf(mon)] then return true end
  end
  return false
end

-- ctx: on, of (a Pokemon's own ability), hooks, events, Patch, World, Mon,
-- Breeding, game (function -> the running game or nil), roll (optional).
function Field.install(ctx)
  local Patch, World, Mon, Breeding = ctx.Patch, ctx.World, ctx.Mon, ctx.Breeding
  local roll = ctx.roll or default
  local function isEgg(mon) return Breeding.isEgg(mon) end
  local function save()
    local game = ctx.game()
    return game and game.save
  end
  local function data()
    local game = ctx.game()
    return game and game.data
  end
  local function party()
    local s = save()
    return s and s.party
  end
  -- The lead and its ability, with ABILITIES ON; nil otherwise.
  local function leadAbility()
    if not ctx.on() then return nil end
    local lead = Field.lead(party(), isEgg)
    if not lead then return nil end
    return ctx.of(lead), lead
  end
  local WILD = { wild = true, sweet_scent = true }

  -- Encounter rate: the step's roll only (Sweet Scent and scripts never
  -- read it).
  if World and type(World.musicEncounterRate) == "function" then
    Patch.wrap(World, "musicEncounterRate", "gleaming_abilities.field", function(original, rate, song)
      rate = original(rate, song)
      local ability = leadAbility()
      if ability then rate = Field.rate(rate, ability) end
      return rate
    end)
  end

  -- Inside Gleaming Scaling's link (priority below its 0): the species and
  -- level before scaling raises them.
  ctx.hooks:wrap("encounter.roll", function(nextFn, tables, info)
    local enc = nextFn(tables, info)
    if type(enc) ~= "table" or type(info) ~= "table" or not WILD[info.kind] then return enc end
    local ability = leadAbility()
    if not (Field.MAGNET[ability] or Field.TOP_LEVEL[ability]) then return enc end
    local slots = Field.slots(info.tables or tables, info.mapId, info.terrain, info.daytime)
    local d = info.data or data()
    return Field.shape(enc, ability, slots, d and d.pokemon, roll)
  end, -10)

  -- Outside it: the level the wild Pokemon will really have.
  ctx.hooks:wrap("encounter.roll", function(nextFn, tables, info)
    local enc = nextFn(tables, info)
    if type(enc) ~= "table" or type(info) ~= "table" or info.kind ~= "wild" then return enc end
    local ability, lead = leadAbility()
    if Field.turnsAway(enc, ability, lead, roll) then return nil end
    return enc
  end, 10)

  -- A wild Pokemon as it is made: its held item and Cute Charm's gender.
  if Mon and type(Mon.wildItem) == "function" then
    Patch.wrap(Mon, "wildItem", "gleaming_abilities.field", function(original, def, forceItem, random)
      local ability = not forceItem and leadAbility()
      if ability and Field.ITEM_LUCK[ability] then return Field.wildItem(def, roll) end
      return original(def, forceItem, random)
    end)
  end
  if Mon and type(Mon.new) == "function" then
    Patch.wrap(Mon, "new", "gleaming_abilities.field", function(original, d, species, level, opts)
      if type(opts) == "table" and opts.wild and opts.dvs == nil then
        local ability, lead = leadAbility()
        local pokemon = d and d.pokemon
        local def = pokemon and pokemon[species]
        local leadDef = lead and pokemon and pokemon[Mon.partySpecies(lead)]
        if ability == "CUTE_CHARM" and def and leadDef and lead.dvs and roll(3) < 2 then
          local mine = Mon.gender(leadDef, lead.dvs)
          local want = (mine == "male" and "female") or (mine == "female" and "male") or nil
          local dvs = want and Field.charmDVs(want, function(v) return Mon.gender(def, v) end, Mon.randomDVs)
          if dvs then
            local copy = {}
            for k, v in pairs(opts) do copy[k] = v end
            copy.dvs = dvs
            opts = copy
          end
        end
      end
      return original(d, species, level, opts)
    end)
  end

  -- A rod: a miss is tried once more.
  if World and type(World.rollFishing) == "function" then
    Patch.wrap(World, "rollFishing", "gleaming_abilities.field", function(original, self, rod, ...)
      local result, wild = original(self, rod, ...)
      if result == "nibble" then
        local ability = leadAbility()
        if Field.FISHING[ability] then return original(self, rod, ...) end
      end
      return result, wild
    end)
  end

  -- Eggs: the Egg cycle ticks twice.
  if Breeding and type(Breeding.doEggStep) == "function" then
    Patch.wrap(Breeding, "doEggStep", "gleaming_abilities.field", function(original, s)
      if original(s) then return true end
      if ctx.on() and Field.warmsEggs(s and s.party, ctx.of, isEgg) then return original(s) end
      return false
    end)
  end

  -- Pickup, silent, after any battle the player did not lose.
  ctx.events:on("battle.ended", function(p)
    if not ctx.on() then return end
    local b = p and p.battle
    local battle = b and b.battle or b
    local outcome = (p and p.result) or (battle and battle.outcome)
    if outcome == "lose" then return end
    Field.pickup(party(), ctx.of, isEgg, roll)
  end)
end

return Field
