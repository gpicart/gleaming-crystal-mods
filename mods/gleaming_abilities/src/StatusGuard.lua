-- Wave 2 (docs/dev/abilities-plan.md, pull request 5): status.
--
--   Limber, Insomnia, Vital Spirit, Immunity, Magma Armor, Water Veil
--                 cannot be paralyzed / put to sleep / poisoned / frozen /
--                 burned.  A status move aimed at it says so ("It doesn't
--                 affect ..." after the ability's line); an added effect
--                 (Body Slam's paralysis) just does not happen.  A Pokemon
--                 that has the status anyway (from before the mod, or one
--                 that gets the ability in battle) is cured as it enters
--                 and after every move.
--   Leaf Guard    no new status in harsh sunlight.
--   Own Tempo     cannot be confused (Swagger still raises the Attack).
--   Oblivious     cannot be infatuated (Attract itself is stopped in
--                 src/Stops.lua; this cures it from anything else).
--   Inner Focus   never flinches (its Intimidate half is in FirstRules).
--   Shield Dust   moves' added effects do not reach it (a stat drop, a
--                 status, a flinch, King's Rock); a move's effect on its
--                 own user still happens.
--   Serene Grace  its moves' added effects come twice as often.
--   Synchronize   when a foe burns, poisons or paralyzes it, the foe gets
--                 the same (badly poisoned stays badly poisoned).
--   Early Bird    sleeps half as long (Rest's too).
local StatusGuard = {}

StatusGuard.TEXT = {
  GleamingAbilityCuredText = "{USER} was\ncured!{PROMPT}",
  GleamingAbilityNoConfusionText = "{USER}'s\nconfusion is gone!{PROMPT}",
  GleamingAbilityNoLoveText = "{USER} got over\nits infatuation!{PROMPT}",
}

StatusGuard.WORKS = {
  "LIMBER", "INSOMNIA", "VITAL_SPIRIT", "IMMUNITY", "MAGMA_ARMOR", "WATER_VEIL",
  "LEAF_GUARD", "OWN_TEMPO", "OBLIVIOUS", "INNER_FOCUS", "SHIELD_DUST",
  "SERENE_GRACE", "SYNCHRONIZE", "EARLY_BIRD",
}

StatusGuard.IMMUNE = {
  LIMBER = { paralyze = true },
  INSOMNIA = { sleep = true },
  VITAL_SPIRIT = { sleep = true },
  IMMUNITY = { poison = true, toxic = true },
  MAGMA_ARMOR = { freeze = true },
  WATER_VEIL = { burn = true },
}
StatusGuard.SYNC = { burn = true, poison = true, toxic = true, paralyze = true }

-- Effects whose added part lands on the user, not the target: Shield Dust
-- leaves them alone.
local SELF_ADDED = { EFFECT_ALL_UP_HIT = true, EFFECT_THIEF = true }

local function alive(mon) return type(mon) == "table" and (mon.hp or 0) > 0 end

local function rand(random, n)
  if random then return random(n) end
  if love and love.math and love.math.random then return love.math.random(n) - 1 end
  return math.random(n) - 1
end

-- The ability that keeps `status` off `mon`, or nil.
function StatusGuard.immune(ctx, b, mon, status)
  local id = ctx.abilityOf(b, mon)
  if not id then return nil end
  local set = StatusGuard.IMMUNE[id]
  if set and set[status] then return id end
  if id == "LEAF_GUARD" and b.weather == "sun" and status ~= "confuse" then return id end
  return nil
end

-- Whether the move in hand is a status move aimed at `mon` (its refusal
-- is spoken; an added effect's is not).
local function aimedStatus(ctx, b, mon)
  local top = ctx.current(b)
  return top and top.def and (top.def.power or 0) == 0 and top.defender == mon
    and top.attacker ~= mon, top
end

-- What the ability does not allow any more, cured: a status it is immune
-- to, confusion under Own Tempo, infatuation under Oblivious.
function StatusGuard.sweep(ctx, b, mon)
  if not alive(mon) then return end
  local id = ctx.abilityOf(b, mon)
  if not id then return end
  local set = StatusGuard.IMMUNE[id]
  if mon.status and set and set[mon.status] then
    ctx.say(b, mon, id)
    mon.status, mon.statusTurns, mon.toxicCounter = nil, nil, nil
    b:emit({ kind = "status", side = b:sideOf(mon), status = nil,
      text = b:romText("GleamingAbilityCuredText", mon) })
  end
  local state = type(mon.volatile) == "table" and mon.volatile or nil
  if not state then return end
  if id == "OWN_TEMPO" and state.confuseCount then
    state.confuseCount = nil
    ctx.say(b, mon, id)
    b:emit({ kind = "message", text = b:romText("GleamingAbilityNoConfusionText", mon) })
  end
  if id == "OBLIVIOUS" and state.attract then
    state.attract = nil
    ctx.say(b, mon, id)
    b:emit({ kind = "message", text = b:romText("GleamingAbilityNoLoveText", mon) })
  end
end

function StatusGuard.sweepBoth(ctx, b)
  StatusGuard.sweep(ctx, b, b.player)
  StatusGuard.sweep(ctx, b, b.enemy)
end

-- Shield Dust and Serene Grace on the added effect's roll.
function StatusGuard.chanceFailed(ctx, original, b, def, defender)
  local top = ctx.current(b)
  local user = top and top.attacker
  if def and not SELF_ADDED[def.effect] and alive(defender) and user ~= defender
      and ctx.abilityOf(b, defender) == "SHIELD_DUST" then
    local onHit = ctx.Effects.STAT_CHANGES_ON_HIT[def.effect]
    if not (onHit and onHit[3] == "self") then return true end
  end
  if user and def and def.effectChanceRaw and ctx.abilityOf(b, user) == "SERENE_GRACE" then
    if (b:volatile(defender).substitute or 0) > 0 then return true end
    local chance = math.min(256, def.effectChanceRaw * 2)
    return rand(b.random, 256) >= chance
  end
  return original(b, def, defender)
end

function StatusGuard.install(ctx, Patch, Battle, events)
  Patch.wrap(Battle, "applyStatus", "gleaming_abilities.status", function(original, self, mon, status, source, opts)
    if ctx.on() and ctx.isBattle(self) and status ~= "confuse" and alive(mon) and not mon.status then
      local id = StatusGuard.immune(ctx, self, mon, status)
      if id then
        if opts and opts.primary and source and source ~= mon then
          ctx.say(self, mon, id)
          self:moveText("DoesntAffectText", source, mon)
        end
        return false
      end
    end
    return original(self, mon, status, source, opts)
  end)

  Patch.wrap(Battle, "applyConfusion", "gleaming_abilities.status", function(original, self, mon, turns, source)
    if ctx.on() and ctx.isBattle(self) and alive(mon) and ctx.abilityOf(self, mon) == "OWN_TEMPO" then
      if aimedStatus(ctx, self, mon) and not self:volatile(mon).confuseCount then
        ctx.say(self, mon, "OWN_TEMPO")
        self:moveText("DoesntAffectText", source or mon, mon)
      end
      return false
    end
    return original(self, mon, turns, source)
  end)

  Patch.wrap(Battle, "flinch", "gleaming_abilities.status", function(original, self, mon, held)
    if ctx.on() and ctx.isBattle(self) and alive(mon) then
      local id = ctx.abilityOf(self, mon)
      if id == "INNER_FOCUS" then return false end
      local top = ctx.current(self)
      if id == "SHIELD_DUST" and held and not (top and top.attacker == mon) then return false end
    end
    return original(self, mon, held)
  end)

  Patch.wrap(Battle, "effectChanceFailed", "gleaming_abilities.status", function(original, self, def, defender)
    if not (ctx.on() and ctx.isBattle(self)) then return original(self, def, defender) end
    return StatusGuard.chanceFailed(ctx, function(b, d, t) return original(b, d, t) end, self, def, defender)
  end)

  events:on("battle.status_inflicted", function(p)
    if not ctx.on() then return end
    local b, mon, source, status = p and p.battle, p and p.target, p and p.source, p and p.status
    if not (ctx.isBattle(b) and alive(mon)) then return end
    local id = ctx.abilityOf(b, mon)
    -- Early Bird: the count runs down twice as fast.
    if id == "EARLY_BIRD" and status == "sleep" and mon.status == "sleep" and mon.statusTurns then
      mon.statusTurns = math.max(1, math.ceil(mon.statusTurns / 2))
    end
    if id == "SYNCHRONIZE" and StatusGuard.SYNC[status] and alive(source) and source ~= mon
        and not source.status and not rawget(b, "gleamingSyncing") then
      b.gleamingSyncing = true
      ctx.say(b, mon, id)
      local ok, err = pcall(b.applyStatus, b, source, status, mon)
      b.gleamingSyncing = nil
      if not ok then error(err, 0) end
    end
  end)
end

-- Rest under Early Bird (Rest writes the sleep itself, no status event).
function StatusGuard.afterMove(ctx, b, entry)
  local attacker = entry.attacker
  if entry.moveId == "REST" and entry.statusBefore ~= "sleep" and alive(attacker) and attacker.status == "sleep"
      and attacker.statusTurns and ctx.abilityOf(b, attacker) == "EARLY_BIRD" then
    attacker.statusTurns = math.max(1, math.ceil(attacker.statusTurns / 2))
  end
end

return StatusGuard
