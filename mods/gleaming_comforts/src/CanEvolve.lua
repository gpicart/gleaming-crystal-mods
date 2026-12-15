-- CAN EVOLVE: whether a party Pokemon can evolve now (docs/dev/options-plan.md,
-- wave 2), by Crystal's own rows (src/core/gen2/Evolution.lua):
--
--   * a stone the bag holds would evolve it (Crystal's stone use: not while
--     it holds an Everstone);
--   * or a level, happiness or Tyrogue row already holds, so the next level
--     up evolves it (an evolution cancelled with B, a happy Pichu by day...).
--
-- Trade evolutions get a mark only with TRADE EVOS on (src/TradeEvos.lua,
-- through the evolution.check hook): at level 37 or more, or with their item
-- in the bag.  An Egg gets none.
local Evolution = require("src.core.gen2.Evolution")

local CanEvolve = {}

CanEvolve.STONES = { "SUN_STONE", "MOON_STONE", "FIRE_STONE", "THUNDERSTONE", "WATER_STONE", "LEAF_STONE",
  -- TRADE EVOS' items: Crystal's check refuses them, the row's hook answers.
  "KINGS_ROCK", "METAL_COAT", "DRAGON_SCALE", "UP_GRADE" }

-- The way it can evolve now ("stone" or "level"), or nil.  `inventory` is
-- the save's bag (id -> count); `timeOfDay` is Crystal's wTimeOfDay.
function CanEvolve.now(data, mon, inventory, timeOfDay)
  if not (data and mon) or mon.isEgg or mon.egg then return nil end
  if mon.item ~= Evolution.EVERSTONE then
    for _, stone in ipairs(CanEvolve.STONES) do
      if (tonumber((inventory or {})[stone]) or 0) > 0
          and Evolution.checkMon(data, mon, { force = true, item = stone }) then
        return "stone"
      end
    end
  end
  if Evolution.checkMon(data, mon, { timeOfDay = timeOfDay }) then return "level" end
  return nil
end

return CanEvolve
