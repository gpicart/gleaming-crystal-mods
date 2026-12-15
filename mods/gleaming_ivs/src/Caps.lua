-- Bottle Caps and Hyper Training (docs/dev/casual-cup-shiny-plan.md,
-- section 3, pull request 1): the two items and the rule.  Pure; tested
-- without LOVE (tests/caps_test.lua).
--
--   BOTTLE CAP   one IV to 31, the stat the player picks.
--   GOLD CAP     all six IVs to 31.
--
-- Neither is used from the bag: the Hyper Trainer in Goldenrod
-- (src/HyperTrainer.lua) takes them.  Both copy NUGGET's attributes (the
-- ITEM pocket, no use from the bag), with no price: a mart pays nothing
-- for them, as for Crystal's other priceless items.  Only the Hyper
-- Trainer sells them, with CASUAL, at his own prices on his rows.
local Caps = {}

Caps.BOTTLE, Caps.GOLD = "BOTTLE_CAP", "GOLD_CAP"
Caps.TEMPLATE = "NUGGET"
Caps.LIST = {
  { id = Caps.BOTTLE, name = "BOTTLE CAP", price = 0,
    description = "Maxes one stat at<NEXT>the HYPER TRAINER." },
  { id = Caps.GOLD, name = "GOLD CAP", price = 0,
    description = "Maxes all stats at<NEXT>the HYPER TRAINER." },
}

-- The six stats in the order a menu shows them (HP, ATTACK, DEFENSE,
-- SPCL.ATK, SPCL.DEF, SPEED), and their names in Crystal's letters.
Caps.STATS = { "hp", "attack", "defense", "specialAttack", "specialDefense", "speed" }
Caps.STAT_NAMES = {
  hp = "HP", attack = "ATTACK", defense = "DEFENSE",
  specialAttack = "SPCL.ATK", specialDefense = "SPCL.DEF", speed = "SPEED",
}
local KNOWN = {}
for _, k in ipairs(Caps.STATS) do KNOWN[k] = true end

-- The item's record: the template's attributes, its own id, name, price
-- and words.
function Caps.item(template, entry)
  local out = {}
  for k, v in pairs(template or {}) do
    if k ~= "index" and k ~= "source" then out[k] = v end
  end
  out.id, out.name, out.description, out.price = entry.id, entry.name, entry.description, entry.price
  out.pocket = out.pocket or "ITEM"
  out.fieldMenu = "ITEMMENU_NOUSE"
  out.battleMenu = "ITEMMENU_NOUSE"
  out.keyItem = nil
  if out.canToss == nil then out.canToss = true end
  if out.canSelect == nil then out.canSelect = false end
  return out
end

-- Hyper Training on six IVs: `stat` one of Caps.STATS (one stat) or nil
-- (all six), to `max`.  Answers the new IVs as a new table, or nil when
-- nothing would change (or `stat` is not a stat).
function Caps.train(ivs, stat, max)
  if stat ~= nil and not KNOWN[stat] then return nil end
  max = tonumber(max) or 31
  local out, changed = {}, false
  for _, k in ipairs(Caps.STATS) do
    local v = tonumber(ivs and ivs[k]) or 0
    if (stat == nil or stat == k) and v < max then v, changed = max, true end
    out[k] = v
  end
  return changed and out or nil
end

-- Which cap a training takes: GOLD CAP for all six, BOTTLE CAP for one.
function Caps.costOf(stat) return stat == nil and Caps.GOLD or Caps.BOTTLE end

-- The stat menu's rows: "HP        12", the IV after the name.
function Caps.statRows(ivs)
  local out = {}
  for i, k in ipairs(Caps.STATS) do
    out[i] = ("%-9s%2d"):format(Caps.STAT_NAMES[k], tonumber(ivs and ivs[k]) or 0)
  end
  return out
end

return Caps
