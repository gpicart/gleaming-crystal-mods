-- EVs after a battle: what a defeated Pokemon gives, and the stats worked out
-- again when the battle is over.  None of it has a public hook, so three
-- engine functions are wrapped (permission engine_internals):
--
--   * `Mon.gainStatExp(mon, loserDef, participants, doubled, halved)`
--     (src/battle/gen2/Mon.lua), which Crystal's experience pass calls for
--     every Pokemon it pays (Battle:giveExperiencePass).  It now adds the
--     species' yield (src/Yields.lua) to the EVs: whole, whatever the
--     number of participants (`participants` is ignored) and whether or not
--     an Exp. Share is held (`halved` is ignored), doubled by Pokerus
--     (`doubled`), stopped at 252 a stat and 510 in all.
--   * `Battle:awardExperience(loser)` (src/battle/gen2/Battle.lua), one call
--     per defeated Pokemon.  It tells the gain which species fell, and that a
--     Pokemon is paid once per defeated Pokemon: Crystal pays an Exp. Share
--     holder that also fought twice (a pass for the participants, a pass for
--     the holders), the modern games once.  A link battle and the Battle
--     Tower stop there before anything is paid, as in Crystal.
--   * `battle.ended` (an event, not a wrap): every Pokemon that gained has
--     its stats worked out again, its current HP rising by what its maximum
--     rose, so a level 100 Pokemon grows too.  A Pokemon that leveled up in
--     the battle already counted its EVs (Crystal pays stat experience before
--     the experience points), and working it out again changes nothing.
local Gain = {}

local current = nil  -- { species, paid = {mon=true} } for the defeated Pokemon being paid
local pending = setmetatable({}, { __mode = "k" })  -- mons whose stats wait for the battle's end

-- The species id behind a species record, for a gain called outside
-- Battle:awardExperience (another mod paying stat experience itself).
local function speciesOf(data, def)
  local pokemon = data and data.pokemon
  if type(pokemon) ~= "table" or def == nil then return nil end
  for id, d in pairs(pokemon) do
    if d == def then return id end
  end
  return nil
end

-- Works a Pokemon's stats out again; the current HP moves by what the
-- maximum moved (never below 1, a fainted Pokemon stays at 0).
function Gain.refresh(Mon, mon, data)
  if type(mon) ~= "table" or not data then return end
  local hp, before = mon.hp, mon.maxHp or (mon.stats and mon.stats.hp)
  Mon.refreshStats(mon, data)
  if hp == nil or before == nil or mon.maxHp == nil then return end
  if hp <= 0 then
    mon.hp = 0
  else
    mon.hp = math.max(1, math.min(mon.maxHp, hp + (mon.maxHp - before)))
  end
end

-- `dataOf()` gives the game's data when nothing nearer does.
function Gain.install(Patch, Mon, Battle, Evs, Yields, Saves, dataOf)
  Patch.wrap(Battle, "awardExperience", "gleaming_evs.awardExperience", function(original, self, loser, ...)
    local outer = current
    current = { species = loser and loser.species, paid = {} }
    local ok, a, b, c = pcall(original, self, loser, ...)
    current = outer
    if not ok then error(a, 0) end
    return a, b, c
  end)

  Patch.wrap(Mon, "gainStatExp", "gleaming_evs.gainStatExp", function(original, mon, loserDef, ...)
    if type(mon) ~= "table" then return original(mon, loserDef, ...) end
    local doubled = select(2, ...)
    -- The engine makes new Pokemon on Crystal's five words: they become EVs
    -- here, the first time they earn any.
    Saves.convert(Evs, Mon, mon, nil)
    local nothing = Evs.add(mon.statExp, nil, 1)
    if current and current.paid[mon] then return nothing end
    local species = current and current.species or speciesOf(dataOf(), loserDef)
    if current then current.paid[mon] = true end
    local gains = Evs.add(mon.statExp, Yields.of(species), doubled and 2 or 1)
    pending[mon] = true
    return gains
  end)
end

-- The battle's end: every Pokemon that gained, its stats worked out again.
function Gain.settle(Mon, data)
  local n = 0
  for mon in pairs(pending) do
    pending[mon] = nil
    Gain.refresh(Mon, mon, data)
    n = n + 1
  end
  return n
end

return Gain
