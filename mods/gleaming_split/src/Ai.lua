-- What Crystal's trainer AI reads about the player's moves follows their
-- category (plan, PR 4).  Only the facts change, not the tactics: the AI
-- stays Crystal's.
--
-- Battle:smartAiState gathers everything the AI_Smart layer reads, once
-- per enemy decision, and decides physical or special by the move's TYPE
-- in two places:
--
--   * playerPhysicalMoves / playerSpecialMoves: how many damaging moves the
--     player has used, of each kind (AI_Smart_Counter, AI_Smart_MirrorCoat);
--   * playerLastMoveSpecial: whether the player's last move was special
--     (AI_Smart_MirrorCoat).
--
-- No hook reaches it, so it is wrapped (src/Patch.lua) and those three
-- fields are counted again by category.  Everything else stays as built,
-- including playerSpecialType, which asks about the player's TYPES (Curse,
-- Special Defense boosts), not about a move.
local Ai = {}

-- The three fields, counted by category, from the battle's own records.
function Ai.facts(battle, Categories)
  local chart = battle.data and battle.data.type_chart
  local types = chart and chart.types
  local playerState = battle:volatile(battle.player)
  local physical, special = 0, 0
  for _, id in ipairs(playerState.usedMoves or {}) do
    local def = battle:moveDef(id)
    if def and (def.power or 0) > 0 then
      local category = Categories.of(id, def.type, types)
      if category == "physical" then
        physical = physical + 1
      elseif category == "special" then
        special = special + 1
      end
    end
  end
  local lastId = playerState.lastMove
  local lastDef = lastId and battle:moveDef(lastId)
  local lastSpecial
  if lastDef then
    lastSpecial = Categories.of(lastId, lastDef.type, types) == "special"
  end
  return physical, special, lastSpecial
end

function Ai.install(Patch, Battle, Categories, enabled)
  Patch.wrap(Battle, "smartAiState", "gleaming_split.ai", function(original, self, ...)
    local st = original(self, ...)
    if enabled() and type(st) == "table" and self.player then
      local physical, special, lastSpecial = Ai.facts(self, Categories)
      -- The engine leaves a field nil when it cannot answer; so does this.
      if st.playerPhysicalMoves ~= nil then st.playerPhysicalMoves = physical end
      if st.playerSpecialMoves ~= nil then st.playerSpecialMoves = special end
      -- true or nil, as the engine writes it.
      st.playerLastMoveSpecial = lastSpecial or nil
    end
    return st
  end)
end

return Ai
