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
-- STATUS/; the blue page's colours say what it does.
--
-- The blue page (bluePlacements, the stats) prints the value of the stat
-- the nature raises in red and the one it lowers in blue, Gleaming
-- Crystal's colours: the Game Boy Color gives every tile its own palette,
-- so the value's three tiles get the page's palette with a red or blue ink
-- (`drawPlacements`).  The left of that page, rows 15-16, is Gleaming EVs'
-- (the EV total) and Gleaming IVs' (Hidden Power), so the name is not put
-- there.  No colour while Gleaming EVs' or Gleaming IVs' view (SELECT) is
-- on: those put six rows of their own in the right column.
--
-- No public hook reaches the pages' lists, so `pinkPlacements`,
-- `bluePlacements` and `drawPlacements` are wrapped (permission
-- engine_internals).  The lists are plain { text, x, y } lists built
-- before anything is drawn, so the wraps only add to them (or mark an
-- entry with `natureInk`).  An Egg has neither page; a Pokemon without a
-- nature (an enemy's) gets nothing.
local Summary = {}

Summary.TAG = "gleaming_natures.summary"
Summary.NAME_X, Summary.NAME_ROW = 11, 15
-- Crystal's values sit at columns 17-19.
Summary.VALUE_COLUMN = 17
-- The inks: the raised stat red, the lowered one blue (darker than
-- Gleaming's on purpose, to read on the page's light blue).
Summary.INK = { up = { 224, 56, 40 }, down = { 32, 80, 216 } }

-- The value rows of Crystal's five stats (PrintTempMonStats: the first at
-- row 9, then two rows apart), in its order.
Summary.VALUE_ROW = { attack = 9, defense = 11, specialAttack = 13, specialDefense = 15, speed = 17 }

-- What the pink page gains for a nature: { text, x, y } entries.
function Summary.pinkEntries(name)
  if not name then return {} end
  return { { text = name:upper(), x = Summary.NAME_X, y = Summary.NAME_ROW } }
end

-- Marks the values of the stats a nature moves in a blue page's list:
-- `natureInk` "up" or "down".  Returns the list.
function Summary.markBlue(list, up, down)
  local rows = {}
  if up and Summary.VALUE_ROW[up] then rows[Summary.VALUE_ROW[up]] = "up" end
  if down and Summary.VALUE_ROW[down] then rows[Summary.VALUE_ROW[down]] = "down" end
  for _, entry in ipairs(list) do
    if entry.x == Summary.VALUE_COLUMN and rows[entry.y] then entry.natureInk = rows[entry.y] end
  end
  return list
end

-- A page palette (four colours, the ink last) with the ink swapped.
function Summary.inked(palette, which)
  local out = {}
  for i, c in ipairs(palette) do out[i] = c end
  out[#out] = Summary.INK[which]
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
    return Summary.markBlue(out, effect(name))
  end)
  -- The marked values: the rest as it was, then each through the page's
  -- palette with its ink.  Without a palette (no colour) as they were.
  local draw = Patch.wrap(SummaryMenu, "drawPlacements", Summary.TAG, function(original, self, list, palette, ...)
    if type(palette) ~= "table" or #palette < 4 then return original(self, list, palette, ...) end
    local marked
    for _, entry in ipairs(list or {}) do
      if entry.natureInk then marked = true break end
    end
    if not marked then return original(self, list, palette, ...) end
    local rest = {}
    for _, entry in ipairs(list) do
      if not entry.natureInk then rest[#rest + 1] = entry end
    end
    original(self, rest, palette, ...)
    for _, entry in ipairs(list) do
      if entry.natureInk then original(self, { entry }, Summary.inked(palette, entry.natureInk), ...) end
    end
  end)
  return pink or blue or draw
end

return Summary
