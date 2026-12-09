-- Wave 3 (docs/dev/abilities-plan.md, pull request 6): what happens after
-- a hit lands, read from the engine's battle.damage_dealt (a hit a
-- Substitute took raises nothing, so it reaches none of these).
--
-- A contact move (src/Flags.lua) on the holder:
--   Static       30%: the attacker is paralyzed (not an Electric type).
--   Poison Point 30%: poisoned (not Poison or Steel).
--   Flame Body   30%: burned (not Fire).
--   Effect Spore 30%: poison 9, paralysis 10, sleep 11 in a hundred; Grass
--                types and Overcoat are immune.
--   Cute Charm   30%: the attacker falls in love (opposite genders).
--   Aftermath    the holder fainted: the attacker loses a quarter of its HP
--                (Damp on either side stops it).
-- The attacker's own contact move:
--   Poison Touch 30%: the target is poisoned.
-- Any hit on the holder:
--   Weak Armor   a physical hit: Defense down one, Speed up two.
--   Justified    a Dark move: Attack up one.
--   Rattled      a Bug, Ghost or Dark move: Speed up one (Intimidate too,
--                in src/FirstRules.lua).
local Wave3 = require(((...):gsub("ContactRules$", "Wave3")))

local ContactRules = {}

ContactRules.WORKS = { "STATIC", "POISON_POINT", "FLAME_BODY", "EFFECT_SPORE", "CUTE_CHARM",
  "AFTERMATH", "POISON_TOUCH", "WEAK_ARMOR", "JUSTIFIED", "RATTLED" }

ContactRules.STATUS = {
  STATIC = { "paralyze", "ELECTRIC" },
  POISON_POINT = { "poison", "POISON", "STEEL" },
  FLAME_BODY = { "burn", "FIRE" },
}
ContactRules.RATTLED_TYPES = { BUG = true, GHOST = true, DARK = true }

-- Status on `mon` from `holder`'s ability, quietly refused when it cannot
-- land (a status already, an immune type).  Announces only when it lands.
function ContactRules.afflict(b, mon, status, holder, id, say, immune1, immune2)
  if not Wave3.alive(mon) or mon.status then return false end
  if immune1 and Wave3.hasType(b, mon, immune1) then return false end
  if immune2 and Wave3.hasType(b, mon, immune2) then return false end
  if (status == "poison") and (Wave3.hasType(b, mon, "POISON") or Wave3.hasType(b, mon, "STEEL")) then
    return false
  end
  if b:safeguarded(mon) then return false end
  say(b, holder, id)
  return b:applyStatus(mon, status, holder, { secondary = true })
end

local function anyDamp(b, abilityOf)
  for _, mon in ipairs({ b.player, b.enemy }) do
    if Wave3.alive(mon) and abilityOf(b, mon) == "DAMP" then return true end
  end
  return false
end

-- What any hit does to the holder's own stats (it must still stand).
function ContactRules.struck(b, holder, theirs, def, kind, ctx)
  if not Wave3.alive(holder) then return end
  local say = function() ctx.say(b, holder, theirs) end
  if theirs == "WEAK_ARMOR" and kind == "physical" then
    say()
    b:changeStage(holder, "defense", -1)
    b:changeStage(holder, "speed", 2)
  elseif theirs == "JUSTIFIED" and def.type == "DARK" then
    Wave3.selfStage(b, holder, "attack", 1, say)
  elseif theirs == "RATTLED" and ContactRules.RATTLED_TYPES[def.type] then
    Wave3.selfStage(b, holder, "speed", 1, say)
  end
end

-- The holder's contact ability on the attacker, by id:
-- fn(b, attacker, holder, mine, ctx).
ContactRules.ON_CONTACT = {}
local C = ContactRules.ON_CONTACT

for id, row in pairs(ContactRules.STATUS) do
  C[id] = function(b, attacker, holder, _, ctx)
    if Wave3.roll(b, 10) < 3 then
      ContactRules.afflict(b, attacker, row[1], holder, id, ctx.say, row[2], row[3])
    end
  end
end

C.AFTERMATH = function(b, attacker, holder, _, ctx)
  if Wave3.alive(holder) or anyDamp(b, ctx.abilityOf) then return end
  ctx.say(b, holder, "AFTERMATH")
  Wave3.hurt(b, attacker, Wave3.maxHp(attacker) / 4, ctx.abilityOf)
end

C.EFFECT_SPORE = function(b, attacker, holder, mine, ctx)
  if Wave3.hasType(b, attacker, "GRASS") or mine == "OVERCOAT" then return end
  local r = Wave3.roll(b, 100)
  local status = r < 9 and "poison" or r < 19 and "paralyze" or r < 30 and "sleep" or nil
  if status then ContactRules.afflict(b, attacker, status, holder, "EFFECT_SPORE", ctx.say) end
end

C.CUTE_CHARM = function(b, attacker, holder, mine, ctx)
  local a, h = attacker.gender or "unknown", holder.gender or "unknown"
  if a == "unknown" or h == "unknown" or a == h or Wave3.roll(b, 10) >= 3 then return end
  local state = b:volatile(attacker)
  if state.attract or mine == "OBLIVIOUS" then return end
  ctx.say(b, holder, "CUTE_CHARM")
  state.attract = true
  b:emit({ kind = "message", text = b:romText("GleamingFellInLoveText", attacker, attacker) })
end

-- One landed hit: `p` is battle.damage_dealt's payload.
-- ctx: { abilityOf, say(b, mon, id), hasFlag(moveId, mark) }
function ContactRules.hit(b, p, ctx)
  local attacker, holder, def = p.user, p.target, p.move
  if type(attacker) ~= "table" or type(holder) ~= "table" or attacker == holder or not def then return end
  if (p.damage or 0) <= 0 then return end
  local theirs, mine = ctx.abilityOf(b, holder), ctx.abilityOf(b, attacker)
  ContactRules.struck(b, holder, theirs, def, p.kind, ctx)
  local moveId = p.moveId or def.id
  if not (moveId and ctx.hasFlag(moveId, "contact")) then return end
  if mine == "POISON_TOUCH" and Wave3.alive(holder) and Wave3.roll(b, 10) < 3 then
    ContactRules.afflict(b, holder, "poison", attacker, mine, ctx.say)
  end
  local fn = theirs and C[theirs]
  if fn and Wave3.alive(attacker) then fn(b, attacker, holder, mine, ctx) end
end

function ContactRules.install(events, on, isBattle, ctx)
  events:on("battle.damage_dealt", function(p)
    if not on() then return end
    local b = p and p.battle
    if isBattle(b) then ContactRules.hit(b, p, ctx) end
  end)
end

return ContactRules
