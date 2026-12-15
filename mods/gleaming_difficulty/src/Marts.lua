-- The marts on HARD and ULTRA (docs/dev/items-plan.md, pull request 4):
-- Gleaming Crystal's battle items on the shelves, by badges (Johto's and
-- Kanto's counted together).
--
-- Nothing is written in the game's mart lists: the rows are added each
-- time a mart opens (main.lua wraps the engine's MartMenu:buildEntries), so
-- they follow the badges and the difficulty, and no other mod's rows (the
-- TMs of gleaming_moveset) are touched.  A row already on the shelf is not
-- repeated, an item the game does not have is never shown, and no price is
-- ever under Crystal's own (selling pays half of it: no money from buying
-- and selling back) -- except the type boosters: all of them cost
-- Marts.BOOSTER_PRICE, Charcoal (9800) and Dragon Scale (2100) too, and on
-- HARD and ULTRA they sell for half of that (Marts.sellPrice, main.lua
-- wraps MartMenu:offerToSell), so buying and selling back still pays
-- nothing.
local Marts = {}

-- Crystal's mart numbers (data/items/marts.asm, 0-based).
Marts.GENERAL = {
  [2] = "VIOLET", [3] = "AZALEA", [4] = "CIANWOOD", [5] = "GOLDENROD_2F", [13] = "OLIVINE",
  [14] = "ECRUTEAK", [16] = "MAHOGANY", [17] = "BLACKTHORN", [18] = "VIRIDIAN", [19] = "PEWTER",
  [20] = "CERULEAN", [21] = "LAVENDER", [22] = "VERMILION", [23] = "CELADON_2F", [29] = "FUCHSIA",
  [30] = "SAFFRON", [32] = "INDIGO",
}
-- The three stores of the strongest items: Goldenrod 3F and Celadon 5F
-- (Crystal's X item floors) and the Indigo Plateau.
Marts.BATTLE = { [7] = "GOLDENROD_3F", [28] = "CELADON_5F", [32] = "INDIGO" }
-- No held items from the two first marts' second tier.
Marts.NOT_SECOND = { [2] = true, [3] = true }

-- The 17 type boosters (Normal: PINK_BOW; Dragon: DRAGON_SCALE).
Marts.BOOSTERS = {
  "PINK_BOW", "BLACKBELT_I", "SHARP_BEAK", "POISON_BARB", "SOFT_SAND", "HARD_STONE", "SILVERPOWDER",
  "SPELL_TAG", "METAL_COAT", "CHARCOAL", "MYSTIC_WATER", "MIRACLE_SEED", "MAGNET", "TWISTEDSPOON",
  "NEVERMELTICE", "DRAGON_SCALE", "BLACKGLASSES",
}

-- { badges, which marts, rows = { { id, price }, ... }, needs = mod id }.
Marts.TIERS = {
  { badges = 1, marts = "general", rows = {} },
  { badges = 1, marts = "general", rows = { { "BERRY", 200 }, { "MINT_BERRY", 250 } } },
  { badges = 3, marts = "second", rows = {
    { "LEFTOVERS", 4000 }, { "FOCUS_BAND", 4000 }, { "BRIGHTPOWDER", 4000 } } },
  { badges = 3, marts = "second", needs = "gleaming_items", rows = {
    { "MUSCLE_BAND", 4000 }, { "WISE_GLASSES", 4000 }, { "SHELL_BELL", 4000 }, { "EVIOLITE", 2000 } } },
  { badges = 4, marts = "general", rows = { { "GOLD_BERRY", 600 } } },
  { badges = 6, marts = "general", rows = { { "MIRACLEBERRY", 800 } } },
  { badges = 6, marts = "battle", needs = "gleaming_items", rows = {
    { "CHOICE_BAND", 4000 }, { "CHOICE_SPECS", 4000 }, { "CHOICE_SCARF", 4000 }, { "LIFE_ORB", 4000 },
    { "FOCUS_SASH", 4000 }, { "ROCKY_HELMET", 4000 }, { "EXPERT_BELT", 4000 }, { "ASSAULT_VEST", 4000 } } },
}
Marts.BOOSTER_PRICE = 1000
Marts.IS_BOOSTER = {}
for _, id in ipairs(Marts.BOOSTERS) do
  local rows = Marts.TIERS[1].rows
  rows[#rows + 1] = { id, Marts.BOOSTER_PRICE }
  Marts.IS_BOOSTER[id] = true
end

-- The price a sale on HARD and ULTRA halves for item `id` (`def` its items
-- record): a type booster's shelf price when Crystal's is higher, its own
-- price otherwise.
function Marts.sellPrice(id, def)
  local own = tonumber(type(def) == "table" and def.price) or 0
  if Marts.IS_BOOSTER[id] then return math.min(own, Marts.BOOSTER_PRICE) end
  return own
end

local function inMarts(kind, martId)
  if kind == "general" then return Marts.GENERAL[martId] ~= nil end
  if kind == "second" then return Marts.GENERAL[martId] ~= nil and not Marts.NOT_SECOND[martId] end
  if kind == "battle" then return Marts.BATTLE[martId] ~= nil end
  return false
end

-- The rows mart `martId` adds with `badges` badges: { { id, price }, ... }
-- in shelf order.  `items` is the game's items table (an item it lacks is
-- left out; the price is never under its own but for the boosters'), `has(modId)` says whether a
-- mod is installed.
function Marts.rows(martId, badges, items, has)
  local out = {}
  badges = tonumber(badges) or 0
  for _, tier in ipairs(Marts.TIERS) do
    if badges >= tier.badges and inMarts(tier.marts, martId) and (not tier.needs or (has and has(tier.needs))) then
      for _, row in ipairs(tier.rows) do
        local def = items and items[row[1]]
        if type(def) == "table" then
          local price = row[2]
          if not Marts.IS_BOOSTER[row[1]] then price = math.max(price, tonumber(def.price) or 0) end
          out[#out + 1] = { row[1], price }
        end
      end
    end
  end
  return out
end

-- Appends Marts.rows to a mart menu's entries (entries { id, name, price }),
-- leaving out the items already on its shelf.  Answers how many it added.
function Marts.extend(menu, badges, has)
  if type(menu) ~= "table" or type(menu.entries) ~= "table" or menu.martType == "BARGAIN" then return 0 end
  local shelf = {}
  for _, e in ipairs(menu.entries) do shelf[e.id] = true end
  local added = 0
  for _, row in ipairs(Marts.rows(tonumber(menu.martId) or -1, badges, menu.items, has)) do
    if not shelf[row[1]] then
      shelf[row[1]] = true
      local def = menu.items[row[1]]
      menu.entries[#menu.entries + 1] = { id = row[1], name = def.name or row[1], price = row[2] }
      added = added + 1
    end
  end
  return added
end

return Marts
