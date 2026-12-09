-- Changing an ability (docs/dev/abilities-plan.md, pull request 8): two
-- new items, with the names Gleaming Crystal gives them and the prices the
-- owner picked.
--
--   ABILITY CAP    swaps a Pokemon's two ordinary abilities (slot 1 <-> 2).
--                  Refused by a Pokemon with its hidden ability and by a
--                  species whose two ordinary abilities are the same.
--   ABILITYPATCH   gives a Pokemon its hidden ability, or takes it back to
--                  the first one.  Refused by a species with no hidden
--                  ability, or when the change would not change the ability.
--
-- A refusal says Crystal's "It won't have any effect." and keeps the item;
-- Eggs are refused by the engine, as for the vitamins.  Both copy CALCIUM's
-- attributes (pocket, menus) at their own prices and are sold wherever
-- Crystal sells CALCIUM (Goldenrod Dept. Store 4F, Celadon Dept. Store 5F),
-- after the vitamins and after Gleaming EVs' ZINC and FRESH MOCHI when that
-- mod is there.
local Items = {}

Items.CAP, Items.PATCH = "ABILITY_CAP", "ABILITYPATCH"
Items.TEMPLATE = "CALCIUM"
Items.LIST = {
  { id = Items.CAP, name = "ABILITY CAP", price = 6000,
    description = "Swaps a POKéMON's<NEXT>two abilities." },
  { id = Items.PATCH, name = "ABILITYPATCH", price = 14000,
    description = "Gives or removes<NEXT>a hidden ability." },
}
-- The item the new ones follow: the first one of these found in a list.
Items.AFTER = { "FRESH_MOCHI", "ZINC", Items.TEMPLATE }

-- The item's record: CALCIUM's attributes, its own id, name, price, words.
function Items.item(template, entry)
  local out = {}
  for k, v in pairs(template or {}) do
    if k ~= "index" and k ~= "source" then out[k] = v end
  end
  out.id, out.name, out.description, out.price = entry.id, entry.name, entry.description, entry.price
  out.pocket = out.pocket or "ITEM"
  out.fieldMenu = out.fieldMenu or "ITEMMENU_PARTY"
  out.battleMenu = out.battleMenu or "ITEMMENU_NOUSE"
  if out.canToss == nil then out.canToss = true end
  if out.canSelect == nil then out.canSelect = false end
  return out
end

-- The slot the item would give, or nil when it is refused.  `list` is the
-- species' three ability ids; `slot` the Pokemon's own.
function Items.target(itemId, slot, list)
  if type(list) ~= "table" or not list[1] then return nil end
  if itemId == Items.CAP then
    if slot == 3 or list[1] == list[2] or not list[2] then return nil end
    return slot == 1 and 2 or 1
  end
  if itemId == Items.PATCH then
    if not list[3] then return nil end
    local to = slot == 3 and 1 or 3
    if list[to] == list[slot] then return nil end
    return to
  end
  return nil
end

-- The use, in the engine's item_effects shape (action "vitamin", so the
-- party menu treats it as one): use(ctx = { item, mon, data }) ->
-- { used, text }.  deps: Slot, Species, Mon, ItemEffects, nameOf.
function Items.record(itemId, deps)
  local Slot, Species, Mon, ItemEffects = deps.Slot, deps.Species, deps.Mon, deps.ItemEffects
  return {
    action = "vitamin", field = true, needsTarget = true,
    use = function(ctx)
      local mon, data = ctx.mon, ctx.data
      local species = mon and Mon.partySpecies(mon)
      local list = species and Species.list(species)
      local to = mon and Items.target(itemId, Slot.get(mon), list)
      if not to then
        return { used = false, text = ItemEffects.text(data, ItemEffects.TEXT_NO_EFFECT) }
      end
      Slot.set(mon, to)
      -- Two lines in Crystal's eighteen letters (the longest name,
      -- Neutralizing Gas, is sixteen); the party screen shows whose it is.
      return { used = true, text = "Its ability is now\n" .. deps.nameOf(list[to]) .. "!" }
    end,
  }
end

-- Writes the records where the engine reads them.
function Items.installRecords(ItemEffects, records, data)
  for id, rec in pairs(records) do
    ItemEffects.RECORDS[id] = rec
    if data and type(data.gen2ItemEffects) == "table" then data.gen2ItemEffects[id] = rec end
  end
end

-- Both items after the last vitamin in every list that sells CALCIUM.
-- Running it again adds nothing.  Returns how many lists got them.
function Items.stockMarts(data)
  local marts = data and data.gen2Marts
  local lists = type(marts) == "table" and marts.lists
  if type(lists) ~= "table" then return 0 end
  local n = 0
  for _, list in pairs(lists) do
    if type(list) == "table" then
      local pos, has = {}, false
      for i, id in ipairs(list) do
        pos[id] = pos[id] or i
        if id == Items.CAP or id == Items.PATCH then has = true end
      end
      if pos[Items.TEMPLATE] and not has then
        local at
        for _, id in ipairs(Items.AFTER) do
          if pos[id] then at = pos[id]; break end
        end
        table.insert(list, at + 1, Items.CAP)
        table.insert(list, at + 2, Items.PATCH)
        n = n + 1
      end
    end
  end
  return n
end

return Items
