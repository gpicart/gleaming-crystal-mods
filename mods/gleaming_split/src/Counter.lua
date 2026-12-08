-- Counter and Mirror Coat follow the category of the move that hit
-- (plan, PR 3).  No public hook reaches these two places, so they are
-- wrapped (src/Patch.lua):
--
--   * Battle.dealDamage records the hit's `kind` ("physical" or "special"),
--     which Battle:hitOnce worked out from the move's TYPE.  The kind is
--     set from the move's category instead; the battle.damage_dealt event
--     and anything else reading the hit see it too.
--   * Crystal's Counter/Mirror Coat rule (MoveRules.lua, wrapped around
--     Battle.useMove when the engine loads) asks
--     Damage.isPhysical(previous.type, types) about the opponent's last
--     move: by its type only, with no move to look at.  For that one call,
--     and only when the last move's category differs from its type's, the
--     wrapper here answers with the move's category: Damage.isPhysical is
--     swapped for the first call that asks about that type and put back
--     right after it (and in any case when useMove returns or throws).
--
-- With the option off both wrappers pass straight through.
local Counter = {}

local function pack(...) return { n = select("#", ...), ... } end

local COUNTERS = { EFFECT_COUNTER = true, EFFECT_MIRROR_COAT = true }

-- The category of `moveId` (move record `def`) if it differs from its
-- type's, else nil.
local function differing(Categories, moveId, def, types)
  if not def then return nil end
  local category = Categories.of(moveId, def.type, types)
  local was = Categories.byType(def.type, types)
  if (category == "physical" or category == "special") and was and category ~= was then
    return category
  end
  return nil
end

local function typesOf(battle)
  return battle.data and battle.data.type_chart and battle.data.type_chart.types
end

function Counter.install(Patch, Battle, Damage, Categories, enabled)
  Patch.wrap(Battle, "dealDamage", "gleaming_split.kind", function(original, self, attacker, defender, damage, opts)
    if enabled() and opts and opts.kind and opts.move then
      local category = differing(Categories, opts.moveId or opts.move.id, opts.move, typesOf(self))
      if category and category ~= opts.kind then
        local copy = {}
        for k, v in pairs(opts) do copy[k] = v end
        copy.kind = category
        opts = copy
      end
    end
    return original(self, attacker, defender, damage, opts)
  end)

  Patch.wrap(Battle, "useMove", "gleaming_split.counter", function(original, self, attacker, defender, moveId, ...)
    local def = enabled() and self.moveDef and self:moveDef(moveId)
    if not (def and COUNTERS[def.effect]) then
      return original(self, attacker, defender, moveId, ...)
    end
    local last = defender and self:volatile(defender).lastMove
    local previous = last and self:moveDef(last)
    local category = differing(Categories, last, previous, typesOf(self))
    if not category then
      return original(self, attacker, defender, moveId, ...)
    end
    local isPhysical = Damage.isPhysical
    local asked = false
    Damage.isPhysical = function(moveType, types)
      if not asked and moveType == previous.type then
        asked = true
        Damage.isPhysical = isPhysical
        return category == "physical"
      end
      return isPhysical(moveType, types)
    end
    local results = pack(pcall(original, self, attacker, defender, moveId, ...))
    Damage.isPhysical = isPhysical
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2, results.n)
  end)
end

return Counter
