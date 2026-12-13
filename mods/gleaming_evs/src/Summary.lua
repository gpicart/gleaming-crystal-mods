-- The stats screen with EVs (src/ui/gen2/SummaryMenu.lua).  Crystal's blue
-- page keeps its five stats and gets the EV total under OT:
--
--   rows 15-16, columns 0-9:  EVs / 310/510
--
-- and SELECT on the blue page swaps the five stats for the six EVs, one a
-- row, under the title "EVs"; SELECT again swaps them back (with Gleaming
-- IVs installed, SELECT goes on to its IV view first: that mod's
-- src/Summary.lua).  The view stays while the screen is
-- open (up and down to the next Pokemon keep it), and an egg shows nothing.
--
-- No public hook reaches the stats screen, so `bluePlacements` and `update`
-- are wrapped (permission engine_internals).  Vanilla leaves SELECT unused
-- on the blue page; the green page's SELECT (the move detail) is untouched.
local Summary = {}

Summary.LABEL = "EVs"
-- Five letters at most: the value sits at columns 17-19, as Crystal's.
Summary.NAMES = {
  hp = "HP", attack = "ATK", defense = "DEF",
  specialAttack = "SPATK", specialDefense = "SPDEF", speed = "SPEED",
}
-- The order of the blue page: HP, then Crystal's own (ATTACK, DEFENSE,
-- SPCL.ATK, SPCL.DEF, SPEED).
Summary.ROWS = { "hp", "attack", "defense", "specialAttack", "specialDefense", "speed" }
Summary.TITLE_ROW = 8   -- the EV view's title
Summary.FIRST_ROW = 9   -- six rows, 9-14
Summary.TOTAL_ROW = 15  -- the label; the number one row below

local function isEgg(mon) return type(mon) == "table" and mon.isEgg == true end

local function pad(value, width)
  local s = tostring(value)
  return string.rep(" ", width - #s) .. s
end

-- The six EVs a Pokemon shows: its own, or what its Crystal stat experience
-- becomes (only read: the save converts it).
function Summary.evsOf(Evs, mon)
  local statExp = mon and mon.statExp
  if Evs.isEvs(statExp) then return Evs.copy(statExp) end
  if Evs.isStatExp(statExp) then return Evs.fromStatExp(statExp) end
  return Evs.zero()
end

-- The blue page's placements with the total, and in the EV view the six EVs
-- in place of the five stats (columns 11-19, rows 8-17).
function Summary.place(Evs, menu, out)
  local mon = menu.mon
  if isEgg(mon) or type(mon) ~= "table" then return out end
  local evs = Summary.evsOf(Evs, mon)
  local list = {}
  for _, entry in ipairs(out) do
    if not (menu.gleamingEvsView and entry.x >= 11 and entry.y >= 8) then list[#list + 1] = entry end
  end
  list[#list + 1] = { text = Summary.LABEL, x = 0, y = Summary.TOTAL_ROW }
  list[#list + 1] = { text = ("%d/%d"):format(Evs.total(evs), Evs.TOTAL), x = 2, y = Summary.TOTAL_ROW + 1 }
  if menu.gleamingEvsView then
    list[#list + 1] = { text = Summary.LABEL, x = 11, y = Summary.TITLE_ROW }
    for i, key in ipairs(Summary.ROWS) do
      local y = Summary.FIRST_ROW + i - 1
      list[#list + 1] = { text = Summary.NAMES[key], x = 11, y = y }
      list[#list + 1] = { text = pad(evs[key] or 0, 3), x = 17, y = y }
    end
  end
  return list
end

-- `has()` answers Gleaming Unlocks' `has` or nil (everything open):
-- without its STAT SCOPE, SELECT shows nothing more.
function Summary.install(Patch, SummaryMenu, Evs, has)
  local placed = Patch.wrap(SummaryMenu, "bluePlacements", "gleaming_evs.summary", function(original, self, ...)
    return Summary.place(Evs, self, original(self, ...))
  end)
  local pressed = Patch.wrap(SummaryMenu, "update", "gleaming_evs.summary", function(original, self, dt, ...)
    local input = self.game and self.game.input
    if input and not self.moveDetail and self.page == SummaryMenu.BLUE_PAGE
      and not isEgg(self.mon) and input:wasPressed("select") then
      local gate = has and has()
      if gate and not gate("STAT_SCOPE") then return original(self, dt, ...) end
      self.gleamingEvsView = not self.gleamingEvsView
      return
    end
    return original(self, dt, ...)
  end)
  return placed or pressed
end

return Summary
