-- The new TMs (docs/dev/moveset-plan.md, PR 12): TM51 to TM105 as items of
-- the game, and who learns every TM, HM and tutor move (src/Machines.lua).
--
--   * Items: `TM_<MOVE>` in the `items` registry, in the TM/HM pocket,
--     teaching the move.  Their attributes (menus, toss, select) are copied
--     from one of Crystal's own TMs in the player's data, so they behave as
--     Crystal's do: A in the pack opens the party to teach, and a TM is used
--     up.  No `tmNumber`: gen1recomp's save converter maps TM numbers 51 to
--     57 to the HMs.
--   * The pack (engine seams, permission engine_internals): the TM/HM
--     pocket holds 57 different items in gen1recomp (Crystal's 50 TMs and 7
--     HMs), so Bag.capacity gives it room for these too; the pocket sorts by
--     TM number and these come after TM50 and before HM01; a row of TM100 or
--     more moves its cursor and move name one tile right, so the three
--     digits have room.
--   * Who learns them: MOVESETS writes each species' `tmhm` list (what the
--     pack's teaching and the party's ABLE read) when the game is ready and
--     when the option changes.  The five new tutor moves (Machines.TUTORS)
--     go in the same list: the tutor's screen reads it too.
local TmItems = {}

TmItems.GLEAMING, TmItems.CRYSTAL = "GLEAMING", "CRYSTAL"

-- Crystal's TM the new ones copy their attributes from.
TmItems.TEMPLATE = "TM_DYNAMICPUNCH"

-- The fields a TM's item carries of its own; the rest come from the template.
local OWN = { id = true, name = true, index = true, tmNumber = true, tmLabel = true,
  teaches = true, price = true, description = true }

function TmItems.itemId(move) return "TM_" .. move end

-- TM number of each new TM item, by item id.
function TmItems.numbers(Machines)
  local out = {}
  for i, move in ipairs(Machines.NEW) do out[TmItems.itemId(move)] = Machines.FIRST + i - 1 end
  return out
end

-- Price by how strong the move is: a status move or one of 60 power or
-- less 2000, up to 80 3000, up to 95 4000, more 5500 (Crystal's TMs cost
-- 1000 to 5500).
function TmItems.price(move)
  local power = move and tonumber(move.power) or 0
  if power <= 60 then return 2000 end
  if power <= 80 then return 3000 end
  if power <= 95 then return 4000 end
  return 5500
end

-- The item record of TM<number> teaching `moveId`.
function TmItems.record(moveId, number, template, moveDef)
  local out = {}
  for k, v in pairs(template or {}) do
    if not OWN[k] then out[k] = v end
  end
  out.id = TmItems.itemId(moveId)
  out.name = ("TM%02d"):format(number)
  out.tmLabel = out.name
  out.pocket = "TM_HM"
  out.teaches = moveId
  out.price = TmItems.price(moveDef)
  if out.canToss == nil then out.canToss = true end
  if out.canSelect == nil then out.canSelect = true end
  out.fieldMenu = out.fieldMenu or "ITEMMENU_PARTY"
  out.battleMenu = out.battleMenu or "ITEMMENU_NOUSE"
  return out
end

function TmItems.register(content, Machines)
  local template = content.items:get(TmItems.TEMPLATE)
  for i, move in ipairs(Machines.NEW) do
    local number = Machines.FIRST + i - 1
    content.items:register(TmItems.itemId(move),
      TmItems.record(move, number, template, content.moves:get(move)))
  end
end

-- The pack's seams.
function TmItems.installPack(Patch, Bag, PackMenu, Chrome, Machines)
  local numbers = TmItems.numbers(Machines)
  local extra = #Machines.NEW
  Patch.wrap(Bag, "capacity", "gleaming_moveset.tm_capacity", function(original, data, pocket, ...)
    local cap = original(data, pocket, ...)
    if pocket == "TM_HM" and type(cap) == "number" then return cap + extra end
    return cap
  end)
  -- Between Crystal's TM50 (50) and HM01 (51).
  Patch.wrap(PackMenu, "tmhmKey", "gleaming_moveset.tm_order", function(original, self, itemId, ...)
    local n = numbers[itemId]
    if n then return 50 + (n - 50) / 1000 end
    return original(self, itemId, ...)
  end)
  -- engine/items/tmhm.asm prints two digits, the cursor and the move's name
  -- right after them; a three-digit row moves its cursor and name a tile.
  Patch.wrap(PackMenu, "drawList", "gleaming_moveset.tm_wide_rows", function(original, self, listX, listY, ...)
    local wide, any = {}, false
    for _, row in ipairs(self.rows or {}) do
      if row.tmhmLabel and #row.tmhmLabel >= 3 then any = true break end
    end
    if not any then return original(self, listX, listY, ...) end
    for row = 1, 5 do
      local entry = self.rows[row + (self.scroll or 0)]
      if entry and entry.tmhmLabel and #entry.tmhmLabel >= 3 then wide[listY + (row - 1) * 2] = true end
    end
    local print_, own = Chrome.printThrough, rawget(self, "cursorAt")
    local cursorAt = self.cursorAt
    Chrome.printThrough = function(text, x, y, ...)
      if wide[y] and x == listX then x = x + 1 end
      return print_(text, x, y, ...)
    end
    -- The cursor keeps the colours of its usual tile.
    self.cursorAt = function(menu, x, y, hollow, ...)
      if wide[y] and x == listX - 1 then
        local palette = menu.gfx and menu.gfx:available() and menu.gfx:colorsAt(x, y)
        if palette then return Chrome.cursorThrough(x + 1, y, palette, false, hollow) end
        x = x + 1
      end
      return cursorAt(menu, x, y, hollow, ...)
    end
    local ok, err = pcall(original, self, listX, listY, ...)
    Chrome.printThrough = print_
    rawset(self, "cursorAt", own)
    if not ok then error(err, 0) end
  end)
end

local function words(s)
  local out = {}
  for w in (s or ""):gmatch("%S+") do out[#out + 1] = w end
  return out
end

-- species -> { move, ... } for `moves` (in that order), from Machines.WHO.
local function bySpecies(Machines, moves)
  local out = {}
  for _, move in ipairs(moves) do
    for _, species in ipairs(words(Machines.WHO[move])) do
      local list = out[species]
      if not list then list = {} out[species] = list end
      list[#list + 1] = move
    end
  end
  return out
end

-- A switcher over the game's data: Crystal's `tmhm` of every species is
-- kept the first time, so CRYSTAL puts it back.
function TmItems.new(data, Machines)
  local self = { crystal = {}, mode = nil }
  local all = {}
  for _, m in ipairs(Machines.CRYSTAL) do all[#all + 1] = m end
  local new = {}
  for _, m in ipairs(Machines.NEW) do new[#new + 1] = m end
  for _, m in ipairs(Machines.TUTORS or {}) do new[#new + 1] = m end
  for _, m in ipairs(new) do all[#all + 1] = m end
  local gleaming = bySpecies(Machines, all)
  local newOnly = bySpecies(Machines, new)

  function self.apply(mode)
    local pokemon = data and data.pokemon
    if type(pokemon) ~= "table" then return false end
    for species, def in pairs(pokemon) do
      if type(def) == "table" and type(def.tmhm) == "table" and species ~= "EGG" then
        if self.crystal[species] == nil then
          local copy = {}
          for i, m in ipairs(def.tmhm) do copy[i] = m end
          self.crystal[species] = copy
        end
        local list = {}
        if mode == TmItems.CRYSTAL then
          local seen = {}
          for _, m in ipairs(self.crystal[species]) do
            if not seen[m] then seen[m] = true list[#list + 1] = m end
          end
          for _, m in ipairs(newOnly[species] or {}) do
            if not seen[m] then seen[m] = true list[#list + 1] = m end
          end
        else
          for i, m in ipairs(gleaming[species] or {}) do list[i] = m end
        end
        def.tmhm = list
      end
    end
    self.mode = mode
    return true
  end

  return self
end

return TmItems
