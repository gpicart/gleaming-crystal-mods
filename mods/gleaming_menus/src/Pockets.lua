-- The bag's pockets (docs/dev/helpers-plan.md, gleaming_menus PR 1): no
-- pocket is ever full, and a Held items pocket.  Both with BAG GLEAMING and
-- BAG CRYSTAL alike.
--
--   no limit     Bag.capacity answers Pockets.ROOM for every pocket (or the
--                engine's answer when it is bigger: another mod's
--                bagSize, Gleaming Moveset's extra TMs).  Crystal's PC keeps
--                its 50 (Bag.pcAdd has a cap of its own).
--   Held items   a pocket of the PACK, second, for every item whose only
--                use is to be held (Pockets.isHeld).  The items keep their
--                own pocket in the data (ITEM): the Held pocket is the
--                PACK's view of them, so the save, the PC, the marts and
--                every other mod see Crystal's ITEM pocket as before.
--
-- The engine's seams (permission engine_internals):
--
--   PackMenu.POCKETS   the PACK's own table of pockets: { id = "HELD" } is
--                      put in second place (the same table the screen reads)
--   PackMenu.pocketOf  "HELD" for a held item
--   PackMenu.rebuild   a Held row shows its quantity, as an ITEM row does
--   PackMenu.new       GIVE from the party (a chooser with no pocket named)
--                      opens on the Held pocket
--   PackGfx.draw       with BAG CRYSTAL the Held page draws the Items page's
--                      bag and its own plaque ("HELD")
--   Bag.capacity       the room
--   Bag.move           SELECT's move counts the rows of the pocket on the
--                      screen (the engine counts the data's pocket, which
--                      would mix Items and Held items)
local MODULE = ...
local ItemIcons = require((MODULE:gsub("Pockets$", "ItemIcons")))

local Pockets = {}

Pockets.HELD = "HELD"

-- More stacks than any bag holds: Crystal has 251 items.
Pockets.ROOM = 999

-- Items Crystal uses only while held whose drawing is another kind's (the
-- trade evolution items are drawn with the stones).
Pockets.HELD_IDS = { KINGS_ROCK = true, METAL_COAT = true, DRAGON_SCALE = true, UP_GRADE = true }

-- True for an item whose only use is to be held: an item of Crystal's ITEM
-- pocket that is drawn as a held item (a held effect, or one of the held
-- items Crystal gives no effect: Lucky Egg, Everstone...), or a trade item,
-- and that has no use from the bag's USE.  A Berry stays in Items (it is
-- used from the bag too).  Another mod's item says it with
-- `bagPocket = "HELD"` (or anything else to stay where it is), or by a
-- held effect.
function Pockets.isHeld(id, def)
  if type(def) ~= "table" then return false end
  if def.bagPocket ~= nil then return def.bagPocket == Pockets.HELD end
  if (def.pocket or "ITEM") ~= "ITEM" then return false end
  if def.fieldMenu and def.fieldMenu ~= "ITEMMENU_NOUSE" then return false end
  if Pockets.HELD_IDS[tostring(id)] then return true end
  return ItemIcons.kind(id, def) == "held"
end

-- The pocket the PACK shows item `id` in: "HELD" for a held item, else the
-- data's pocket (ITEM when none).
function Pockets.pocketOf(id, items)
  local def = items and items[id]
  if Pockets.isHeld(id, def) then return Pockets.HELD end
  return (def and def.pocket) or "ITEM"
end

-- Puts { id = "HELD" } second in `list` (the PACK's POCKETS) once.
function Pockets.addTo(list)
  for _, p in ipairs(list) do
    if p.id == Pockets.HELD then return false end
  end
  table.insert(list, math.min(2, #list + 1), { id = Pockets.HELD })
  return true
end

-- Bag.move over the PACK's pockets: moves `id` to place `toIndex` among the
-- rows of `pocket` (as the screen shows it), the other pockets' places in
-- the order untouched.
function Pockets.move(order, id, pocket, toIndex, items)
  local slots, ids = {}, {}
  for i = 1, #order do
    if Pockets.pocketOf(order[i], items) == pocket then
      slots[#slots + 1] = i
      ids[#ids + 1] = order[i]
    end
  end
  local from
  for i = 1, #ids do
    if ids[i] == id then from = i break end
  end
  if not from then return false end
  local to = math.max(1, math.min(math.floor(tonumber(toIndex) or from), #ids))
  if to == from then return false end
  table.insert(ids, to, table.remove(ids, from))
  for i = 1, #slots do order[slots[i]] = ids[i] end
  return true
end

-- Crystal's pocket plaque (DrawPocketName: a black plate in red at tiles
-- 0-4, 7-9) reads "Held" on the Held page: the Items plate's word is
-- covered in black and the word printed white, in the game's font.
Pockets.PLAQUE = { x = 2, y = 62, w = 33, h = 11, word = "Held", tx = 0.75, ty = 8 }
function Pockets.drawPlaque(Chrome)
  local p = Pockets.PLAQUE
  love.graphics.setColor(0, 0, 0, 1)
  love.graphics.rectangle("fill", p.x, p.y, p.w, p.h)
  Chrome.printInverted(p.word, p.tx, p.ty, Chrome.DEFAULT_BOX_PALETTE)
  love.graphics.setColor(1, 1, 1, 1)
end

-- engine: { PackMenu, PackGfx, Bag, Chrome }.  Safe to call twice.
function Pockets.install(Patch, engine)
  local TAG = "gleaming_menus.pockets"
  local PackMenu, Bag = engine.PackMenu, engine.Bag
  Pockets.addTo(PackMenu.POCKETS)

  Patch.wrap(Bag, "capacity", TAG, function(original, ...)
    local cap = original(...)
    if type(cap) == "number" and cap > Pockets.ROOM then return cap end
    return Pockets.ROOM
  end)

  Patch.wrap(Bag, "move", TAG, function(original, save, id, pocket, toIndex, data, ...)
    if not save then return original(save, id, pocket, toIndex, data, ...) end
    local items = (data and data.items) or require("src.core.Data").items
    return Pockets.move(Bag.order(save, data), id, pocket, toIndex, items)
  end)

  Patch.wrap(PackMenu, "pocketOf", TAG, function(original, self, itemId, ...)
    local pocket = original(self, itemId, ...)
    if pocket == "ITEM" and Pockets.isHeld(itemId, self.items and self.items[itemId]) then
      return Pockets.HELD
    end
    return pocket
  end)

  Patch.wrap(PackMenu, "rebuild", TAG, function(original, self, ...)
    local a, b = original(self, ...)
    if self:pocket().id == Pockets.HELD then
      for _, row in ipairs(self.rows or {}) do row.showCount = true end
    end
    return a, b
  end)

  Patch.wrap(PackMenu, "new", TAG, function(original, game, opts, ...)
    -- GIVE from the party: a chooser that names no pocket (a mart's SELL
    -- and the PC's DEPOSIT name ITEM).
    if type(opts) == "table" and opts.give and opts.pocket == nil then
      local copy = {}
      for k, v in pairs(opts) do copy[k] = v end
      copy.pocket = Pockets.HELD
      opts = copy
    end
    return original(game, opts, ...)
  end)

  local PackGfx = engine.PackGfx
  if PackGfx then
    Patch.wrap(PackGfx, "draw", TAG, function(original, self, pocketId, ...)
      if pocketId ~= Pockets.HELD then return original(self, pocketId, ...) end
      original(self, "ITEM", ...)
      Pockets.drawPlaque(engine.Chrome)
    end)
  end
end

return Pockets
