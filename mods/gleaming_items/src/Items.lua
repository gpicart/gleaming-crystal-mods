-- The battle items (docs/dev/items-plan.md): twelve held items Crystal does
-- not have, with Gleaming Crystal's numbers (Polished Crystal 3.2.3's, the
-- modern games').  This file is the list and the pure rules; Rules.lua puts
-- them into the battle.
--
--   MUSCLE BAND   physical moves x1.1
--   WISE GLASSES  special moves x1.1
--   EXPERT BELT   super effective moves x1.2
--   LIFE ORB      damaging moves x1.3; the holder loses a tenth of its max
--                 HP after a move that dealt damage
--   CHOICE BAND   physical moves x1.5; locked into the first move used
--   CHOICE SPECS  special moves x1.5; the same lock
--   CHOICE SCARF  Speed x1.5; the same lock
--   EVIOLITE      Defense and Special Defense x1.5 while it can evolve
--   ASSAULT VEST  special moves on the holder x2/3 (Special Defense x1.5);
--                 status moves can't be chosen
--   FOCUS SASH    at full HP, a hit that would knock the holder out leaves
--                 it 1 HP; used up, back after the battle
--   ROCKY HELMET  a contact move's attacker loses a sixth of its max HP
--   SHELL BELL    the holder heals an eighth of the damage its move dealt
local Items = {}

-- The held item the new ones copy (pocket, menus): in Gold, Silver and
-- Crystal alike.
Items.TEMPLATE = "EXP_SHARE"

-- id, name (12 letters at most), price, words (two lines of 18).
Items.LIST = {
  { id = "MUSCLE_BAND", name = "MUSCLE BAND", price = 4000,
    description = "Boosts physical<NEXT>moves a little." },
  { id = "WISE_GLASSES", name = "WISE GLASSES", price = 4000,
    description = "Boosts special<NEXT>moves a little." },
  { id = "EXPERT_BELT", name = "EXPERT BELT", price = 4000,
    description = "Powers up super-<NEXT>effective moves." },
  { id = "LIFE_ORB", name = "LIFE ORB", price = 4000,
    description = "Boosts moves, but<NEXT>costs some HP." },
  { id = "CHOICE_BAND", name = "CHOICE BAND", price = 4000,
    description = "Boosts ATTACK, but<NEXT>allows one move." },
  { id = "CHOICE_SPECS", name = "CHOICE SPECS", price = 4000,
    description = "Ups SPCL.ATK, but<NEXT>allows one move." },
  { id = "CHOICE_SCARF", name = "CHOICE SCARF", price = 4000,
    description = "Boosts SPEED, but<NEXT>allows one move." },
  { id = "EVIOLITE", name = "EVIOLITE", price = 2000,
    description = "Raises defenses if<NEXT>it can evolve." },
  { id = "ASSAULT_VEST", name = "ASSAULT VEST", price = 4000,
    description = "Ups SPCL.DEF, but<NEXT>no status moves." },
  { id = "FOCUS_SASH", name = "FOCUS SASH", price = 4000,
    description = "Endures one KO hit<NEXT>from full HP." },
  { id = "ROCKY_HELMET", name = "ROCKY HELMET", price = 4000,
    description = "Hurts foes that<NEXT>make contact." },
  { id = "SHELL_BELL", name = "SHELL BELL", price = 4000,
    description = "Restores HP when<NEXT>it hits a foe." },
}

Items.BY_ID, Items.IDS = {}, {}
for i, entry in ipairs(Items.LIST) do
  Items.BY_ID[entry.id] = entry
  Items.IDS[i] = entry.id
end

-- Factors as { numerator, denominator }.
Items.CATEGORY = { MUSCLE_BAND = "physical", WISE_GLASSES = "special" }
Items.CATEGORY_BOOST = { 11, 10 }
Items.CHOICE = { CHOICE_BAND = "physical", CHOICE_SPECS = "special" }
Items.CHOICE_BOOST = { 3, 2 }
Items.LIFE_ORB_BOOST = { 13, 10 }
Items.LIFE_ORB_COST = 10      -- a tenth of the max HP
Items.EXPERT_BELT_BOOST = { 6, 5 }
Items.ASSAULT_VEST_CUT = { 2, 3 }
Items.SCARF_SPEED = { 3, 2 }
Items.EVIOLITE_DEFENSE = { 3, 2 }
Items.HELMET_COST = 6         -- a sixth of the attacker's max HP
Items.BELL_SHARE = 8          -- an eighth of the damage dealt
Items.CHOICE_LOCK = { CHOICE_BAND = true, CHOICE_SPECS = true, CHOICE_SCARF = true }

-- The item's record: the template's attributes (pocket, menus), its own id,
-- name, words and price, and no held effect of Crystal's (the rules read
-- the item's id).
function Items.item(template, entry)
  local out = {}
  for k, v in pairs(template or {}) do
    if k ~= "index" and k ~= "source" then out[k] = v end
  end
  out.id, out.name, out.description, out.price = entry.id, entry.name, entry.description, entry.price
  out.heldEffect, out.heldParameter = "HELD_NONE", 0
  -- Only held: Gleaming Menus shows it in the bag's Held items pocket
  -- (no held effect of Crystal's would put it in Items).
  out.bagPocket = "HELD"
  out.pocket = out.pocket or "ITEM"
  out.fieldMenu = out.fieldMenu or "ITEMMENU_NOUSE"
  out.battleMenu = out.battleMenu or "ITEMMENU_NOUSE"
  if out.canToss == nil then out.canToss = true end
  if out.canSelect == nil then out.canSelect = false end
  return out
end

-- The factor the attacker's item gives a damaging hit, or nil.
--   physical  the move is physical (else special)
--   eff       the type matchup in tenths (20 = super effective)
function Items.attackFactor(item, physical, eff)
  local want = Items.CATEGORY[item]
  if want then
    if (want == "physical") == physical then return Items.CATEGORY_BOOST end
    return nil
  end
  want = Items.CHOICE[item]
  if want then
    if (want == "physical") == physical then return Items.CHOICE_BOOST end
    return nil
  end
  if item == "LIFE_ORB" then return Items.LIFE_ORB_BOOST end
  if item == "EXPERT_BELT" and (eff or 10) > 10 then return Items.EXPERT_BELT_BOOST end
  return nil
end

-- The factor the defender's item gives a damaging hit, or nil.
function Items.defenseFactor(item, physical)
  if item == "ASSAULT_VEST" and not physical then return Items.ASSAULT_VEST_CUT end
  return nil
end

-- Whether a species has an evolution (Eviolite).  `def` is its record.
function Items.canEvolve(def)
  return type(def) == "table" and type(def.evolutions) == "table" and next(def.evolutions) ~= nil
end

-- A Speed with the holder's item.
function Items.speed(item, speed)
  if item == "CHOICE_SCARF" then
    return math.floor(speed * Items.SCARF_SPEED[1] / Items.SCARF_SPEED[2])
  end
  return speed
end

-- What Life Orb costs a holder with `maxHp`: a tenth, at least 1.
function Items.lifeOrbCost(maxHp)
  return math.max(1, math.floor((tonumber(maxHp) or 0) / Items.LIFE_ORB_COST))
end

-- What the Rocky Helmet costs an attacker with `maxHp`: a sixth, at least 1.
function Items.helmetCost(maxHp)
  return math.max(1, math.floor((tonumber(maxHp) or 0) / Items.HELMET_COST))
end

-- What the Shell Bell gives back for `dealt`: an eighth, at least 1.
function Items.bellHeal(dealt)
  if (tonumber(dealt) or 0) <= 0 then return 0 end
  return math.max(1, math.floor(dealt / Items.BELL_SHARE))
end

-- Whether a hit of `damage` on a holder with `hp` of `maxHp` is held by the
-- Focus Sash: it is at full HP and the hit would knock it out.
function Items.sashHolds(hp, maxHp, damage)
  return (hp or 0) > 1 and hp >= (maxHp or 0) and (damage or 0) >= hp
end

-- Why `moveId` can't be chosen by a holder of `item`, or nil: "choice"
-- (locked into `lockedMove`, another move) or "vest" (a status move under
-- the Assault Vest; `isStatus` answers it).
function Items.lockOf(item, moveId, lockedMove, isStatus)
  if Items.CHOICE_LOCK[item] and lockedMove and moveId ~= lockedMove then return "choice" end
  if item == "ASSAULT_VEST" and isStatus then return "vest" end
  return nil
end

return Items
