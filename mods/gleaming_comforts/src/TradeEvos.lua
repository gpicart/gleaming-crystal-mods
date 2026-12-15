-- TRADE EVOS: trade evolutions without a trade (docs/dev/trade-evolutions-plan.md),
-- Gleaming Crystal's rule on Pokemon Gold, Silver and Crystal:
--
--   * the rows with no item (Kadabra, Machoke, Graveler, Haunter) evolve on a
--     level up at TradeEvos.LEVEL or more, like a level row: after a battle,
--     with a Rare Candy, again on the next level after B.  An Everstone stops
--     it;
--   * the rows with an item (King's Rock, Metal Coat, Dragon Scale, Up-Grade)
--     evolve when the item is used from the bag on the Pokemon, like a stone.
--     The item is used up, the Pokemon keeps the item it holds; an Everstone
--     stops it (Crystal's stones ignore it; Gleaming's rule);
--   * a real trade evolves them as Crystal does.
--
-- The engine's EVOLVE_TRADE record only answers a link
-- (src/core/gen2/Evolution.lua).  The `evolution.check` hook answers the
-- other two ways first (TradeEvos.decide); Evolution.apply drops the held
-- item of every trade row with an item, so an evolution that came from the
-- bag puts it back (TradeEvos.keepItem).
local TradeEvos = {}

TradeEvos.METHOD = "EVOLVE_TRADE"
TradeEvos.LEVEL = 37
TradeEvos.EVERSTONE = "EVERSTONE"
-- Crystal's four trade items, in the bag's order.
TradeEvos.ITEMS = { "KINGS_ROCK", "METAL_COAT", "DRAGON_SCALE", "UP_GRADE" }
TradeEvos.ITEM_SET = {}
for _, id in ipairs(TradeEvos.ITEMS) do TradeEvos.ITEM_SET[id] = true end

-- The Pokemon that are evolving from the bag right now: weak keys, so a
-- cancelled one never leaks.
TradeEvos.fromBag = setmetatable({}, { __mode = "k" })

local function everstone(mon) return (mon and mon.item) == TradeEvos.EVERSTONE end

-- One row's answer with the row on: true or false, or nil to leave it to
-- Crystal (a row of another method, a real trade).
function TradeEvos.decide(entry, mon, ctx)
  if not (entry and entry.method == TradeEvos.METHOD) then return nil end
  ctx = ctx or {}
  if ctx.link then return nil end
  if type(mon) ~= "table" or mon.isEgg then return false end
  if everstone(mon) then return false end
  if entry.item == nil then
    if ctx.force then return false end
    return (mon.level or 1) >= TradeEvos.LEVEL
  end
  return ctx.force == true and ctx.item == entry.item
end

-- The hook: (nextFn, data, mon, entry, ctx) -> boolean.  `on()` says whether
-- the row is on.
function TradeEvos.hook(on)
  return function(nextFn, data, mon, entry, ctx)
    if on() then
      local answer = TradeEvos.decide(entry, mon, ctx)
      if answer ~= nil then return answer end
    end
    return nextFn(data, mon, entry, ctx)
  end
end

-- After Evolution.apply: the Pokemon evolved from the bag keeps its item.
function TradeEvos.keepItem(before, entry, evolved)
  if type(evolved) ~= "table" or type(before) ~= "table" then return evolved end
  if entry and entry.method == TradeEvos.METHOD and TradeEvos.fromBag[before] then
    evolved.item = before.item
  end
  TradeEvos.fromBag[before] = nil
  return evolved
end

-- The item's use from the bag, in the engine's item_effects shape (action
-- "stone": the party menu plays the evolution and spends the item only when
-- it happens).  deps: Evolution, ItemEffects, on().
function TradeEvos.record(deps)
  local Evolution, ItemEffects = deps.Evolution, deps.ItemEffects
  local function none(data)
    return { used = false, text = ItemEffects.text(data, ItemEffects.TEXT_NO_EFFECT) }
  end
  return {
    action = "stone", field = true, needsTarget = true,
    use = function(ctx)
      local mon, data = ctx.mon, ctx.data
      if not deps.on() or type(mon) ~= "table" or mon.isEgg or everstone(mon) then return none(data) end
      local entry = Evolution.checkMon(data, mon, { force = true, item = ctx.item })
      if not entry then return none(data) end
      TradeEvos.fromBag[mon] = true
      return { used = true, evolution = entry }
    end,
  }
end

-- The four items' bag menu: USE with the row on, Crystal's own (none)
-- otherwise.  `original` keeps Crystal's value the first time.  Returns how
-- many items were found.
function TradeEvos.applyItems(items, on, original)
  local n = 0
  if type(items) ~= "table" then return 0 end
  for _, id in ipairs(TradeEvos.ITEMS) do
    local def = items[id]
    if type(def) == "table" then
      n = n + 1
      if original[id] == nil then original[id] = def.fieldMenu or false end
      if on then
        def.fieldMenu = "ITEMMENU_PARTY"
      else
        def.fieldMenu = original[id] or nil
      end
    end
  end
  return n
end

-- The records where the engine reads them (its own table and the game's
-- merged one).
function TradeEvos.installRecords(ItemEffects, record, data)
  for _, id in ipairs(TradeEvos.ITEMS) do
    ItemEffects.RECORDS[id] = record
    if data and type(data.gen2ItemEffects) == "table" then data.gen2ItemEffects[id] = record end
  end
end

return TradeEvos
