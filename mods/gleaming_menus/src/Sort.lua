-- Sorting a pocket of the bag (docs/dev/helpers-plan.md, gleaming_menus PR
-- 2), Gleaming Crystal's PackSort on the original Crystal.
--
-- START in the bag (Crystal's pack does nothing with it) opens a small menu
-- in the place and the shape of the item submenu, the engine's own box,
-- cursor and keys:
--
--   NAME   the pocket by name
--   QTY    by quantity, most first, then by name
--   TYPE   Items only: the evolution items first (every item a species
--          evolves with), then the rest, each group by name
--   VIEW   BAG GLEAMING only: the other view, cards or grid (what START
--          did before this menu)
--   QUIT
--
-- Other mods may add a row to a pocket's menu (exports.addStartRow: Gleaming
-- Unlocks' NEED in the TM/HM pocket).
--
-- Key items have NAME, VIEW, QUIT (no quantity); the TM/HM pocket is in
-- number order already and has VIEW, QUIT, so with BAG CRYSTAL START does
-- nothing there.  The sort rewrites the pocket's rows in the bag's order
-- (save.bagOrder, the list SELECT rewrites), at the places the pocket's
-- rows had, so the other pockets do not move; the cursor goes to the first
-- row.  In battle the bag is the same screen, so START sorts there too.
--
-- Seams (permission engine_internals): PackMenu.update (START opens the
-- menu), PackMenu.chooseSubmenu (its rows), PackMenu.submenuLabel (its
-- words: the engine reads only its own five from Crystal's data).
local Sort = {}

Sort.NAME, Sort.QTY, Sort.TYPE, Sort.VIEW, Sort.QUIT = "NAME", "QTY", "TYPE", "VIEW", "quit"
Sort.MODE = { NAME = "name", QTY = "amount", TYPE = "type" }

-- Rows other mods add (exports.addStartRow): { pocket, label, show(menu),
-- choose(menu) }, after the sorts and before VIEW.
Sort.extra = {}

-- The menu's rows for pocket `pocketId`; `gleaming`: BAG GLEAMING (VIEW);
-- `menu` the bag, for the other mods' rows.  nil when the menu would hold
-- QUIT alone.
function Sort.rowsFor(pocketId, gleaming, menu)
  local rows
  if pocketId == "TM_HM" then rows = {}
  elseif pocketId == "KEY_ITEM" then rows = { Sort.NAME }
  elseif pocketId == "ITEM" then rows = { Sort.NAME, Sort.QTY, Sort.TYPE }
  else rows = { Sort.NAME, Sort.QTY } end
  for _, row in ipairs(Sort.extra) do
    if row.pocket == pocketId then
      local ok, shown = pcall(row.show, menu)
      if ok and shown then rows[#rows + 1] = row.label end
    end
  end
  if gleaming then rows[#rows + 1] = Sort.VIEW end
  if #rows == 0 then return nil end
  rows[#rows + 1] = Sort.QUIT
  return rows
end

-- The order of `ids` for `mode`.  info: { name(id), count(id), group(id) }.
function Sort.sorted(ids, mode, info)
  local out = {}
  for i, id in ipairs(ids) do out[i] = id end
  local function name(id) return tostring(info.name(id) or id):upper() end
  local function byName(a, b)
    local na, nb = name(a), name(b)
    if na ~= nb then return na < nb end
    return tostring(a) < tostring(b)
  end
  local cmp = byName
  if mode == "amount" then
    cmp = function(a, b)
      local ca, cb = info.count(a) or 0, info.count(b) or 0
      if ca ~= cb then return ca > cb end
      return byName(a, b)
    end
  elseif mode == "type" and info.group then
    cmp = function(a, b)
      local ga, gb = info.group(a) or math.huge, info.group(b) or math.huge
      if ga ~= gb then return ga < gb end
      return byName(a, b)
    end
  end
  table.sort(out, cmp)
  return out
end

-- Sorts the entries of `order` that `inPocket(id)` takes, in place, at the
-- places they had.  Returns how many places changed.
function Sort.sortOrder(order, inPocket, mode, info)
  local at, ids = {}, {}
  for i, id in ipairs(order) do
    if inPocket(id) then
      at[#at + 1] = i
      ids[#ids + 1] = id
    end
  end
  local sorted = Sort.sorted(ids, mode, info)
  local moved = 0
  for k, i in ipairs(at) do
    if order[i] ~= sorted[k] then moved = moved + 1 end
    order[i] = sorted[k]
  end
  return moved
end

-- Every item a species evolves with (EVOLVE_ITEM, and EVOLVE_TRADE's held
-- item), from `pokemon` (data.pokemon).
function Sort.evolutionItems(pokemon)
  local out = {}
  for _, def in pairs(pokemon or {}) do
    for _, row in ipairs(type(def) == "table" and def.evolutions or {}) do
      if row.item and (row.method == "EVOLVE_ITEM" or row.method == "EVOLVE_TRADE") then
        out[row.item] = true
      end
    end
  end
  return out
end

local evolution  -- made once, from the first bag's data

-- Sorts `menu`'s open pocket by `label` (NAME, QTY, TYPE).  Returns how
-- many places changed.
function Sort.sortPack(menu, label, Bag)
  local mode = Sort.MODE[label]
  local save = menu.save
  if not (mode and save) then return 0 end
  local pocket = menu:pocket().id
  if mode == "type" and pocket ~= "ITEM" then mode = "name" end
  local items = menu.items or {}
  if not evolution then
    local data = menu.game and menu.game.data
    evolution = Sort.evolutionItems(data and data.pokemon)
  end
  local inventory = save.inventory or {}
  local order = Bag.order(save, menu.bagData)
  local moved = Sort.sortOrder(order, function(id)
    return (tonumber(inventory[id]) or 0) > 0 and menu:pocketOf(id) == pocket
  end, mode, {
    name = function(id) local def = items[id] return def and def.name or id end,
    count = function(id) return tonumber(inventory[id]) or 0 end,
    group = function(id) return evolution[id] and 1 or 2 end,
  })
  menu:rebuild()
  menu.index, menu.scroll = 1, 0
  if menu.ensureVisible then menu:ensureVisible() end
  menu:storeCursor()
  return moved
end

-- How many sorts have been made (the driver's count).
Sort.done = 0

-- opts: gleaming() (BAG GLEAMING now), toggle() (the view), Bag.
function Sort.install(Patch, PackMenu, opts)
  local TAG = "gleaming_menus.sort"
  Patch.wrap(PackMenu, "update", TAG, function(original, self, ...)
    local input = self.game and self.game.input
    if input and input:wasPressed("start") and not (self.staleRows or self.qtyState or self.switching
        or self.message or self.confirm or self.submenu or self.tutorial or self.repeatSfx) then
      local rows = Sort.rowsFor(self:pocket().id, opts.gleaming(), self)
      if rows then
        if self.playSfx then self:playSfx("Sfx_ReadText2") end
        self:storeCursor()
        self.submenu = { rows = rows, index = 1, gleamingSort = true }
      end
      return
    end
    return original(self, ...)
  end)
  Patch.wrap(PackMenu, "submenuLabel", TAG, function(original, self, id, ...)
    if self.submenu and self.submenu.gleamingSort and id ~= Sort.QUIT then return id end
    return original(self, id, ...)
  end)
  Patch.wrap(PackMenu, "chooseSubmenu", TAG, function(original, self, ...)
    local menu = self.submenu
    if not (menu and menu.gleamingSort) then return original(self, ...) end
    local label = menu.rows[menu.index]
    self:closeSubmenu()
    local extra
    for _, row in ipairs(Sort.extra) do
      if row.label == label and row.pocket == self:pocket().id then extra = row end
    end
    if extra then
      pcall(extra.choose, self)
    elseif label == Sort.VIEW then
      opts.toggle()
      if self.ensureVisible then self:ensureVisible() end
      self:storeCursor()
    elseif label ~= Sort.QUIT then
      Sort.sortPack(self, label, opts.Bag)
      Sort.done = Sort.done + 1
    end
  end)
end

return Sort
