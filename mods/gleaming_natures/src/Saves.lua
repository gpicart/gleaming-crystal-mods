-- The player's Pokemon from before the mod get a nature.  A Pokemon of the
-- player's with none (one caught before the mod was installed, an Egg from
-- the Day-Care, a trade) gets one the first time the mod sees it:
--
--   * when a save is loaded;
--   * when the game is saved (whatever joined since without one);
--   * when another mod asks for a Pokemon's nature (exports.get).
--
-- The nature is not rolled: it is a sum over Crystal's four DVs and the
-- original trainer's ID (Natures.fromSum), so loading the same save twice
-- without saving gives every Pokemon the same nature.  It is written down
-- and kept from then on.  Enemy and Battle Tower Pokemon are never the
-- player's and never get one.
--
-- A Pokemon that carries a link record (it left a game with the mod and was
-- kept in one without it, src/Link.lua) gets the record's nature instead.
local Saves = {}

-- Pokemon a link announced that no trade has made the player's (src/Link.lua):
-- they get no nature.  Weak, so a finished battle's copies go.
Saves.borrowed = setmetatable({}, { __mode = "k" })

-- Set by main.lua: takes a link record off a Pokemon and writes its nature
-- (src/Link.lua); true when it did.
Saves.restore = nil

-- Gives one Pokemon its nature if its table has none.  Returns true when it
-- changed.  `data` (the game's) lets its stats be worked out again; without
-- it they are left for the next recalculation.
function Saves.stamp(Natures, Mon, mon, data)
  if type(mon) ~= "table" or type(mon.dvs) ~= "table" or Natures.has(mon.dvs) or Saves.borrowed[mon] then
    return false
  end
  if not (Saves.restore and Saves.restore(mon)) then
    Natures.write(mon.dvs, Natures.fromSum(mon.dvs, mon.otId))
  end
  -- A Pokemon in a box may carry no stats; it is worked out when read.  An
  -- Egg stays at zero HP.
  if data and mon.stats ~= nil then
    local hp = mon.hp
    Mon.refreshStats(mon, data)
    if mon.isEgg then mon.hp = hp end
  end
  return true
end

-- The Day-Care's Egg decided before the mod (Crystal decides it when the
-- pair is left, long before it is handed over): with a parent holding an
-- Everstone it takes that parent's nature (the Day-Care Man's side first
-- when both hold one, so that loading twice gives the same); otherwise the sum, below.
-- Returns true when it changed.
function Saves.stampDayCareEgg(Natures, Mon, Breed, save, data)
  local dc = type(save) == "table" and save.dayCare
  local egg = type(dc) == "table" and dc.egg
  if type(egg) ~= "table" or type(egg.dvs) ~= "table" or Natures.has(egg.dvs) then return false end
  for _, side in ipairs({ dc.man, dc.lady }) do
    local parent = type(side) == "table" and side.mon
    if Breed.holdsEverstone(parent) then
      Saves.stamp(Natures, Mon, parent, data)
      if Natures.has(parent.dvs) then
        Natures.write(egg.dvs, Natures.read(parent.dvs))
        if data then
          local hp = egg.hp
          Mon.refreshStats(egg, data)
          egg.hp = hp
        end
        return true
      end
    end
  end
  return false
end

-- Every Pokemon of a save: party, boxes, both Day-Care sides, the Egg.
function Saves.stampAll(Natures, Mon, save, data)
  local n = 0
  Mon.eachSaveMon(save, function(mon)
    if Saves.stamp(Natures, Mon, mon, data) then n = n + 1 end
  end)
  return n
end

return Saves
