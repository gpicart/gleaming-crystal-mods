-- Wave 4's shared pieces (docs/dev/abilities-plan.md, pull request 7): the
-- rules that change what every other rule reads.
--
--   Mold Breaker      while its user's move runs, the target's abilities that
--                     the later games call "breakable" (Levitate, Sturdy,
--                     Thick Fat, Magic Bounce, Unaware...) read as none.
--   Neutralizing Gas  while its holder stands on the field, every other
--                     battler's ability reads as none.
--   Cloud Nine        while it stands on the field, the weather does
--                     nothing (it still counts down).
--
-- The mod's `active(battle, mon)` asks `Core.suppressed`, so every rule of
-- every wave that reads abilities through it is covered without knowing.
local Core = {}

-- The abilities Mold Breaker ignores, as the later games list them (the ones
-- among Crystal's 132).  Abilities of the user's own side, entry abilities
-- and the ones that act after the move are not here.
Core.BREAKABLE = {}
for _, id in ipairs({
  "BATTLE_ARMOR", "SHELL_ARMOR", "STURDY", "DAMP", "LIMBER", "SAND_VEIL",
  "SNOW_CLOAK", "VOLT_ABSORB", "WATER_ABSORB", "OBLIVIOUS", "INSOMNIA",
  "VITAL_SPIRIT", "IMMUNITY", "FLASH_FIRE", "SHIELD_DUST", "OWN_TEMPO",
  "SUCTION_CUPS", "LEVITATE", "CLEAR_BODY", "LIGHTNING_ROD", "ILLUMINATE",
  "INNER_FOCUS", "MAGMA_ARMOR", "WATER_VEIL", "SOUNDPROOF", "THICK_FAT",
  "KEEN_EYE", "HYPER_CUTTER", "STICKY_HOLD", "MARVEL_SCALE", "TANGLED_FEET",
  "DRY_SKIN", "FILTER", "LEAF_GUARD", "UNAWARE", "WONDER_SKIN", "BIG_PECKS",
  "MULTISCALE", "CONTRARY", "SAP_SIPPER", "MAGIC_BOUNCE", "FRIEND_GUARD",
  "OVERCOAT", "LIGHT_METAL", "TELEPATHY",
}) do Core.BREAKABLE[id] = true end

local function alive(mon) return type(mon) == "table" and (mon.hp or 0) > 0 end
Core.alive = alive

-- An engine battle (Gen 2's Battle), not the screen or a link stub.
function Core.isBattle(b)
  return type(b) == "table" and type(b.emit) == "function" and type(b.changeStageAgainstMist) == "function"
    and type(b.volatile) == "function" and b.player ~= nil
end

-- The battler's ability before any suppression: what a rule wrote on it for
-- this battle (Trace, Transform, Imposter), else its own.  `of` is the
-- mod's exports.of.
function Core.own(mon, of)
  local st = type(mon) == "table" and type(mon.volatile) == "table" and mon.volatile or nil
  local v = st and st.gleamingAbility
  if v ~= nil then return v or nil end
  return (of(mon))
end

-- Whether a Neutralizing Gas holder other than `mon` stands on the field.
function Core.gasAgainst(b, mon, of)
  for _, other in ipairs({ b.player, b.enemy }) do
    if other ~= mon and alive(other) and Core.own(other, of) == "NEUTRALIZING_GAS" then return true end
  end
  return false
end

function Core.gasOut(b, of)
  for _, m in ipairs({ b.player, b.enemy }) do
    if alive(m) and Core.own(m, of) == "NEUTRALIZING_GAS" then return true end
  end
  return false
end

-- Whether `mon`'s ability `id` reads as none in this battle right now.
function Core.suppressed(b, mon, id, of)
  if not Core.isBattle(b) then return false end
  local breaker = b.gleamingBreaker
  if breaker and breaker ~= mon and Core.BREAKABLE[id] then return true end
  if id ~= "NEUTRALIZING_GAS" and Core.gasAgainst(b, mon, of) then return true end
  return false
end

-- Whether a Cloud Nine Pokemon stands on the field (`active` is the mod's).
function Core.cloudOut(b, active)
  if not Core.isBattle(b) then return false end
  for _, m in ipairs({ b.player, b.enemy }) do
    if alive(m) and active(b, m) == "CLOUD_NINE" then return true end
  end
  return false
end

-- The weather as abilities and moves see it: none under Cloud Nine.
function Core.weather(b, active)
  if type(b) ~= "table" then return nil end
  if Core.cloudOut(b, active) then return nil end
  return b.weather
end

return Core
