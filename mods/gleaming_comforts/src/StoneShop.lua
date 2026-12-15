-- The STONE SHOP: Gleaming Crystal's stone clerk on Goldenrod Dept. Store
-- 4F, beside Crystal's own clerk, with a mart of his own.
--
--   * The six stones Crystal has: FIRE, WATER, THUNDER, LEAF, SUN and MOON
--     (Gleaming's ICE, DUSK and SHINY are not in Crystal).
--   * ¥3,000 each, Gleaming's price.  Never under the game's own price
--     (selling pays half of it: no money from buying and selling back).
--   * No badge gate: he is there the first time you walk in.
--   * Gleaming's cell: the counter's right end (15, 5), facing up, so he is
--     talked to from the floor above the counter as Crystal's clerk is.
--
-- His script is Crystal's clerk's (faceplayer, opentext, the mart,
-- closetext) with a mod command in the mart's place: it opens the engine's
-- own STANDARD mart (BUY / SELL / QUIT, Crystal's lines) on the mod's list,
-- and main.lua puts the prices on its rows.  Nothing is written in the
-- game's mart lists.  Pure; tested without LOVE.
local StoneShop = {}

StoneShop.PRICE = 3000
StoneShop.STONES = { "FIRE_STONE", "WATER_STONE", "THUNDERSTONE", "LEAF_STONE", "SUN_STONE", "MOON_STONE" }

StoneShop.MAP = "GOLDENROD_DEPT_STORE_4F"
StoneShop.X, StoneShop.Y = 15, 5
StoneShop.SPRITE = "SPRITE_CLERK"
StoneShop.STANDING_UP = 7 -- SPRITEMOVEDATA_STANDING_UP
StoneShop.TAG = "stones"
StoneShop.SCRIPT = "gleaming_comforts:stone_clerk"
StoneShop.TALK = "gleaming_comforts.stone_clerk"

-- The stones the game has, in shelf order.
function StoneShop.stock(items)
  local out = {}
  for _, id in ipairs(StoneShop.STONES) do
    if type(items) == "table" and type(items[id]) == "table" then out[#out + 1] = id end
  end
  return out
end

-- The `marts` table his mart opens on (MartMenu.inventory reads
-- lists[martId + 1]; martId 0).
function StoneShop.marts(items)
  local list = StoneShop.stock(items)
  return { lists = { list }, default = list }
end

-- His price for `id`: ¥3,000, never under the item's own.
function StoneShop.price(items, id)
  local def = type(items) == "table" and items[id]
  return math.max(StoneShop.PRICE, tonumber(type(def) == "table" and def.price) or 0)
end

-- Puts his prices on a mart menu's rows (entries { id, name, price }).
function StoneShop.priced(menu)
  if type(menu) ~= "table" or type(menu.entries) ~= "table" then return 0 end
  for _, e in ipairs(menu.entries) do e.price = StoneShop.price(menu.items, e.id) end
  return #menu.entries
end

-- The script: Crystal's clerk's, the mod command in the mart's place.
function StoneShop.script()
  return {
    { op = "faceplayer" },
    { op = "opentext" },
    { op = "modcommand", verb = StoneShop.TALK, args = {} },
    { op = "closetext" },
    { op = "end" },
  }
end

-- Puts him on 4F and his script in the game's pool; a second run adds
-- nothing.  Answers whether he is there.
function StoneShop.apply(data)
  local maps = data and data.gen2Maps
  local def = type(maps) == "table" and maps[StoneShop.MAP]
  if type(def) ~= "table" then return false end
  local sprites = data.gen2Sprites
  if type(sprites) == "table" and sprites[StoneShop.SPRITE] == nil then return false end
  data.gen2Scripts = data.gen2Scripts or {}
  data.gen2Scripts[StoneShop.SCRIPT] = StoneShop.script()
  def.objects = def.objects or {}
  local n = 0
  for _, o in ipairs(def.objects) do
    if o.gleamingComforts == StoneShop.TAG then return true end
    if (o.index or 0) > n then n = o.index end
  end
  table.insert(def.objects, {
    type = 0, sprite = StoneShop.SPRITE, movement = StoneShop.STANDING_UP,
    x = StoneShop.X, y = StoneShop.Y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
    palette = 0, sight = 0, eventFlag = 0xFFFF, scriptKey = StoneShop.SCRIPT,
    index = n + 1, gleamingComforts = StoneShop.TAG,
  })
  return true
end

return StoneShop
