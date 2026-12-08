-- The damage formula follows the move's own category (plan, PR 2).
--
-- Crystal's formula asks Damage.isPhysical(opts.moveType, opts.types), which
-- reads the category of the move's TYPE.  The public `battle.damage` hook
-- hands a mod the move and the opts the formula runs on, so this gives that
-- one call a copy of `types` where the move's type carries the move's own
-- category: no engine function copied, nothing patched.  Which Attack and
-- Defense, which stat stages, the burn penalty and the badge boosts all
-- follow from that inside the formula.
--
-- Two things were settled by the type's category before the hook ran, so
-- they are asked again with the move's: the defending side's screen
-- (Reflect for physical, Light Screen for special) and Crystal's two
-- doubling items (Thick Club doubles a Cubone's or Marowak's Attack, Light
-- Ball a Pikachu's Special Attack, as in Crystal).
--
-- Only a move whose category differs from its type's is touched; every
-- other call reaches the formula as the engine built it.  With the option
-- off nothing is touched at all.
local Damage = {}

-- Crystal's doubling items, as Battle.lua builds `attackDoubled`.
function Damage.attackDoubled(battle, user, physical)
  if not user then return false end
  local volatile = battle and battle.volatile and battle:volatile(user)
  local species = ((volatile and volatile.preTransform) or user).species
  if physical then
    return user.item == "THICK_CLUB" and (species == "CUBONE" or species == "MAROWAK")
  end
  return user.item == "LIGHT_BALL" and species == "PIKACHU"
end

-- The hook body, (next, c) as battle.damage passes it.  `enabled()` is read
-- on every call, so the option takes effect without a restart.  `stats`
-- (optional) counts the calls seen and changed.
function Damage.hook(Categories, enabled, stats)
  stats = stats or {}
  stats.calls, stats.changed = stats.calls or 0, stats.changed or 0
  return function(next, c)
    local opts, move = c.opts, c.move
    if enabled() and opts and opts.types and opts.moveType and move then
      stats.calls = stats.calls + 1
      local id = c.moveId or move.id
      local category = Categories.of(id, opts.moveType, opts.types)
      local was = Categories.byType(opts.moveType, opts.types)
      if (category == "physical" or category == "special") and was and category ~= was then
        local types = {}
        for k, v in pairs(opts.types) do types[k] = v end
        local record = {}
        for k, v in pairs(opts.types[opts.moveType] or {}) do record[k] = v end
        record.category = category
        types[opts.moveType] = record
        opts.types = types
        local physical = category == "physical"
        local battle = c.battle
        -- Present's own path turns the screen and the items off; it is a
        -- Normal move that keeps its type's category, so it never gets here.
        if battle and battle.screenActive and c.target then
          local ok, screen = pcall(battle.screenActive, battle, c.target, physical)
          if ok then opts.screen = screen end
        end
        opts.attackDoubled = Damage.attackDoubled(battle, c.user, physical)
        stats.changed = stats.changed + 1
      end
    end
    return next(c)
  end
end

return Damage
