-- Who stands in the squad and what driving it out pays.
--
--   * grunts: a Rocket or a Rocket girl by the period's hash, Crystal's
--     GRUNTM and GRUNTF classes ("ROCKET GRUNT");
--   * the executive: Crystal's EXECUTIVEM and EXECUTIVEF in turn, period
--     after period ("ROCKET EXECUTIVE", decision 11: Crystal's class
--     names);
--   * the prize, given by the executive once beaten: one of PRIZES by the
--     period's hash, or one period in ten the Master Ball (gpicart's pick,
--     2026-12-09).  The class's prize money comes with the battle.
local Rotation = require(((...) or ""):gsub("Squad$", "Rotation"))

local Squad = {}

Squad.GRUNTS = {
  { class = "GRUNTM", sprite = "SPRITE_ROCKET" },
  { class = "GRUNTF", sprite = "SPRITE_ROCKET_GIRL" },
}
Squad.EXECUTIVES = {
  { class = "EXECUTIVEM", sprite = "SPRITE_ROCKET" },
  { class = "EXECUTIVEF", sprite = "SPRITE_ROCKET_GIRL" },
}

Squad.PRIZES = {
  { "NUGGET", 1 }, { "PP_UP", 1 }, { "RARE_CANDY", 3 }, { "MAX_REVIVE", 2 }, { "MAX_ELIXER", 1 },
  { "BIG_PEARL", 2 }, { "LEFTOVERS", 1 },
}
Squad.MASTER = { "MASTER_BALL", 1 }
Squad.MASTER_ONE_IN = 10

-- Slot `slot` (1..3 a grunt, 4 the executive) of `period`'s squad:
-- { class, sprite, executive, seed }.
function Squad.member(period, trainerId, slot)
  local seed = Rotation.hash(period, trainerId or 0, slot, Rotation.SALT)
  if slot == Rotation.SQUAD then
    local e = Squad.EXECUTIVES[period % #Squad.EXECUTIVES + 1]
    return { class = e.class, sprite = e.sprite, executive = true, seed = seed }
  end
  local g = Squad.GRUNTS[seed % #Squad.GRUNTS + 1]
  return { class = g.class, sprite = g.sprite, executive = false, seed = seed }
end

-- The executive's prize: { item, quantity }.
function Squad.prize(period, trainerId)
  local h = Rotation.hash(period, trainerId or 0, Rotation.SALT, 9)
  if h % Squad.MASTER_ONE_IN == 0 then return Squad.MASTER end
  return Squad.PRIZES[math.floor(h / Squad.MASTER_ONE_IN) % #Squad.PRIZES + 1]
end

-- Every prize the executive can give, the Master Ball last.
function Squad.allPrizes()
  local out = {}
  for i, p in ipairs(Squad.PRIZES) do out[i] = p end
  out[#out + 1] = Squad.MASTER
  return out
end

return Squad
