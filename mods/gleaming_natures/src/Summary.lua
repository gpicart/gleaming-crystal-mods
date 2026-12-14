-- The nature on Crystal's own summary, for the look gleaming_party leaves
-- to the game (SUMMARY CRYSTAL, or no gleaming_party at all).
-- gleaming_party's Gleaming look shows the nature itself, through this
-- mod's exports.
--
-- The pink page (SummaryMenu:pinkPlacements) is Crystal's "about the
-- Pokemon" page: HP, STATUS/, TYPE/ down the left, EXP POINTS and LEVEL UP
-- down the right, rows 9 to 14, and the EXP bar on row 16.  Row 15 on the
-- right is the one free row: the nature's name goes there, column 11,
-- under LEVEL UP's "TO".  There is no room for a "NATURE/" title above it
-- (row 14 is LEVEL UP's), so the name stands alone, as "OK" stands under
-- STATUS/; the blue page's arrows say what it does.
--
-- The blue page (bluePlacements, the stats) gets a mark in the free column
-- 16, just before the value: ▲ by the stat the nature raises, ▼ by the one
-- it lowers.  The left of that page, rows 15-16, is Gleaming EVs' (the EV
-- total) and Gleaming IVs' (Hidden Power), so the name is not put there.
-- Crystal's font has ▼ but its ▲ tile is the HP bar's while the stats
-- screen is open, so ▲ is the ▼ tile drawn upside down (`drawPlacements`).
-- No mark while Gleaming EVs' or Gleaming IVs' view (SELECT) is on: those
-- put six rows of their own in the right column.
--
-- No public hook reaches the pages' lists, so `pinkPlacements`,
-- `bluePlacements` and `drawPlacements` are wrapped (permission
-- engine_internals).  The lists are plain { text, x, y } lists built
-- before anything is drawn, so the wraps only add to them.  An Egg has
-- neither page; a Pokemon without a nature (an enemy's) gets nothing.
local Summary = {}

Summary.TAG = "gleaming_natures.summary"
Summary.NAME_X, Summary.NAME_ROW = 11, 15
Summary.MARK_COLUMN = 16
-- The one arrow tile; `flip` draws it upside down for the raised stat.
Summary.ARROW = "▼"

-- The value rows of Crystal's five stats (PrintTempMonStats: the first at
-- row 9, then two rows apart), in its order.
Summary.VALUE_ROW = { attack = 9, defense = 11, specialAttack = 13, specialDefense = 15, speed = 17 }

-- What the pink page gains for a nature: { text, x, y } entries.
function Summary.pinkEntries(name)
  if not name then return {} end
  return { { text = name:upper(), x = Summary.NAME_X, y = Summary.NAME_ROW } }
end

-- What the blue page gains: the two marks (none for a neutral nature).
function Summary.blueEntries(up, down)
  local out = {}
  if up and Summary.VALUE_ROW[up] then
    out[#out + 1] = { text = Summary.ARROW, x = Summary.MARK_COLUMN, y = Summary.VALUE_ROW[up], flip = true }
  end
  if down and Summary.VALUE_ROW[down] then
    out[#out + 1] = { text = Summary.ARROW, x = Summary.MARK_COLUMN, y = Summary.VALUE_ROW[down] }
  end
  return out
end

local function append(out, list)
  for _, entry in ipairs(list) do out[#out + 1] = entry end
  return out
end

-- `natureOf(mon, data)` answers the nature's name or nil (the exports'
-- `get`); `effect(name)` the stats it raises and lowers.
function Summary.install(Patch, SummaryMenu, natureOf, effect)
  local function nature(menu)
    local mon = menu.mon
    if type(mon) ~= "table" or mon.isEgg then return nil end
    local ok, name = pcall(natureOf, mon, menu.game and menu.game.data)
    return ok and name or nil
  end
  local pink = Patch.wrap(SummaryMenu, "pinkPlacements", Summary.TAG, function(original, self, ...)
    local out = original(self, ...)
    if type(out) ~= "table" then return out end
    return append(out, Summary.pinkEntries(nature(self)))
  end)
  local blue = Patch.wrap(SummaryMenu, "bluePlacements", Summary.TAG, function(original, self, ...)
    local out = original(self, ...)
    if type(out) ~= "table" or self.gleamingEvsView or self.gleamingIvsView then return out end
    local name = nature(self)
    if not name then return out end
    return append(out, Summary.blueEntries(effect(name)))
  end)
  -- The flipped arrow: the rest as it was, then each flipped entry drawn
  -- through the same call inside a mirror about its own cell's middle.
  local draw = Patch.wrap(SummaryMenu, "drawPlacements", Summary.TAG, function(original, self, list, ...)
    local flipped
    for _, entry in ipairs(list or {}) do
      if entry.flip then flipped = true break end
    end
    if not flipped then return original(self, list, ...) end
    local rest, flips = {}, {}
    for _, entry in ipairs(list) do
      if entry.flip then flips[#flips + 1] = entry else rest[#rest + 1] = entry end
    end
    original(self, rest, ...)
    local G = love.graphics
    for _, entry in ipairs(flips) do
      G.push()
      G.translate(0, entry.y * 16 + 8)
      G.scale(1, -1)
      original(self, { entry }, ...)
      G.pop()
    end
  end)
  return pink or blue or draw
end

return Summary
