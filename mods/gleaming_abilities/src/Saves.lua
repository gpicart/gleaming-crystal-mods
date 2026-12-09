-- The player's Pokemon get their slot written (src/Slot.lua) the first
-- time the mod sees them:
--
--   * a save loaded and a save written: party, boxes, both Day-Care sides
--     and the Day-Care's Egg (a game started before the mod, and whatever
--     joined since);
--   * a catch, a Pokemon received from a trade, an Egg the Day-Care makes;
--   * a hatch, which takes the Egg's slot.
--
-- The engine rebuilds a Pokemon from scratch in two places and drops any
-- field it does not know there: the Day-Care's withdrawal and a gift Egg
-- another mod changed (pokemon.before_give).  Both are wrapped to carry the
-- slot.  Evolution already carries every field it does not own.
local Saves = {}

function Saves.ensureAll(Slot, Mon, save)
  local n = 0
  Mon.eachSaveMon(save, function(mon)
    if Slot.ensure(mon) then n = n + 1 end
  end)
  return n
end

function Saves.install(Patch, Slot, Breeding, Gift)
  -- Breeding.withdraw(data, save, which) -> ok, rebuilt, price
  Patch.wrap(Breeding, "withdraw", "gleaming_abilities.slot", function(original, data, save, which, ...)
    local side = Breeding.side(save, which)
    local before = side and side.mon
    local ok, mon, price = original(data, save, which, ...)
    if ok and before then
      Slot.ensure(before)
      Slot.carry(before, mon)
    end
    return ok, mon, price
  end)
  -- Gift.giveEgg(data, ctx, save, egg) -> egg or a new one
  Patch.wrap(Gift, "giveEgg", "gleaming_abilities.slot", function(original, data, ctx, save, egg, ...)
    local out = original(data, ctx, save, egg, ...)
    if out ~= egg then
      Slot.ensure(egg)
      Slot.carry(egg, out)
    end
    return out
  end)
end

function Saves.listen(events, Slot, Mon)
  local function all(payload) Saves.ensureAll(Slot, Mon, payload and payload.save) end
  events:on("save.loaded", all)
  events:on("save.writing", all)
  events:on("pokemon.caught", function(p) Slot.ensure(p and p.mon) end)
  events:on("pokemon.received", function(p) Slot.ensure(p and p.mon) end)
  events:on("breeding.egg_created", function(p) Slot.ensure(p and p.egg) end)
  events:on("egg.hatched", function(p)
    if not p then return end
    Slot.ensure(p.egg)
    Slot.carry(p.egg, p.mon)
    Slot.ensure(p.mon)
  end)
end

return Saves
