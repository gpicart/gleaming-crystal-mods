-- The bosses' bags on HARD and ULTRA (docs/dev/boss-bags-plan.md, PR 1).
--
-- Crystal gives a class two item slots (TRNATTR_ITEM1/2); gen1recomp copies
-- them into each battle's own `trainer.items`, and the AI drinks one when
-- its highest-level Pokemon is at half HP or less.  Falkner, Bugsy,
-- Whitney, Morty, the rival and the executives carry nothing, so on HARD
-- they never healed (the owner's report, 2026-12-15).
--
-- On HARD and ULTRA a boss (Difficulty.BOSS_CLASSES, not its untouched
-- first battles) gets healing items only (the owner's pick: no X items):
--   * the potion follows the team's top level: Super Potion up to 19,
--     Hyper Potion 20 to 39, Max Potion 40 to 54, Full Restore from 55;
--     the bag's own potions are lifted to that step, never lowered;
--   * HARD brings 1 heal up to 4 badges and 2 from the 5th (Johto and
--     Kanto together); ULTRA one more.  A Full Heal is not a heal; a bag
--     that already carries more (Red and Blue's two Full Restores) keeps
--     them;
--   * a class that brings its own bag per battle (Bag.OWN_BAG_CLASSES:
--     Cap and Laser, added by gleaming_rivals) keeps it as written on
--     HARD; ULTRA adds one more of its best heal.
--   * Crystal's other items (Full Heal, Janine's Dire Hit) stay.
--
-- Only the battle's own copy changes: the class record keeps Crystal's,
-- so NORMAL and the next battle see Crystal's bag.  Gleaming Scaling's
-- `liftBag` may run before or after: both only lift.
local Bag = {}

-- Heals by strength.
Bag.RANK = { POTION = 1, SUPER_POTION = 2, HYPER_POTION = 3, MAX_POTION = 4, FULL_RESTORE = 5 }

-- The potion for a team's top level: { highest level, item }, in order.
Bag.STEPS = {
  { 19, "SUPER_POTION" },
  { 39, "HYPER_POTION" },
  { 54, "MAX_POTION" },
  { math.huge, "FULL_RESTORE" },
}

-- HARD's heals: this many up to Bag.MORE_FROM - 1 badges, one more from it.
Bag.HARD_HEALS, Bag.MORE_FROM = 1, 5

-- Classes that bring their own bag per battle (gleaming_rivals adds Cap's
-- and Laser's).
Bag.OWN_BAG_CLASSES = {}

function Bag.isHeal(id) return Bag.RANK[id] ~= nil end

function Bag.potionFor(top)
  top = tonumber(top) or 0
  for _, step in ipairs(Bag.STEPS) do
    if top <= step[1] then return step[2] end
  end
  return "FULL_RESTORE"
end

-- How many heals a boss carries: 0 on NORMAL.
function Bag.heals(difficulty, badges)
  if difficulty ~= "hard" and difficulty ~= "ultra" then return 0 end
  local n = Bag.HARD_HEALS
  if (tonumber(badges) or 0) >= Bag.MORE_FROM then n = n + 1 end
  if difficulty == "ultra" then n = n + 1 end
  return n
end

function Bag.topLevel(party)
  local top = 0
  for _, mon in ipairs(type(party) == "table" and party or {}) do
    if type(mon) == "table" then top = math.max(top, tonumber(mon.level) or 0) end
  end
  return top
end

-- Fills `items` (the battle's own list of item ids) in place.
-- ctx = { difficulty = "normal"|"hard"|"ultra", badges = n, top = level,
-- ownBag = bool }.  Answers how many items were added or lifted.
function Bag.fill(items, ctx)
  if type(items) ~= "table" or type(ctx) ~= "table" then return 0 end
  local want = Bag.heals(ctx.difficulty, ctx.badges)
  if want == 0 then return 0 end
  local changed = 0
  if ctx.ownBag then
    if ctx.difficulty ~= "ultra" then return 0 end
    local best
    for _, id in ipairs(items) do
      if Bag.isHeal(id) and (not best or Bag.RANK[id] > Bag.RANK[best]) then best = id end
    end
    items[#items + 1] = best or Bag.potionFor(ctx.top)
    return 1
  end
  local potion = Bag.potionFor(ctx.top)
  local have = 0
  for i, id in ipairs(items) do
    if Bag.isHeal(id) then
      have = have + 1
      if Bag.RANK[id] < Bag.RANK[potion] then items[i] = potion; changed = changed + 1 end
    end
  end
  for _ = have + 1, want do
    items[#items + 1] = potion
    changed = changed + 1
  end
  return changed
end

-- `battle.started` for a trainer battle: fills the boss's bag.
-- deps = { difficulty(), badges(), isBoss(classId), untouched(memberId) }.
function Bag.onBattle(payload, deps)
  if type(payload) ~= "table" or payload.kind ~= "trainer" then return 0 end
  local b, trainer = payload.battle, payload.trainer
  if type(b) ~= "table" or type(trainer) ~= "table" then return 0 end
  local classId = trainer.classId or trainer.class
  if not deps.isBoss(classId) then return 0 end
  if deps.untouched(trainer.memberId) then return 0 end
  if type(trainer.items) ~= "table" then trainer.items = {} end
  return Bag.fill(trainer.items, {
    difficulty = deps.difficulty(),
    badges = deps.badges(),
    top = Bag.topLevel(b.enemyParty),
    ownBag = Bag.OWN_BAG_CLASSES[classId] == true,
  })
end

return Bag
