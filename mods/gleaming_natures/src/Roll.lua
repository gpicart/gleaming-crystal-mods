-- New Pokemon get a nature, and an Egg whose species another mod changes
-- keeps its own (docs/dev/natures-plan.md, pull requests 1 and 4).
--
--   * Mon.randomDVs, the roll every Pokemon built with no DVs given goes
--     through (wild, gift, a wild Unown's reroll, the starter), gets a
--     nature at random on the table it answers.  A Pokemon built with DVs
--     given (a trainer's, the Battle Tower's, a scripted battle's, a
--     Day-Care Egg) has none: neutral, as in Crystal, until the player owns
--     it (src/Saves.lua).
--   * Gift.giveEgg (an Egg whose species another mod changes) builds a new
--     Egg from Crystal's four DVs only: the nature is carried over.
--
-- Both are put on when every mod has loaded (main.lua, `game.ready`),
-- outside the other mods' wraps: Gleaming IVs answers Mon.randomDVs without
-- calling the engine's, and rebuilds the Egg's table in Gift.giveEgg.
-- No public hook reaches either: they are wrapped (permission
-- engine_internals).
local Roll = {}

-- love.math.random when the game runs, math.random in a test.  Tests may set
-- Roll.random.
function Roll.random(a, b)
  if love and love.math and love.math.random then return love.math.random(a, b) end
  return math.random(a, b)
end

-- The nature a new Pokemon gets: up, down.  (Synchronize is decided in
-- the Mon.new wrap below, where a wild encounter is known.)
-- `Natures` is src/Natures.lua.
function Roll.choose(Natures)
  return Natures.roll(Roll.random)
end

-- Writes a nature (two indexes) into a Pokemon's table and works its stats
-- out again; an Egg stays at zero HP, a Pokemon at full health stays at
-- full health.
-- `data` is the game's (e.dataOf() when not given).
local function give(e, mon, up, down, data)
  if type(mon) ~= "table" or up == nil then return end
  if type(mon.dvs) ~= "table" then mon.dvs = {} end
  e.Natures.write(mon.dvs, up, down)
  data = data or (e.dataOf and e.dataOf())
  if not data then return end
  local hp, full = mon.hp, mon.hp ~= nil and mon.hp == mon.maxHp
  e.Mon.refreshStats(mon, data)
  if mon.isEgg then mon.hp = hp elseif full then mon.hp = mon.maxHp end
end
Roll.give = give

-- `breeding.egg_created`: the Egg Crystal just decided gets the Everstone's
-- nature, or a roll.  Runs after the other mods that rebuild the Egg's
-- table (Gleaming IVs).  e: { Natures, Mon, Breed, natureOf, dataOf }
function Roll.eggCreated(e, p)
  local egg = type(p) == "table" and p.egg
  if type(egg) ~= "table" then return end
  local up, down = e.Breed.eggNature(e.Natures, p.mother, p.father, Roll.random, e.natureOf)
  give(e, egg, up, down)
end

-- `egg.hatched`: the hatchling is built from the Egg's own table, so it
-- already has the nature; one that has none (another mod built it again)
-- takes the Egg's, or rolls one.
function Roll.hatched(e, p)
  local mon = type(p) == "table" and p.mon
  if type(mon) ~= "table" or e.Natures.has(mon.dvs) then return end
  local egg = p.egg
  if type(egg) == "table" and e.Natures.has(egg.dvs) then
    give(e, mon, e.Natures.read(egg.dvs))
  else
    give(e, mon, e.Natures.roll(Roll.random))
  end
end

-- e: { Natures, Mon, Patch, Gift?, Unown?, Breed?, partyOf?, abilityOf?,
--      natureOf?, dataOf? }
function Roll.install(e)
  local Natures, Mon, Patch = e.Natures, e.Mon, e.Patch

  Patch.wrap(Mon, "randomDVs", "gleaming_natures.randomDVs", function(original, ...)
    local dvs = original(...)
    if type(dvs) == "table" and not Natures.has(dvs) then
      Natures.write(dvs, Roll.choose(Natures))
    end
    return dvs
  end)

  if e.Gift then
    Patch.wrap(e.Gift, "giveEgg", "gleaming_natures.egg", function(original, data, ctx, save, egg, ...)
      local out = original(data, ctx, save, egg, ...)
      local old = type(egg) == "table" and egg.dvs
      if out ~= egg and type(out) == "table" and type(out.dvs) == "table" and Natures.has(old) then
        Natures.write(out.dvs, Natures.read(old))
        Mon.refreshStats(out, data)
        out.hp = 0
      end
      return out
    end)
  end

  if e.Breed then
    -- Tables Unown.wildDVs rolled for an encounter, told apart from fixed
    -- DVs (a roaming beast's) when Mon.new gets them.
    local fresh = setmetatable({}, { __mode = "k" })
    if e.Unown then
      Patch.wrap(e.Unown, "wildDVs", "gleaming_natures.unown", function(original, ...)
        local dvs = original(...)
        if type(dvs) == "table" then fresh[dvs] = true end
        return dvs
      end)
    end
    Patch.wrap(Mon, "new", "gleaming_natures.wild", function(original, data, species, level, opts, ...)
      local mon = original(data, species, level, opts, ...)
      if type(mon) ~= "table" or type(opts) ~= "table" or not opts.wild or type(mon.dvs) ~= "table" then
        return mon
      end
      local rolled = opts.dvs == nil or fresh[opts.dvs]
      if not rolled and Natures.has(mon.dvs) then return mon end
      local up, down = e.Breed.synchronize(e.Breed.lead(e.partyOf and e.partyOf()),
        e.abilityOf or function() return nil end, Roll.random, e.natureOf or function() return nil end)
      if up == nil and not Natures.has(mon.dvs) then up, down = Natures.roll(Roll.random) end
      if up ~= nil then give(e, mon, up, down, data) end
      return mon
    end)
  end
end

return Roll
