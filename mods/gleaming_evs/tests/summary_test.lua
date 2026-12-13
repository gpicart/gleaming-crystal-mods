-- Gleaming EVs, PR 4 (docs/dev/evs-plan.md): the stats screen.  The blue
-- page's placements and SELECT, on a stand-in menu (the real page reads
-- Crystal's strings from the ROM; the real screen is the driver's,
-- tests/drivers/summary.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Evs = require("mods.gleaming_evs.src.Evs")
local Patch = require("mods.gleaming_evs.src.Patch")
local Summary = require("mods.gleaming_evs.src.Summary")

local function at(list, x, y)
  for _, e in ipairs(list) do if e.x == x and e.y == y then return e.text end end
end

-- What Crystal's blue page places: ID and OT on the left, five stats right.
local function crystalPage()
  local out = { { text = "ID", x = 0, y = 9 }, { text = "OT/", x = 0, y = 12 } }
  for i, label in ipairs({ "ATTACK", "DEFENSE", "SPCL.ATK", "SPCL.DEF", "SPEED" }) do
    out[#out + 1] = { text = label, x = 11, y = 8 + (i - 1) * 2 }
    out[#out + 1] = { text = " 99", x = 17, y = 9 + (i - 1) * 2 }
  end
  return out
end

local trained = { statExp = { hp = 6, attack = 0, defense = 0, speed = 252, specialAttack = 252, specialDefense = 0 } }

do
  local page = Summary.place(Evs, { mon = trained }, crystalPage())
  T.eq(at(page, 0, 15), "EVs", "the label under OT")
  T.eq(at(page, 2, 16), "510/510", "the total")
  T.eq(at(page, 11, 8), "ATTACK", "the stats stay")
  T.eq(at(page, 0, 12), "OT/", "OT stays")
  for _, e in ipairs(page) do
    T.check(e.x + #e.text <= (e.x < 10 and 10 or 20), "inside its column: " .. e.text)
  end
end

do
  local page = Summary.place(Evs, { mon = trained, gleamingEvsView = true }, crystalPage())
  T.eq(at(page, 11, 8), "EVs", "EV view: the stats go, the title in their place")
  T.eq(at(page, 17, 9), "  6", "EV view: HP's 6 at the stats' column")
  local names = {}
  for i = 9, 14 do names[#names + 1] = at(page, 11, i) .. "=" .. at(page, 17, i) end
  T.eq(table.concat(names, " "), "HP=  6 ATK=  0 DEF=  0 SPATK=252 SPDEF=  0 SPEED=252", "EV view: six rows")
  T.eq(at(page, 2, 16), "510/510", "EV view: the total stays")
  for _, e in ipairs(page) do
    if e.x >= 11 then T.check(e.x + #e.text <= 20, "EV view inside the column: " .. e.text) end
  end
end

do
  local crystal = { statExp = { hp = 3600, attack = 400, defense = 0, speed = 8100, special = 12100 } }
  local page = Summary.place(Evs, { mon = crystal, gleamingEvsView = true }, crystalPage())
  T.eq(at(page, 2, 16), "390/510", "Crystal's stat experience is shown as what it converts to")
  T.eq(at(page, 17, 12), "110", "its Special to Special Attack")
  T.check(crystal.statExp.special == 12100, "and only read: the save converts it")
  T.eq(at(Summary.place(Evs, { mon = {} }, crystalPage()), 2, 16), "0/510", "no table: 0")
  local egg = Summary.place(Evs, { mon = { isEgg = true } }, crystalPage())
  T.eq(at(egg, 0, 15), nil, "an egg: nothing")
end

-- SELECT on a stand-in SummaryMenu.
do
  local calls = 0
  local Menu = { BLUE_PAGE = 3, GREEN_PAGE = 2 }
  function Menu.bluePlacements() return crystalPage() end
  function Menu.update(self)
    calls = calls + 1
    if self.game.input.pressed == "select" then self.moveDetail = true end
  end
  Summary.install(Patch, Menu, Evs)
  T.check(not Summary.install(Patch, Menu, Evs), "installed once only")
  local function menu(page, mon)
    return { page = page, mon = mon, game = { input = { pressed = nil,
      wasPressed = function(self, b) return self.pressed == b end } } }
  end
  local m = menu(3, trained)
  m.game.input.pressed = "select"
  Menu.update(m)
  T.check(m.gleamingEvsView == true and calls == 0, "SELECT on the blue page: EV view, the menu not told")
  T.eq(at(Menu.bluePlacements(m), 11, 9), "HP", "the wrapped page shows the EVs")
  Menu.update(m)
  T.check(not m.gleamingEvsView, "SELECT again: back to the stats")
  m.game.input.pressed = "a"
  Menu.update(m)
  T.eq(calls, 1, "other buttons reach the menu")
  local g = menu(2, trained)
  g.game.input.pressed = "select"
  Menu.update(g)
  T.check(not g.gleamingEvsView and g.moveDetail, "the green page's SELECT is the menu's")
  local e = menu(3, { isEgg = true })
  e.game.input.pressed = "select"
  Menu.update(e)
  T.check(not e.gleamingEvsView, "an egg: SELECT does nothing of ours")
end

T.finish("gleaming_evs summary")
