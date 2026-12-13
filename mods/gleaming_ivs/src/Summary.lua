-- The stats screen with IVs (src/ui/gen2/SummaryMenu.lua, docs/dev/ivs-plan.md
-- pull request 6).  SELECT on Crystal's blue page swaps the five stats for
-- the six IVs, under the title "IVs", and puts Hidden Power's type under OT:
--
--   rows 8-14, columns 11-19:  IVs / HP 31 ... SPEED 31
--   rows 15-16, columns 0-9:   H.POWER / DARK
--
-- With Gleaming EVs installed SELECT goes round three views: the stats, the
-- six EVs (that mod's), the six IVs, and back to the stats.  Without it, the
-- stats and the IVs.  The view stays while the screen is open (up and down
-- to the next Pokemon keep it), and an egg shows nothing.
--
-- No public hook reaches the stats screen, so `bluePlacements` and `update`
-- are wrapped (permission engine_internals), at game.ready: every mod has
-- loaded then, so these wraps sit OUTSIDE Gleaming EVs' (put on when that
-- mod loads) and see SELECT first.  The two views are two flags on the menu,
-- `gleamingEvsView` (Gleaming EVs') and `gleamingIvsView` (this one's), and
-- at most one is on.
local Summary = {}

Summary.TAG = "gleaming_ivs.summary"
Summary.LABEL = "IVs"
Summary.POWER_LABEL = "H.POWER"
Summary.UNKNOWN = "???"
-- Five letters at most: the value sits at columns 18-19.
Summary.NAMES = {
  hp = "HP", attack = "ATK", defense = "DEF",
  specialAttack = "SPATK", specialDefense = "SPDEF", speed = "SPEED",
}
-- The order of the blue page: HP, then Crystal's own (ATTACK, DEFENSE,
-- SPCL.ATK, SPCL.DEF, SPEED).
Summary.ROWS = { "hp", "attack", "defense", "specialAttack", "specialDefense", "speed" }
Summary.TITLE_ROW = 8
Summary.FIRST_ROW = 9   -- six rows, 9-14
Summary.POWER_ROW = 15  -- the label; the type one row below

local function isEgg(mon) return type(mon) == "table" and mon.isEgg == true end

local function pad(value, width)
  local s = tostring(value)
  return string.rep(" ", width - #s) .. s
end

-- The six IVs a Pokemon shows: its own, or what its Crystal DVs become
-- (only read: the save converts them).
function Summary.ivsOf(Ivs, mon)
  local dvs = type(mon) == "table" and mon.dvs or nil
  if Ivs.isIvs(dvs) then return Ivs.unpack(dvs) end
  if type(dvs) == "table" then return Ivs.fromDvs(dvs) end
  return Ivs.zero()
end

-- The blue page's placements in the IV view: the right column's stats (or
-- Gleaming EVs' rows) and whatever sits under OT (Gleaming EVs' total) give
-- way to the six IVs and Hidden Power.  `hiddenPower(mon)` answers Hidden
-- Power's type id as the battle works it out (src/HiddenPower.lua's rule
-- through Battle:hiddenPower), `typeName(id)` a type's name as the game
-- prints it.  Anything else is left as it was.
function Summary.place(Ivs, menu, out, typeName, hiddenPower, has)
  local mon = menu.mon
  if not menu.gleamingIvsView or isEgg(mon) or type(mon) ~= "table" then return out end
  local ivs = Summary.ivsOf(Ivs, mon)
  local list = {}
  for _, entry in ipairs(out) do
    local right = entry.x >= 11 and entry.y >= Summary.TITLE_ROW
    local underOt = entry.x < 11 and entry.y >= Summary.POWER_ROW
    if not (right or underOt) then list[#list + 1] = entry end
  end
  list[#list + 1] = { text = Summary.LABEL, x = 11, y = Summary.TITLE_ROW }
  for i, key in ipairs(Summary.ROWS) do
    local y = Summary.FIRST_ROW + i - 1
    list[#list + 1] = { text = Summary.NAMES[key], x = 11, y = y }
    list[#list + 1] = { text = pad(ivs[key] or 0, 3), x = 17, y = y }
  end
  local id = hiddenPower and hiddenPower(mon)
  if id then
    list[#list + 1] = { text = Summary.POWER_LABEL, x = 0, y = Summary.POWER_ROW }
    -- Gleaming Unlocks' TYPE PRISM keeps the type back.
    local shown = (has and not has("TYPE_PRISM")) and Summary.UNKNOWN or ((typeName and typeName(id)) or id)
    list[#list + 1] = { text = shown, x = 2, y = Summary.POWER_ROW + 1 }
  end
  return list
end

-- SELECT on the blue page: the next view.  `evs` is true when Gleaming EVs
-- is installed.  Answers true when the press is taken here, false when it is
-- left to Gleaming EVs (stats -> its EV view).
function Summary.select(menu, evs)
  if menu.gleamingIvsView then
    menu.gleamingIvsView, menu.gleamingEvsView = false, false
    return true
  end
  if evs and not menu.gleamingEvsView then return false end
  menu.gleamingEvsView, menu.gleamingIvsView = false, true
  return true
end

-- `evs()` answers whether Gleaming EVs is installed; `typeName(id, data)`
-- a type's printed name; `hiddenPower(mon)` Hidden Power's type id;
-- `has(id)` Gleaming Unlocks' answer (nil: everything open): without its
-- STAT SCOPE, SELECT shows nothing more.
function Summary.install(Patch, SummaryMenu, Ivs, evs, typeName, hiddenPower, has)
  local placed = Patch.wrap(SummaryMenu, "bluePlacements", Summary.TAG, function(original, self, ...)
    local data = self.game and self.game.data
    return Summary.place(Ivs, self, original(self, ...), function(id) return typeName(id, data) end,
      hiddenPower, has and has())
  end)
  local pressed = Patch.wrap(SummaryMenu, "update", Summary.TAG, function(original, self, dt, ...)
    local input = self.game and self.game.input
    if input and not self.moveDetail and self.page == SummaryMenu.BLUE_PAGE
      and not isEgg(self.mon) and input:wasPressed("select") then
      local gate = has and has()
      if gate and not gate("STAT_SCOPE") then return original(self, dt, ...) end
      if Summary.select(self, evs()) then return end
    end
    return original(self, dt, ...)
  end)
  return placed or pressed
end

return Summary
