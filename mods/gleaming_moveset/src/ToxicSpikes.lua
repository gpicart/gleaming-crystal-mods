-- Toxic Spikes (plan PR 7), as in the later games.
--
--   * EFFECT_TOXIC_SPIKES lays a layer on the target's side, up to two; a
--     third fails.  The layers stay until the battle ends or Rapid Spin
--     blows them away, like Crystal's Spikes.
--   * A mon that walks in on its side (a switch, a replacement after a
--     faint, Roar or Whirlwind) is poisoned by one layer and badly poisoned
--     by two.  Flying-types float over them; a Poison-type that walks in
--     takes them all away instead; a Steel-type, a mon that already has a
--     status and a side under Safeguard are left alone, with no line.
--   * The walk-in is Crystal's SpikesDamage (the engine's
--     Battle:spikesDamage, which every send-out calls), wrapped: Spikes
--     first, as in the later games, then the poison.  Rapid Spin is
--     Battle:useMove wrapped: after a Rapid Spin that was used and landed,
--     the user's side is cleared.
--
-- The layers live in a table keyed by the battle object, so a new battle
-- starts with none and nothing is written into the engine's own state.
local ToxicSpikes = {}

ToxicSpikes.EFFECT = "EFFECT_TOXIC_SPIKES"
ToxicSpikes.MAX_LAYERS = 2

ToxicSpikes.TEXT = {
  GleamingToxicSpikesText = "TOXIC SPIKES were\nscattered around\v{TARGET}!{PROMPT}",
  GleamingAbsorbedToxicSpikesText = "{USER}\nabsorbed the\vTOXIC SPIKES!{PROMPT}",
  GleamingBlewToxicSpikesText = "{USER}\nblew away TOXIC\vSPIKES!{PROMPT}",
}

local layers = setmetatable({}, { __mode = "k" })

-- How many layers lie on a side ("player" or "enemy") of a battle.
function ToxicSpikes.layers(battle, side)
  local sides = battle and layers[battle]
  return sides and sides[side] or 0
end

local function setLayers(battle, side, count)
  local sides = layers[battle]
  if not sides then
    sides = {}
    layers[battle] = sides
  end
  sides[side] = count > 0 and count or nil
end

local function hasType(battle, mon, wanted)
  for _, t in ipairs(battle:battlerTypes(mon) or {}) do
    if t == wanted then return true end
  end
  return false
end

function ToxicSpikes.effect()
  return { kind = "primary", run = function(battle, attacker, defender)
    local side = battle:sideOf(defender)
    local count = ToxicSpikes.layers(battle, side)
    if count >= ToxicSpikes.MAX_LAYERS then
      battle:markMissed()
      battle:emit({ kind = "message", text = battle:romText("ButItFailedText") })
      return
    end
    setLayers(battle, side, count + 1)
    battle:moveText("GleamingToxicSpikesText", attacker, defender)
  end }
end

-- What the layers do to a mon walking in on their side.
function ToxicSpikes.walkIn(battle, mon)
  if not mon or (mon.hp or 0) <= 0 then return end
  local side = battle:sideOf(mon)
  local count = ToxicSpikes.layers(battle, side)
  if count == 0 or hasType(battle, mon, "FLYING") then return end
  if hasType(battle, mon, "POISON") then
    setLayers(battle, side, 0)
    battle:moveText("GleamingAbsorbedToxicSpikesText", mon)
    return
  end
  if mon.status or battle:safeguarded(mon)
      or battle:statusRefusedByType(mon, "POISON", "poison") then
    return
  end
  battle:applyStatus(mon, count >= 2 and "toxic" or "poison")
end

-- After Rapid Spin: `before` is the move event that stood before the move,
-- so a turn the user could not act (asleep, paralysed) clears nothing.
function ToxicSpikes.afterMove(battle, attacker, moveId, before)
  local def = battle:moveDef(moveId)
  if not (def and def.effect == "EFFECT_RAPID_SPIN") then return end
  local event = battle.moveEvent
  if event == nil or event == before or event.missed then return end
  if (attacker.hp or 0) <= 0 then return end
  local side = battle:sideOf(attacker)
  if ToxicSpikes.layers(battle, side) == 0 then return end
  setLayers(battle, side, 0)
  battle:moveText("GleamingBlewToxicSpikesText", attacker)
end

function ToxicSpikes.install(mod, Patch, Battle)
  mod.content.move_effects:register(ToxicSpikes.EFFECT, ToxicSpikes.effect())
  for label, line in pairs(ToxicSpikes.TEXT) do mod.content.rom_text:register(label, line) end
  Patch.wrap(Battle, "spikesDamage", "gleaming_moveset.toxic_spikes", function(original, self, mon, ...)
    local results = { original(self, mon, ...) }
    ToxicSpikes.walkIn(self, mon)
    return unpack(results)
  end)
  Patch.wrap(Battle, "useMove", "gleaming_moveset.rapid_spin", function(original, self, attacker, defender, moveId, ...)
    local before = self.moveEvent
    local results = { original(self, attacker, defender, moveId, ...) }
    ToxicSpikes.afterMove(self, attacker, moveId, before)
    return unpack(results)
  end)
end

-- The trainer AI: never lay a third layer, and only lay them while the
-- player has another mon to send in on them.
function ToxicSpikes.score(view, def, score, battle)
  if def.effect ~= ToxicSpikes.EFFECT then return score end
  if not battle then return score end
  if ToxicSpikes.layers(battle, "player") >= ToxicSpikes.MAX_LAYERS then return score + 10 end
  local bench = 0
  for _, mon in ipairs(battle.party or {}) do
    if mon ~= battle.player and (mon.hp or 0) > 0 then bench = bench + 1 end
  end
  if bench == 0 then return score + 10 end
  if (view.context.enemyTurns or 0) == 0 then return score - 1 end
  return score
end

return ToxicSpikes
