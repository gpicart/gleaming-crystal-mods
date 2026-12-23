-- Nora's furniture (docs/dev/house-plan.md, "What the player sees" 4; pull
-- request 4): the furniture of Crystal's other homes, bought once each at
-- her desk (FURNITURE) and set up in the room with the decorating mode.
--
-- Every piece is a block of one of Crystal's tilesets, copied into the
-- room's (src/Tiles.lua): `from` and `block` say which.  `kind`:
--   wall   on the north wall's row (a block slot of row 0)
--   block  on any free floor block
--   wide   two floor blocks side by side (`block` and `right`)
-- `surface`: a table, a doll may stand on its solid cells (src/Decor.lua).
-- The save: decor.owned[id] = true (src/Decor.lua).
local Catalogue = {}

local PH, H = "TILESET_PLAYERS_HOUSE", "TILESET_HOUSE"

-- In the list's order.  Prices as Gleaming's furniture (¥1,000 to ¥4,000);
-- CHEAP IMPROVEMENTS does not touch them.
Catalogue.PIECES = {
  { id = "tv", label = "TV", kind = "wall", from = PH, block = 0x02, price = 4000 },
  { id = "kitchen", label = "KITCHEN", kind = "wall", from = PH, block = 0x07, price = 3000 },
  { id = "fridge", label = "FRIDGE", kind = "wall", from = PH, block = 0x0f, price = 3000 },
  { id = "bookshelf", label = "BOOKSHELF", kind = "wall", from = PH, block = 0x1b, price = 2000 },
  { id = "bookcase", label = "BOOKCASE", kind = "wall", from = H, block = 0x04, price = 2000 },
  { id = "picture", label = "PICTURE", kind = "wall", from = H, block = 0x0e, price = 1000 },
  { id = "window", label = "WINDOW", kind = "wall", from = H, block = 0x05, price = 1000 },
  { id = "dining", label = "DINING TABLE", kind = "wide", from = PH, block = 0x0c, right = 0x0d, price = 3000,
    surface = true },
  { id = "bigtable", label = "BIG TABLE", kind = "block", from = H, block = 0x2d, price = 3000, surface = true },
  { id = "flowers", label = "FLOWER BOX", kind = "block", from = H, block = 0x2c, price = 1500 },
}
Catalogue.BY_ID = {}
for i, p in ipairs(Catalogue.PIECES) do
  p.order = i
  Catalogue.BY_ID[p.id] = p
end

-- Crystal's own decorations Nora sells too (gpicart, 2026-12-20: what
-- Gleaming Crystal's furniture shop sold that Crystal draws: its beds,
-- rugs, plants and pictures).  They are the bedroom's decorations (DECO
-- ids, src.core.gen2.Decorations): bought, their Crystal flag is set, so
-- they are the player's in the room and in the bedroom's PC alike, as the
-- ones Mom buys.  Gleaming's prices.  The FEATHERY BED is the house bed's
-- own cover and the TOWN MAP poster comes with the bedroom: not sold.
Catalogue.DECOS = {
  { deco = 3, label = "PINK BED", price = 3000 },
  { deco = 4, label = "POLKADOT BED", price = 3000 },
  { deco = 5, label = "PIKACHU BED", price = 3000 },
  { deco = 7, label = "RED CARPET", price = 1000 },
  { deco = 8, label = "BLUE CARPET", price = 1000 },
  { deco = 9, label = "YELLOW CARPET", price = 1000 },
  { deco = 10, label = "GREEN CARPET", price = 1000 },
  { deco = 12, label = "MAGNAPLANT", price = 2000 },
  { deco = 13, label = "TROPICPLANT", price = 2000 },
  { deco = 14, label = "JUMBOPLANT", price = 2000 },
  { deco = 17, label = "PIKACHU POSTER", price = 1000 },
  { deco = 18, label = "CLEFAIRY POSTER", price = 1000 },
  { deco = 19, label = "JIGGLYPUFF POSTER", price = 1000 },
}
for _, p in ipairs(Catalogue.DECOS) do
  p.id = "deco:" .. p.deco
  Catalogue.BY_ID[p.id] = p
end

-- The blocks src/Tiles.lua copies: one row per block (a wide piece is two,
-- "<id>" and "<id>:right").
function Catalogue.tiles()
  local out = {}
  for _, p in ipairs(Catalogue.PIECES) do
    out[#out + 1] = { id = p.id, from = p.from, block = p.block }
    if p.right then out[#out + 1] = { id = p.id .. ":right", from = p.from, block = p.right } end
  end
  return out
end

local function record(store)
  local decor = store and store:get("decor")
  return type(decor) == "table" and decor or nil
end

function Catalogue.owns(store, id)
  local decor = record(store)
  return decor ~= nil and type(decor.owned) == "table" and decor.owned[id] == true
end

-- The pieces not bought yet, in order: her furniture, then Crystal's
-- decorations the player lacks.  `decos`: { owns(decoId), give(decoId) }
-- (the game's events); without it no decoration is offered.
function Catalogue.forSale(store, decos)
  local out = {}
  for _, p in ipairs(Catalogue.PIECES) do
    if not Catalogue.owns(store, p.id) then out[#out + 1] = p end
  end
  if decos and decos.owns then
    for _, p in ipairs(Catalogue.DECOS) do
      if not decos.owns(p.deco) then out[#out + 1] = p end
    end
  end
  return out
end

-- Buys one: env.money(), env.spend(n).  Answers true, or false and "poor"
-- / "owned" / "unknown".
-- A piece's price: `pay(n)`, when given, is what the player pays for n
-- (CASUAL halves it, as Gleaming Crystal's furniture).
function Catalogue.price(id, pay)
  local p = Catalogue.BY_ID[id]
  if not p then return 0 end
  return pay and pay(p.price) or p.price
end

function Catalogue.buy(store, id, env)
  local p = Catalogue.BY_ID[id]
  if not p then return false, "unknown" end
  if p.deco then
    local decos = env.decos
    if not (decos and decos.owns and decos.give) then return false, "unknown" end
    if decos.owns(p.deco) then return false, "owned" end
    local price = Catalogue.price(id, env.pay)
    if env.money() < price then return false, "poor" end
    env.spend(price)
    decos.give(p.deco)
    return true
  end
  if Catalogue.owns(store, id) then return false, "owned" end
  local price = Catalogue.price(id, env.pay)
  if env.money() < price then return false, "poor" end
  env.spend(price)
  local decor = record(store) or {}
  decor.owned = type(decor.owned) == "table" and decor.owned or {}
  decor.owned[id] = true
  store:set("decor", decor)
  return true
end

return Catalogue
