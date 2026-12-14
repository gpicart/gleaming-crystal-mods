-- The two rules that pass a nature on (docs/dev/natures-plan.md, pull
-- request 4), with no engine in sight:
--
--   * the Everstone: a Day-Care parent holding one (Ditto included) passes
--     its nature to the Egg, every time; with both holding one, one of the
--     two at random, as in the modern games.  Otherwise the Egg rolls one.
--   * Synchronize: when the first Pokemon of the party has it, a wild
--     Pokemon takes its nature one time in two.  An Egg at the head of the
--     party has no ability, so it never counts.
--
-- `Natures` is src/Natures.lua; `random(a, b)` answers a..b.  The engine's
-- side (when these run) is src/Roll.lua.
local Breed = {}

Breed.EVERSTONE = "EVERSTONE"
Breed.SYNCHRONIZE = "SYNCHRONIZE"
-- One time in SYNC_ODDS the wild Pokemon takes the lead's nature.
Breed.SYNC_ODDS = 2

function Breed.holdsEverstone(mon)
  return type(mon) == "table" and mon.item == Breed.EVERSTONE
end

-- The nature a Day-Care Egg gets: up, down, and the parent it came from
-- (nil when rolled).  `natureOf(mon)` answers a parent's two indexes,
-- writing its nature first if it had none; nil when it cannot.
function Breed.eggNature(Natures, mother, father, random, natureOf)
  local givers = {}
  for _, parent in ipairs({ mother, father }) do
    if Breed.holdsEverstone(parent) and natureOf(parent) ~= nil then givers[#givers + 1] = parent end
  end
  if #givers > 0 then
    local parent = givers[#givers == 1 and 1 or random(1, #givers)]
    local up, down = natureOf(parent)
    return up, down, parent
  end
  local up, down = Natures.roll(random)
  return up, down, nil
end

-- The lead Synchronize reads: the first Pokemon of the party, or nil when
-- there is none or it is an Egg.
function Breed.lead(party)
  local first = type(party) == "table" and party[1]
  if type(first) ~= "table" or first.isEgg then return nil end
  return first
end

-- The nature a wild Pokemon takes from the lead, or nil when Synchronize
-- does not apply this time.  `abilityOf(mon)` answers the lead's ability id
-- (nil when abilities are off or not installed).
function Breed.synchronize(lead, abilityOf, random, natureOf)
  if type(lead) ~= "table" or abilityOf(lead) ~= Breed.SYNCHRONIZE then return nil end
  if random(1, Breed.SYNC_ODDS) ~= 1 then return nil end
  return natureOf(lead)
end

return Breed
