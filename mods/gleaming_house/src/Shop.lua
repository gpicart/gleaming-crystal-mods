-- The basement's clerk: the CATALOGUE and the BOUTIQUE (docs/dev/house-
-- plan.md, decision 3; pull request 8).
--
-- Pure: what he sells for a badge count, in rows.  Tested without LOVE
-- (tests/basement_test.lua).
--
--   * the CATALOGUE: what Crystal's town marts sell, each mart from the
--     badge count at which it is reached (Shop.MARTS), at the ROM's prices.
--     No TMs, no mail, no vitamins, no special shops (Mahogany's, the
--     Cianwood pharmacy, the Underground's herbs, Mt. Moon's).  He asks for
--     a row first (Shop.ROWS) and his mart opens on that row alone;
--   * the BOUTIQUE (after the CATALOGUE): two more rows, STONES and HELD
--     ITEMS.  Crystal sells neither, and the ROM's prices for held items
--     are their selling value (Leftovers ¥200), so the prices are the
--     mod's (Shop.STONES, Shop.HELD).
local Shop = {}

-- Crystal's marts by number (data/items/marts.asm order) and the badges
-- from which each is reached: Johto's gyms in order, Kanto from the League.
Shop.MARTS = {
  { mart = 1, name = "CHERRYGROVE_DEX", badges = 0 },
  { mart = 2, name = "VIOLET", badges = 0 },
  { mart = 3, name = "AZALEA", badges = 1 },
  { mart = 5, name = "GOLDENROD_2F_1", badges = 2 },
  { mart = 6, name = "GOLDENROD_2F_2", badges = 2 },
  { mart = 7, name = "GOLDENROD_3F", badges = 2 },
  { mart = 14, name = "ECRUTEAK", badges = 3 },
  { mart = 13, name = "OLIVINE", badges = 4 },
  { mart = 17, name = "BLACKTHORN", badges = 7 },
  { mart = 32, name = "INDIGO_PLATEAU", badges = 8 },
  { mart = 18, name = "VIRIDIAN", badges = 8 },
  { mart = 19, name = "PEWTER", badges = 8 },
  { mart = 20, name = "CERULEAN", badges = 8 },
  { mart = 21, name = "LAVENDER", badges = 8 },
  { mart = 22, name = "VERMILION", badges = 8 },
  { mart = 23, name = "CELADON_2F_1", badges = 8 },
  { mart = 24, name = "CELADON_2F_2", badges = 8 },
  { mart = 28, name = "CELADON_5F_2", badges = 8 },
  { mart = 29, name = "FUCHSIA", badges = 8 },
  { mart = 30, name = "SAFFRON", badges = 8 },
}

-- The catalogue's rows, the most useful first.  An item on sale no row
-- names goes to the last row.  A row with nothing on sale is not offered.
Shop.ROWS = {
  { label = "RECOVERY", items = { "FULL_RESTORE", "MAX_POTION", "HYPER_POTION", "SUPER_POTION", "POTION",
    "REVIVE", "FULL_HEAL", "PARLYZ_HEAL", "AWAKENING", "BURN_HEAL", "ANTIDOTE", "ICE_HEAL" } },
  { label = "POKé BALLS", items = { "ULTRA_BALL", "GREAT_BALL", "POKE_BALL" } },
  { label = "OTHER", items = { "MAX_REPEL", "SUPER_REPEL", "REPEL", "ESCAPE_ROPE", "X_ATTACK", "X_DEFEND",
    "X_SPEED", "X_SPECIAL", "X_ACCURACY", "DIRE_HIT", "GUARD_SPEC", "POKE_DOLL", "CHARCOAL" } },
}

-- BOUTIQUE.  STONES: the evolution stones and the Everstone at the ROM's
-- stone price (the Moon Stone has none there).  HELD ITEMS by tier: the
-- items that boost a type at Charcoal's price in Azalea, the battle items
-- from eight badges, Leftovers from the Hall of Fame.  Never sold: Lucky
-- Egg and Amulet Coin, the one-species items, Berserk Gene, the Berries.
-- Charcoal stays the catalogue's (Azalea's).
Shop.STONES_LABEL = "STONES"
Shop.HELD_LABEL = "HELD ITEMS"
Shop.STONE_PRICE = 2100
Shop.STONES = { "FIRE_STONE", "WATER_STONE", "THUNDERSTONE", "LEAF_STONE", "SUN_STONE", "MOON_STONE",
  "EVERSTONE" }
Shop.HELD = {
  { badges = 6, price = 9800, items = { "MYSTIC_WATER", "MIRACLE_SEED", "MAGNET", "NEVERMELTICE", "BLACKBELT_I",
    "POISON_BARB", "SOFT_SAND", "SHARP_BEAK", "TWISTEDSPOON", "SILVERPOWDER", "HARD_STONE", "SPELL_TAG",
    "DRAGON_FANG", "METAL_COAT", "BLACKGLASSES", "PINK_BOW", "POLKADOT_BOW" } },
  { badges = 8, price = 10000, items = { "QUICK_CLAW", "KINGS_ROCK", "SCOPE_LENS", "BRIGHTPOWDER", "FOCUS_BAND",
    "SMOKE_BALL" } },
  { hof = true, price = 20000, items = { "LEFTOVERS" } },
}

local function skip(id)
  return id:find("^TM_") or id:find("^HM_") or id:find("MAIL$")
end

-- The catalogue's stock at `badges`: item ids, first seen first.
-- `lists`: the ROM's mart lists (marts.lists, indexed from 1 = mart 0).
function Shop.stock(lists, badges)
  local out, seen = {}, {}
  for _, row in ipairs(Shop.MARTS) do
    local list = lists and lists[row.mart + 1]
    if type(list) == "table" and (badges or 0) >= row.badges then
      for _, e in ipairs(list) do
        local id = type(e) == "table" and (e.item or e.id) or e
        if type(id) == "string" and not seen[id] and not skip(id) then
          seen[id] = true
          out[#out + 1] = id
        end
      end
    end
  end
  return out
end

-- The catalogue's rows for `stock`: { { label, items } }.
function Shop.rows(stock)
  local onSale, placed = {}, {}
  for _, id in ipairs(stock or {}) do onSale[id] = true end
  local out = {}
  for _, row in ipairs(Shop.ROWS) do
    local items = {}
    for _, id in ipairs(row.items) do
      if onSale[id] and not placed[id] then
        placed[id] = true
        items[#items + 1] = id
      end
    end
    out[#out + 1] = { label = row.label, items = items }
  end
  local last = out[#out]
  for _, id in ipairs(stock or {}) do
    if not placed[id] then
      placed[id] = true
      last.items[#last.items + 1] = id
    end
  end
  local kept = {}
  for _, row in ipairs(out) do
    if #row.items > 0 then kept[#kept + 1] = row end
  end
  return kept
end

-- The BOUTIQUE's two rows at `badges` and `hof`, each { label, items,
-- prices = { [id] = ¥ } }; `known(id)` leaves out what the game has not.
function Shop.boutique(badges, hof, known)
  known = known or function() return true end
  local stones = { label = Shop.STONES_LABEL, items = {}, prices = {} }
  for _, id in ipairs(Shop.STONES) do
    if known(id) then
      stones.items[#stones.items + 1] = id
      stones.prices[id] = Shop.STONE_PRICE
    end
  end
  local held = { label = Shop.HELD_LABEL, items = {}, prices = {} }
  for _, tier in ipairs(Shop.HELD) do
    local open = tier.hof and hof or (not tier.hof and (badges or 0) >= tier.badges)
    if open then
      for _, id in ipairs(tier.items) do
        if known(id) then
          held.items[#held.items + 1] = id
          held.prices[id] = tier.price
        end
      end
    end
  end
  local out = {}
  if #stones.items > 0 then out[#out + 1] = stones end
  if #held.items > 0 then out[#out + 1] = held end
  return out
end

-- Every row the clerk offers: the catalogue's, then with BOUTIQUE its two.
function Shop.clerkRows(lists, badges, hof, boutique, known)
  local rows = Shop.rows(Shop.stock(lists, badges))
  if boutique then
    for _, row in ipairs(Shop.boutique(badges, hof, known)) do rows[#rows + 1] = row end
  end
  return rows
end

return Shop
