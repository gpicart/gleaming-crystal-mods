-- Hail (plan PR 7): a fourth weather beside Crystal's rain, sun and
-- sandstorm, as in the later games.
--
--   * EFFECT_HAIL starts it for five turns, the way Crystal's weather moves
--     do (BattleCommand_StartSandstorm's shape), and fails when it is
--     already hailing.  Rain Dance, Sunny Day and Sandstorm replace it, and
--     it replaces them, because they all write the same battle.weather.
--   * At the end of every turn it says it keeps falling and hits every mon
--     that is not Ice-type for a sixteenth of its max HP; a mon underground
--     (Dig) is skipped, as Crystal's sandstorm skips it.  When the count
--     runs out it says it stopped.  Crystal's own HandleWeather (the
--     engine's Battle:tickWeather) knows only its three weathers, so it is
--     wrapped and answers for hail itself; the other three go through.
--   * Blizzard never misses in hail (battle.accuracy hook).
--
-- What the engine already does with any weather that is not sun: Morning
-- Sun, Synthesis and Moonlight heal a quarter, as in the later games.  The
-- damage modifiers (rain, sun) leave hail alone.
local Link = require((...):gsub("%.Hail$", "") .. ".AbilitiesLink")

local Hail = {}

Hail.EFFECT = "EFFECT_HAIL"
Hail.WEATHER = "hail"
Hail.TURNS = 5
Hail.IMMUNE = { ICE = true }

-- The lines, written for Crystal's box (two lines of 18).
Hail.TEXT = {
  GleamingHailStartText = "It started to\nhail!{PROMPT}",
  GleamingHailContinuesText = "HAIL continues to\nfall.{PROMPT}",
  GleamingHailHitsText = "The HAIL hits\n{USER}!{PROMPT}",
  GleamingHailStoppedText = "The HAIL\nstopped.{PROMPT}",
}

function Hail.damage(maxHp)
  return math.max(1, math.floor((maxHp or 16) / 16))
end

function Hail.hits(types)
  for _, t in ipairs(types or {}) do
    if Hail.IMMUNE[t] then return false end
  end
  return true
end

-- The move_effects record: a primary handler on the engine's own
-- dispatch (Battle:useMove), with no accuracy check, as Crystal's weather.
function Hail.effect()
  return { kind = "primary", run = function(battle, attacker)
    if battle.weather == Hail.WEATHER then
      battle:markMissed()
      battle:emit({ kind = "message", text = battle:romText("ButItFailedText") })
      return
    end
    battle.weather = Hail.WEATHER
    battle.weatherTurns = Hail.TURNS
    battle:emit({ kind = "weather", weather = Hail.WEATHER,
      text = battle:romText("GleamingHailStartText", attacker, attacker) })
  end }
end

-- The end-of-turn half, in place of Battle:tickWeather while it hails.
function Hail.tick(battle)
  battle.weatherTurns = (battle.weatherTurns or 1) - 1
  if battle.weatherTurns <= 0 then
    battle:emit({ kind = "weather", weather = nil,
      text = battle:romText("GleamingHailStoppedText") })
    battle.weather = nil
    return
  end
  battle:emit({ kind = "message", text = battle:romText("GleamingHailContinuesText") })
  for _, mon in ipairs({ battle.player, battle.enemy }) do
    local state = battle:volatile(mon)
    if (mon.hp or 0) > 0 and not (state.vanished and state.chargeMove == "DIG")
        and Hail.hits(battle:battlerTypes(mon)) and Link.hailHurts(battle, mon) then
      local maxHp = mon.maxHp or (mon.stats and mon.stats.hp) or 16
      local amount = math.min(mon.hp, Hail.damage(maxHp))
      mon.hp = mon.hp - amount
      battle:emit({ kind = "damage", side = battle:sideOf(mon), amount = amount,
        hp = mon.hp, anim = false })
      battle:moveText("GleamingHailHitsText", mon)
    end
  end
end

function Hail.install(mod, Patch, Battle)
  mod.content.move_effects:register(Hail.EFFECT, Hail.effect())
  for label, line in pairs(Hail.TEXT) do mod.content.rom_text:register(label, line) end
  Patch.wrap(Battle, "tickWeather", "gleaming_moveset.hail", function(original, self, ...)
    if self.weather == Hail.WEATHER then return Hail.tick(self) end
    return original(self, ...)
  end)
  mod.hooks:wrap("battle.accuracy", function(next, c)
    if c and c.battle and c.battle.weather == Hail.WEATHER and c.moveId == "BLIZZARD" then
      return true
    end
    return next(c)
  end)
end

-- The trainer AI (an ai_classes layer; lower is better, +10 dismisses):
-- never start hail when it already hails, favour it for an Ice-type user
-- against a target hail hurts, and stay away from it when hail would only
-- hurt the user.
function Hail.score(view, def, score, battle)
  if def.effect ~= Hail.EFFECT then return score end
  local weather = battle and battle.weather or (view.context.smart or {}).weather
  if weather == Hail.WEATHER then return score + 10 end
  local mine = not Hail.hits(view.attacker.types)
  local theirs = Hail.hits(view.defender.types)
  if mine and theirs then return score - 1 end
  if not mine and not theirs then return score + 2 end
  return score
end

return Hail
