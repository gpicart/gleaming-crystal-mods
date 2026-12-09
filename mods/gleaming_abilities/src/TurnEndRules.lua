-- Wave 3 (docs/dev/abilities-plan.md, pull request 6): the turn's end, and
-- the weather abilities.
--
-- Inside Crystal's weather step (Battle:tickWeather), while the weather
-- lasts:
--   Rain Dish    a sixteenth of its HP back in the rain.
--   Dry Skin     an eighth back in the rain; an eighth lost in the sun.
--   Solar Power  an eighth lost in the sun.
--   Ice Body     a sixteenth back in a hailstorm (Crystal has none: it waits
--                for a mod that brings hail).
--   Sand Veil, Sand Rush, Sand Force, Overcoat
--                the sandstorm does not hurt them.
-- After the turn's other effects (Battle:betweenTurnEffects):
--   Shed Skin    30%: its status heals.
--   Hydration    its status heals in the rain.
--   Speed Boost  Speed up one, not on the turn it came in.
-- Damage:
--   Dry Skin     Water moves heal a quarter of its HP instead (nothing at
--                full HP: "doesn't affect"); Fire moves hit it a quarter
--                harder.
--   Solar Power  its special moves hit half again as hard in the sun.
local Wave3 = require(((...):gsub("TurnEndRules$", "Wave3")))

local TurnEndRules = {}

TurnEndRules.WORKS = { "RAIN_DISH", "DRY_SKIN", "SOLAR_POWER", "ICE_BODY", "SHED_SKIN",
  "HYDRATION", "SPEED_BOOST" }
TurnEndRules.NO_SAND = { SAND_VEIL = true, SAND_RUSH = true, SAND_FORCE = true, OVERCOAT = true }

local function restore(b, mon, amount, id, say)
  if not Wave3.alive(mon) or mon.hp >= Wave3.maxHp(mon) then return end
  say(b, mon, id)
  b:heal(mon, math.max(1, math.floor(amount)))
  b:emit({ kind = "message", text = b:romText("RegainedHealthText", mon, mon) })
end

-- The weather abilities of one battler, the weather still up.
function TurnEndRules.weatherAbility(b, mon, ctx)
  if not Wave3.alive(mon) then return end
  local id, w = ctx.abilityOf(b, mon), Wave3.weather(b, ctx.abilityOf)
  if not id or not w then return end
  local max = Wave3.maxHp(mon)
  if id == "RAIN_DISH" and w == "rain" then
    restore(b, mon, max / 16, id, ctx.say)
  elseif id == "ICE_BODY" and w == "hail" then
    restore(b, mon, max / 16, id, ctx.say)
  elseif id == "DRY_SKIN" and w == "rain" then
    restore(b, mon, max / 8, id, ctx.say)
  elseif (id == "DRY_SKIN" or id == "SOLAR_POWER") and w == "sun"
      and ctx.abilityOf(b, mon) ~= "MAGIC_GUARD" then
    ctx.say(b, mon, id)
    Wave3.hurt(b, mon, max / 8, ctx.abilityOf)
  end
end

-- Crystal's weather step, with the sandstorm's immune abilities hidden from
-- it the way it already skips a Pokemon underground (Dig), then the weather
-- abilities, the faster first.
function TurnEndRules.tickWeather(original, b, ctx, ...)
  local saved = {}
  if b.weather == "sandstorm" and Wave3.weather(b, ctx.abilityOf) then
    for _, mon in ipairs({ b.player, b.enemy }) do
      if Wave3.alive(mon) and TurnEndRules.NO_SAND[ctx.abilityOf(b, mon) or ""] then
        local state = b:volatile(mon)
        saved[#saved + 1] = { state = state, vanished = state.vanished, charge = state.chargeMove }
        state.vanished, state.chargeMove = true, "DIG"
      end
    end
  end
  local ok, err = pcall(original, b, ...)
  for _, s in ipairs(saved) do s.state.vanished, s.state.chargeMove = s.vanished, s.charge end
  if not ok then error(err, 0) end
  if b.over or not b.weather then return end
  local first, second = Wave3.bySpeed(b)
  TurnEndRules.weatherAbility(b, first, ctx)
  TurnEndRules.weatherAbility(b, second, ctx)
end

-- After the turn's other effects.
function TurnEndRules.after(b, ctx)
  if b.over then return end
  local first, second = Wave3.bySpeed(b)
  for _, mon in ipairs({ first, second }) do
    if Wave3.alive(mon) and mon.status then
      local id = ctx.abilityOf(b, mon)
      if (id == "SHED_SKIN" and Wave3.roll(b, 10) < 3)
          or (id == "HYDRATION" and Wave3.weather(b, ctx.abilityOf) == "rain") then
        ctx.say(b, mon, id)
        Wave3.cure(b, mon)
      end
    end
  end
  for _, mon in ipairs({ first, second }) do
    if Wave3.alive(mon) and ctx.abilityOf(b, mon) == "SPEED_BOOST"
        and b:volatile(mon).gleamingEntered ~= b.turn then
      Wave3.selfStage(b, mon, "speed", 1, function() ctx.say(b, mon, "SPEED_BOOST") end)
    end
  end
end

-- Dry Skin drinking a Water move: Battle:hitOnce answers like an immune
-- hit (no damage, the move's effects stop), after the heal.
function TurnEndRules.hitOnce(original, b, attacker, defender, def, opts, ctx)
  if def and def.type == "WATER" and attacker ~= defender and Wave3.alive(defender)
      and (def.power or 0) > 0 and ctx.abilityOf(b, defender) == "DRY_SKIN" then
    local info = { effectiveness = 0, critical = false }
    if opts and opts.calculateOnly then return 0, info end
    b:markMissed()
    ctx.say(b, defender, "DRY_SKIN")
    if defender.hp < Wave3.maxHp(defender) then
      b:heal(defender, math.max(1, math.floor(Wave3.maxHp(defender) / 4)))
      b:emit({ kind = "message", text = b:romText("RegainedHealthText", defender, defender) })
    else
      b:emit({ kind = "message", text = b:romText("DoesntAffectText", nil, defender) })
    end
    return 0, info
  end
  return original(b, attacker, defender, def, opts)
end

-- The battle.damage link: Dry Skin's Fire weakness, Solar Power in the sun.
function TurnEndRules.damageHook(on, isBattle, abilityOf, isSpecial)
  return function(next, c)
    local b, user, target, opts = c.battle, c.user, c.target, c.opts
    if on() and opts and isBattle(b) and (opts.power or 0) > 0 then
      local kind = opts.moveType or (c.move and c.move.type)
      if type(target) == "table" and kind == "FIRE" and abilityOf(b, target) == "DRY_SKIN" then
        opts.power = math.floor(opts.power * 5 / 4)
      end
      if type(user) == "table" and abilityOf(b, user) == "SOLAR_POWER"
          and Wave3.weather(b, abilityOf) == "sun" and kind and isSpecial(b, kind) then
        opts.power = math.floor(opts.power * 3 / 2)
      end
    end
    return next(c)
  end
end

function TurnEndRules.install(Patch, Battle, events, hooks, on, isBattle, ctx, isSpecial)
  Patch.wrap(Battle, "tickWeather", "gleaming_abilities.wave3", function(original, b, ...)
    if not on() then return original(b, ...) end
    return TurnEndRules.tickWeather(original, b, ctx, ...)
  end)
  Patch.wrap(Battle, "betweenTurnEffects", "gleaming_abilities.wave3", function(original, b, ...)
    local out = original(b, ...)
    if on() then TurnEndRules.after(b, ctx) end
    return out
  end)
  Patch.wrap(Battle, "hitOnce", "gleaming_abilities.wave3", function(original, b, attacker, defender, def, opts)
    if not on() then return original(b, attacker, defender, def, opts) end
    return TurnEndRules.hitOnce(original, b, attacker, defender, def, opts, ctx)
  end)
  local function entered(p)
    local b = p and p.battle
    if isBattle(b) and p.battler then b:volatile(p.battler).gleamingEntered = b.turn end
  end
  events:on("battle.battler_switched", entered)
  hooks:wrap("battle.damage", TurnEndRules.damageHook(on, isBattle, ctx.abilityOf, isSpecial), 300)
end

return TurnEndRules
