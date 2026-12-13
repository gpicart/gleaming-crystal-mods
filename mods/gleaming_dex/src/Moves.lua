-- The Moves tab's lists (docs/dev/dex-dexnav-box-plan.md, gleaming_dex
-- PR 4), read at draw time from the game's data, so Gleaming Moveset's
-- lists show when it is installed:
--
--   Moves.level(def, data, opts)  the level-up moves: { label "Lv12", move,
--                                 name, type, category, power }
--   Moves.machines(def, data, opts)  the TMs and HMs it learns (and the
--                                 tutor moves in the same list), by number:
--                                 { label "TM08" / "HM01" / "Tutor", ... }
--   Moves.page(rows, page, per)   one page of a list: rows, first, pages
--
-- opts.categoryOf(moveId, type) answers Gleaming Split's category when it is
-- on; otherwise the category is Crystal's, by the move's type.
--
-- Pure: tested without LOVE.
local here = (...):gsub("Moves$", "")
local Dex = require(here .. "Dex")

local Moves = {}

Moves.PER = 11

-- Crystal's rule: these types hit with the special stats.
Moves.SPECIAL = {
  FIRE = true, WATER = true, GRASS = true, ELECTRIC = true, PSYCHIC_TYPE = true, ICE = true, DRAGON = true,
  DARK = true,
}

function Moves.category(moveId, move, opts)
  if opts and opts.categoryOf then
    local c = opts.categoryOf(moveId, move.type)
    if c then return c end
  end
  if (tonumber(move.power) or 0) == 0 then return "status" end
  return Moves.SPECIAL[move.type or ""] and "special" or "physical"
end

local function row(label, moveId, data, opts, order)
  local move = data.moves and data.moves[moveId] or {}
  return {
    label = label, move = moveId, name = Dex.mixedCase(move.name or moveId), type = move.type,
    category = Moves.category(moveId, move, opts), power = tonumber(move.power) or 0, order = order,
  }
end

function Moves.level(def, data, opts)
  local out = {}
  for i, m in ipairs(def and def.levelMoves or {}) do
    out[#out + 1] = row("Lv" .. tostring(m.level or 1), m.move, data, opts, i)
  end
  return out
end

-- The level-up rows learned at `level` or below (a level of 0 or 1 is an
-- evolution's or a starting move), renumbered in order.
function Moves.upTo(rows, level)
  local out = {}
  for _, r in ipairs(rows) do
    local at = tonumber(tostring(r.label):match("^Lv(%d+)")) or 0
    if at <= level then out[#out + 1] = r end
  end
  return out
end

-- move -> { label, number } from the items that teach a move: "TM01" to
-- "TM105" (Gleaming Moveset's from TM51), "HM01" to "HM07".
local labelCache = setmetatable({}, { __mode = "k" })
function Moves.labels(data)
  local items = data and data.items
  if not items then return {} end
  local map = labelCache[items]
  if map then return map end
  map = {}
  for _, item in pairs(items) do
    if type(item) == "table" and item.teaches then
      local name = tostring(item.name or "")
      local kind, n = name:match("^([TH]M)(%d+)$")
      if kind then
        local number = tonumber(n) + (kind == "HM" and 1000 or 0)
        local old = map[item.teaches]
        if not old or number < old.number then map[item.teaches] = { label = name, number = number } end
      end
    end
  end
  labelCache[items] = map
  return map
end

function Moves.machines(def, data, opts)
  local labels = Moves.labels(data)
  local out, seen = {}, {}
  for _, moveId in ipairs(def and def.tmhm or {}) do
    if not seen[moveId] then
      seen[moveId] = true
      local l = labels[moveId]
      out[#out + 1] = row(l and l.label or "Tutor", moveId, data, opts, l and l.number or 5000 + #out)
    end
  end
  table.sort(out, function(a, b) return a.order < b.order end)
  return out
end

function Moves.page(rows, page, per)
  per = per or Moves.PER
  local pages = math.max(1, math.ceil(#rows / per))
  page = (tonumber(page) or 0) % pages
  local shown = {}
  for i = page * per + 1, math.min(#rows, (page + 1) * per) do shown[#shown + 1] = rows[i] end
  return shown, page * per + 1, pages, page
end

return Moves
