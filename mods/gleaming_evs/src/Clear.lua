-- The item that clears a Pokemon's EVs (docs/dev/evs-plan.md, PR 5).
--
--   * FRESH MOCHI (the modern games' Fresh-Start Mochi, in Crystal's twelve
--     letters) puts all six EVs back to 0.  Every battle gives EVs, wanted
--     or not, and Crystal has no berries that take them away.
--   * The stats are worked out again; current HP drops only if it is now
--     over the maximum.  Happiness is not touched.
--   * A Pokemon with no EVs refuses it with Crystal's "It won't have any
--     effect." and the item is not spent.  Eggs are refused by the engine,
--     as for the vitamins.
--   * It copies CALCIUM's attributes (pocket, menus) at its own price, and is
--     sold wherever Crystal sells CALCIUM, right after the vitamins (after
--     ZINC when PR 3's ZINC is there).
local Clear = {}

Clear.ID = "FRESH_MOCHI"
Clear.NAME = "FRESH MOCHI"
Clear.PRICE = 5000
Clear.TEMPLATE = "CALCIUM"
Clear.AFTER = { "ZINC", "CALCIUM" }   -- the first one found in a list
Clear.DESCRIPTION = "Clears all EVs<NEXT>of one POKéMON."

-- The item: CALCIUM's attributes, its own id, name, price and words.
function Clear.item(template)
  local out = {}
  for k, v in pairs(template or {}) do
    if k ~= "index" and k ~= "source" then out[k] = v end
  end
  out.id = Clear.ID
  out.name = Clear.NAME
  out.description = Clear.DESCRIPTION
  out.price = Clear.PRICE
  out.pocket = out.pocket or "ITEM"
  out.fieldMenu = out.fieldMenu or "ITEMMENU_PARTY"
  out.battleMenu = out.battleMenu or "ITEMMENU_NOUSE"
  if out.canToss == nil then out.canToss = true end
  if out.canSelect == nil then out.canSelect = false end
  return out
end

-- The use, in the engine's item_effects shape (action "vitamin", so the
-- party menu treats it as one):
-- use(ctx = { item, mon, data }) -> { used, text }.
function Clear.record(deps)
  local Evs, Mon, ItemEffects, Saves = deps.Evs, deps.Mon, deps.ItemEffects, deps.Saves
  return {
    action = "vitamin", field = true, needsTarget = true,
    use = function(ctx)
      local mon, data = ctx.mon, ctx.data
      Saves.convert(Evs, Mon, mon, data)
      if not Evs.isEvs(mon.statExp) or Evs.total(mon.statExp) <= 0 then
        mon.statExp = Evs.isEvs(mon.statExp) and mon.statExp or Evs.zero()
        return { used = false, text = ItemEffects.text(data, ItemEffects.TEXT_NO_EFFECT) }
      end
      mon.statExp = Evs.zero()
      if data then Mon.refreshStats(mon, data) end
      local name = mon.nickname or mon.name or mon.species or "?"
      return { used = true, text = name .. "'s EVs\nwent back to 0." }
    end,
  }
end

-- FRESH_MOCHI after the last vitamin in every list that sells CALCIUM.
-- Running it again adds nothing.  Returns how many lists got it.
function Clear.stockMarts(data)
  local marts = data and data.gen2Marts
  local lists = type(marts) == "table" and marts.lists
  if type(lists) ~= "table" then return 0 end
  local n = 0
  for _, list in pairs(lists) do
    if type(list) == "table" then
      local pos, has, sells = {}, false, false
      for i, id in ipairs(list) do
        pos[id] = pos[id] or i
        if id == Clear.ID then has = true end
        if id == Clear.TEMPLATE then sells = true end
      end
      if sells and not has then
        local at
        for _, id in ipairs(Clear.AFTER) do
          if pos[id] then at = pos[id]; break end
        end
        table.insert(list, at + 1, Clear.ID)
        n = n + 1
      end
    end
  end
  return n
end

return Clear
