-- Breeding on IVs (docs/dev/ivs-plan.md, pull request 4).
--
--   * The Egg takes three different IVs from its parents, each one from
--     either parent at random, and rolls the other three.  Crystal's rule
--     (the Defense DV and the low bits of the Special DV from the parent of
--     the other gender, or from a Ditto) is gone.
--   * An Egg with a shiny parent (either one) is shiny 1 time in 64; any
--     other Egg 1 time in 8192, as a wild Pokemon.  In Crystal the 1 in 64
--     was a side effect of the shiny's DVs; here it is a rule of its own.
--   * Crystal's "these two are too alike" rule (same Defense DV and same
--     low three bits of the Special DV: the pair never breeds) is dropped.
--     The Day-Care only ever holds the player's Pokemon, which are all on
--     IVs, so it is dropped for every pair.
--   * The Egg's gender is rolled from its species' ratio and kept, as a wild
--     Pokemon's (src/Identity.lua's gender.roll).
--
-- Both through the engine's public hooks: `breeding.compatibility` (a wrap)
-- and `breeding.egg_created` (an event, where Crystal decides the Egg: the
-- pair becomes compatible; collecting it moves that same record and it
-- hatches with the same table).  Nothing is wrapped.
local Breeding = {}

Breeding.INHERITED = 3
Breeding.SHINY_PARENT_ODDS = 64
-- Before the other mods' listeners (gleaming_shiny's SHINY ODDS, the
-- abilities' slot): they see the Egg on IVs.  The bus runs the highest
-- priority first.
Breeding.PRIORITY = 500

-- A parent's six IVs; a parent still on Crystal's DVs as it would be
-- converted (DV x 2 + 1).
function Breeding.parentIvs(Ivs, mon)
  local dvs = type(mon) == "table" and mon.dvs or nil
  return Ivs.unpack(dvs) or Ivs.fromDvs(dvs)
end

-- Whether a parent is shiny: its mark, or for one still on Crystal's DVs its
-- flag or its DVs.
function Breeding.parentShiny(Ivs, Mon, mon)
  if type(mon) ~= "table" then return false end
  local mark = Ivs.shinyMark(mon.dvs)
  if mark ~= nil then return mark end
  return mon.shiny == true or (type(mon.dvs) == "table" and Mon.vanillaShiny(mon.dvs)) or false
end

-- The Egg's six IVs.  `random(a, b)` answers a..b.  Returns the IVs and,
-- for a test, which parent each inherited one came from
-- ({ attack = "mother", ... }).
function Breeding.eggIvs(Ivs, mother, father, random)
  local ivs = Ivs.roll(random)
  local from = {}
  local mine = Breeding.parentIvs(Ivs, mother)
  local his = Breeding.parentIvs(Ivs, father)
  -- Three different stats: a partial shuffle of the six.
  local order = {}
  for i, key in ipairs(Ivs.ORDER) do order[i] = key end
  for i = 1, Breeding.INHERITED do
    local j = random(i, #order)
    order[i], order[j] = order[j], order[i]
    local key = order[i]
    if random(1, 2) == 1 then
      ivs[key], from[key] = mine[key], "mother"
    else
      ivs[key], from[key] = his[key], "father"
    end
  end
  return ivs, from
end

-- The Egg's shiny roll.
function Breeding.eggShiny(Ivs, Mon, mother, father, random)
  local odds = (Breeding.parentShiny(Ivs, Mon, mother) or Breeding.parentShiny(Ivs, Mon, father))
    and Breeding.SHINY_PARENT_ODDS or Ivs.SHINY_ODDS
  return random(1, odds) == 1
end

-- The value Crystal's CheckBreedmonCompatibility gives a pair it let
-- through to `.compute`, without the "too alike" sentinel: 254 the same
-- species, 128 two, 77 less for the same original trainer.
function Breeding.valueWithoutSentinel(mon1, mon2)
  local value = (mon1.species == mon2.species) and 254 or 128
  if mon1.otId == mon2.otId then value = value - 77 end
  return value
end

-- Rewrites a Day-Care Egg on IVs.  `data` works out its stats again.
function Breeding.remake(e, egg, mother, father, data)
  local Ivs, Mon = e.Ivs, e.Mon
  local random = e.random
  local dvs = Ivs.pack((Breeding.eggIvs(Ivs, mother, father, random)), {})
  Ivs.setShinyMark(dvs, Breeding.eggShiny(Ivs, Mon, mother, father, random))
  egg.dvs = dvs
  -- Cleared so that the fields come from the marks: the gender is rolled
  -- from the species' ratio and kept (gender.roll), the shiny is the mark's.
  egg.shiny = nil
  egg.gender = nil
  if data then
    Mon.refreshStats(egg, data)
  else
    Mon.syncIdentity(egg, data)
  end
  egg.shiny = Ivs.shinyMark(dvs)
  -- An Egg is carried at zero HP.
  egg.hp = 0
  return egg
end

-- e: { Ivs, Mon, Engine (src.core.gen2.Breeding), hooks, events, random,
--      dataOf }
function Breeding.install(e)
  e.hooks:wrap("breeding.compatibility", function(nextFn, c)
    local value = nextFn()
    if value == 255 and type(c) == "table" and c.mon1 and c.mon2
      and e.Engine.dvsMatch(c.mon1, c.mon2) then
      return Breeding.valueWithoutSentinel(c.mon1, c.mon2)
    end
    return value
  end, -100)

  e.events:on("breeding.egg_created", function(p)
    local egg = type(p) == "table" and p.egg
    if type(egg) ~= "table" then return end
    Breeding.remake(e, egg, p.mother, p.father, e.dataOf())
  end, Breeding.PRIORITY)
end

return Breeding
