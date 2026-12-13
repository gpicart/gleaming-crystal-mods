-- The achievements (docs/dev/events-plan.md, gleaming_records PR 3): five
-- of the counters pay Crystal's items at fixed tiers, each tier once in a
-- save:
--
--   Trainers  10, 50, 100, 250, 500       potions and status heals
--   Wild KOs  10, 50, 100, 250, 500       Poke, Great and Ultra Balls
--   Caught    10, 25, 50, 100, 200        Kurt's balls
--   Hatched   1, 5, 10, 25, 50            Rare Candies, PP Ups, vitamins
--   Steps     1,000 to 100,000            Repels
--
-- No achievement for the shinies met (luck) or the play time.  The box
-- shows on the map once the world is idle (never inside a battle or a
-- script): "Achievement!" and the counter, then each item.  A full pocket
-- sends the item to the PC, with a line.  A save that already passed
-- tiers when the mod was installed cannot have: the counters start at zero.
--
-- The tiers paid are kept in the mod's save data: { trainerWins = 2, ... }.
local Achievements = {}

Achievements.KEY = "achievements"
Achievements.ORDER = { "trainerWins", "wildKOs", "caught", "hatched", "steps" }

local APRICORN = { "FRIEND_BALL", "LEVEL_BALL", "LURE_BALL", "FAST_BALL", "HEAVY_BALL", "MOON_BALL", "LOVE_BALL" }
local function each(list, n)
  local out = {}
  for i, id in ipairs(list) do out[i] = { id, n } end
  return out
end

Achievements.TIERS = {
  trainerWins = {
    { at = 10, items = { { "POTION", 3 }, { "ANTIDOTE", 1 }, { "PARLYZ_HEAL", 1 } } },
    { at = 50, items = { { "SUPER_POTION", 3 }, { "AWAKENING", 1 }, { "BURN_HEAL", 1 }, { "ICE_HEAL", 1 } } },
    { at = 100, items = { { "HYPER_POTION", 3 }, { "FULL_HEAL", 2 }, { "REVIVE", 1 } } },
    { at = 250, items = { { "MAX_POTION", 3 }, { "FULL_HEAL", 3 }, { "REVIVE", 2 } } },
    { at = 500, items = { { "FULL_RESTORE", 3 }, { "MAX_REVIVE", 2 } } },
  },
  wildKOs = {
    { at = 10, items = { { "POKE_BALL", 5 } } },
    { at = 50, items = { { "GREAT_BALL", 5 } } },
    { at = 100, items = { { "GREAT_BALL", 10 } } },
    { at = 250, items = { { "ULTRA_BALL", 10 } } },
    { at = 500, items = { { "ULTRA_BALL", 20 } } },
  },
  caught = {
    { at = 10, items = { { "FRIEND_BALL", 2 } } },
    { at = 25, items = { { "LEVEL_BALL", 2 }, { "LURE_BALL", 2 } } },
    { at = 50, items = { { "FAST_BALL", 2 }, { "HEAVY_BALL", 2 }, { "MOON_BALL", 2 } } },
    { at = 100, items = each(APRICORN, 2) },
    { at = 200, items = each(APRICORN, 3) },
  },
  hatched = {
    { at = 1, items = { { "RARE_CANDY", 1 } } },
    { at = 5, items = { { "PP_UP", 1 } } },
    { at = 10, items = { { "HP_UP", 1 }, { "PROTEIN", 1 }, { "IRON", 1 }, { "CARBOS", 1 }, { "CALCIUM", 1 } } },
    { at = 25, items = { { "RARE_CANDY", 3 } } },
    { at = 50, items = { { "PP_UP", 3 } } },
  },
  steps = {
    { at = 1000, items = { { "REPEL", 3 } } },
    { at = 5000, items = { { "SUPER_REPEL", 3 } } },
    { at = 10000, items = { { "MAX_REPEL", 3 } } },
    { at = 50000, items = { { "MAX_REPEL", 5 } } },
    { at = 100000, items = { { "MAX_REPEL", 10 } } },
  },
}

-- The line under "Achievement!": the counter as the RECORDS page names
-- it, and the tier.
Achievements.LABEL = {
  trainerWins = "Trainers", wildKOs = "Wild KOs", caught = "Caught", hatched = "Hatched", steps = "Steps",
}

-- A number with commas (10,000).
function Achievements.number(n)
  local s = tostring(math.floor(n))
  local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return (out:gsub("^,", ""))
end

function Achievements.paid(store, key)
  local t = store and store:get(Achievements.KEY)
  return type(t) == "table" and math.floor(tonumber(t[key]) or 0) or 0
end

-- The tiers reached and not paid yet, in order: { key, index, at, items }.
-- `count(key)` gives a counter's value.
function Achievements.due(store, count)
  local out = {}
  for _, key in ipairs(Achievements.ORDER) do
    local value = count(key) or 0
    local tiers = Achievements.TIERS[key]
    for i = Achievements.paid(store, key) + 1, #tiers do
      if value < tiers[i].at then break end
      out[#out + 1] = { key = key, index = i, at = tiers[i].at, items = tiers[i].items }
    end
  end
  return out
end

-- Marks a tier paid (only the next one in its row).
function Achievements.markPaid(store, key, index)
  local t = store:get(Achievements.KEY)
  if type(t) ~= "table" then
    t = {}
    store:set(Achievements.KEY, t)
  end
  if index == (tonumber(t[key]) or 0) + 1 then t[key] = index end
end

-- The boxes of one tier: the title, then one per item.  `name(id)` gives
-- an item's name, `player` the player's name, `toPc[i]` true when the i-th
-- item went to the PC.  Every line fits Crystal's box (18 letters).
function Achievements.lines(tier, name, player, toPc)
  local out = { ("Achievement!\n%s: %s"):format(Achievements.LABEL[tier.key], Achievements.number(tier.at)) }
  for i, item in ipairs(tier.items) do
    local n = item[2] > 1 and ("×" .. item[2]) or ""
    if toPc and toPc[i] then
      out[#out + 1] = ("%s%s went\nto your PC."):format(name(item[1]), n)
    else
      out[#out + 1] = ("%s received\n%s%s."):format(player, name(item[1]), n)
    end
  end
  return out
end

return Achievements
