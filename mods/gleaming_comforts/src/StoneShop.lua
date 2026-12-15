-- STONE SHOP: the evolution stones on Goldenrod Dept. Store 4F's shelf, as
-- Gleaming Crystal sells them there (its stone clerk on 4F, ¥3,000 each,
-- open from the first visit).
--
--   * The six stones Crystal has: FIRE, WATER, THUNDER, LEAF, SUN and MOON
--     (Gleaming's ICE, DUSK and SHINY are not in Crystal).
--   * ¥3,000 each, Gleaming's price.  Never under the game's own price
--     (selling pays half of it: no money from buying and selling back).
--   * No badge gate: the shelf is there the first time you walk in.
--
-- Nothing is written in the game's mart lists: the rows are added each time
-- the 4F mart opens (main.lua wraps the engine's MartMenu:buildEntries), so
-- the row's OPTIONS switch counts at once and no other mod's rows (Gleaming
-- EVs' ZINC) are touched.  A stone already on the shelf is not repeated, an
-- item the game does not have is never shown.  Pure; tested without LOVE.
local StoneShop = {}

-- Crystal's (and Gold's and Silver's) mart 8: MART_GOLDENROD_4F, the
-- vitamins' floor (data/items/marts.asm, 0-based).
StoneShop.MART = 8
StoneShop.PRICE = 3000
StoneShop.STONES = { "FIRE_STONE", "WATER_STONE", "THUNDERSTONE", "LEAF_STONE", "SUN_STONE", "MOON_STONE" }

-- The rows mart `martId` adds: { { id, price }, ... } in shelf order.
-- `items` is the game's items table.
function StoneShop.rows(martId, items)
  local out = {}
  if tonumber(martId) ~= StoneShop.MART then return out end
  for _, id in ipairs(StoneShop.STONES) do
    local def = items and items[id]
    if type(def) == "table" then
      out[#out + 1] = { id, math.max(StoneShop.PRICE, tonumber(def.price) or 0) }
    end
  end
  return out
end

-- Appends StoneShop.rows to a mart menu's entries (entries { id, name,
-- price }), leaving out what is already on its shelf.  Only a STANDARD
-- mart.  Answers how many it added.
function StoneShop.extend(menu)
  if type(menu) ~= "table" or type(menu.entries) ~= "table" or type(menu.items) ~= "table" then return 0 end
  if menu.martType ~= nil and menu.martType ~= "STANDARD" then return 0 end
  local shelf = {}
  for _, e in ipairs(menu.entries) do shelf[e.id] = true end
  local added = 0
  for _, row in ipairs(StoneShop.rows(menu.martId, menu.items)) do
    if not shelf[row[1]] then
      shelf[row[1]] = true
      local def = menu.items[row[1]]
      menu.entries[#menu.entries + 1] = { id = row[1], name = def.name or row[1], price = row[2] }
      added = added + 1
    end
  end
  return added
end

return StoneShop
