-- Gleaming Menus PR 7 (docs/dev/ui-plan.md): the debug menu's Menus tab.
-- Its rows, the sample bag (only items Crystal's data has), the view
-- switch.  The real menu is the driver's (tests/drivers/debug.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Debug = require("mods.gleaming_menus.src.Debug")

do
  local added = {}
  local Bag = { add = function(_, id, n) added[#added + 1] = id .. "x" .. n end }
  local data = { items = { POKE_BALL = {}, POTION = {}, TM_ICE_BEAM = {} } }
  T.eq(Debug.fill(Bag, {}, data), 3, "only the items the data has")
  T.eq(table.concat(added, ","), "POKE_BALLx5,POTIONx4,TM_ICE_BEAMx1", "with their counts")
  local page
  local view = "cards"
  Debug.register({ addPage = function(p) page = p return p end },
    { bagView = function() return view end,
      toggleBagView = function() view = view == "grid" and "cards" or "grid" end })
  T.eq(page.id .. "/" .. page.title, "gleaming_menus/Menus", "the Menus tab")
  local rows = page.rows({})
  local labels = {}
  for i, r in ipairs(rows) do labels[i] = r.label end
  T.eq(table.concat(labels, ","), "Sample bag,Bag,Bag view,Mart,TM Corner,Options,Save screen,Title menu", "its rows")
  local said
  rows[3].action({ say = function(t) said = t end })
  T.eq(view .. "/" .. said, "grid/The grid", "Bag view switches")
  rows[4].action({ game = {}, say = function(t) said = t end })
  T.eq(said, "No world", "Mart without a world says so")
end

T.finish("gleaming_menus debug")
