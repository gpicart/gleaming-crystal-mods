-- Gleaming IVs, PR 6 (docs/dev/ivs-plan.md): the stats screen.  The blue
-- page's placements and SELECT, on a stand-in menu (the real page reads
-- Crystal's strings from the ROM; the real screen is the driver's,
-- tests/drivers/summary.lua), alone and with a stand-in of Gleaming EVs'
-- own SELECT inside it.  And Hidden Power's modern type.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Ivs = require("mods.gleaming_ivs.src.Ivs")
local Patch = require("mods.gleaming_ivs.src.Patch")
local Summary = require("mods.gleaming_ivs.src.Summary")

local function at(list, x, y)
  for _, e in ipairs(list) do if e.x == x and e.y == y then return e.text end end
end

-- What Crystal's blue page places, and Gleaming EVs' total under OT.
local function crystalPage()
  local out = { { text = "ID", x = 0, y = 9 }, { text = "OT/", x = 0, y = 12 },
    { text = "EVs", x = 0, y = 15 }, { text = "510/510", x = 2, y = 16 } }
  for i, label in ipairs({ "ATTACK", "DEFENSE", "SPCL.ATK", "SPCL.DEF", "SPEED" }) do
    out[#out + 1] = { text = label, x = 11, y = 8 + (i - 1) * 2 }
    out[#out + 1] = { text = " 99", x = 17, y = 9 + (i - 1) * 2 }
  end
  return out
end

local function name(id) return id == "PSYCHIC_TYPE" and "PSYCHIC" or id end

-- ------------------------------------------------------------ Hidden Power

do
  T.eq(Ivs.hiddenPowerType(Ivs.perfect()), "DARK", "six 31s: Dark")
  T.eq(Ivs.hiddenPowerType(Ivs.zero()), "FIGHTING", "six 0s: Fighting")
  local seen, count = {}, 0
  for n = 0, 63 do
    local ivs = {}
    for i, key in ipairs({ "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }) do
      ivs[key] = 30 + math.floor(n / 2 ^ (i - 1)) % 2
    end
    local t = Ivs.hiddenPowerType(ivs)
    if not seen[t] then seen[t], count = true, count + 1 end
  end
  T.eq(count, 16, "the sixteen types are all reachable")
  T.eq(Ivs.hiddenPowerType({ hp = 25, attack = 31, defense = 10, speed = 31, specialAttack = 30,
    specialDefense = 18 }), "POISON", "the mock-up's Pokemon: Poison")
end

-- ------------------------------------------------------------ the page

local mon = { dvs = Ivs.pack({ hp = 25, attack = 31, defense = 10, speed = 31, specialAttack = 30,
  specialDefense = 18 }) }

do
  local page = Summary.place(Ivs, { mon = mon }, crystalPage(), name)
  T.eq(at(page, 11, 8), "ATTACK", "not in the IV view: the page as it was")
  T.eq(at(page, 0, 15), "EVs", "not in the IV view: Gleaming EVs' total stays")
end

do
  local page = Summary.place(Ivs, { mon = mon, gleamingIvsView = true }, crystalPage(), name)
  T.eq(at(page, 11, 8), "IVs", "IV view: the title over the column")
  local rows = {}
  for y = 9, 14 do rows[#rows + 1] = at(page, 11, y) .. "=" .. at(page, 17, y) end
  T.eq(table.concat(rows, " "), "HP= 25 ATK= 31 DEF= 10 SPATK= 30 SPDEF= 18 SPEED= 31", "IV view: six rows")
  T.eq(at(page, 17, 15), nil, "IV view: no stat value left under the rows")
  T.eq(at(page, 0, 15) .. "/" .. at(page, 2, 16), "H.POWER/POISON", "IV view: Hidden Power under OT")
  T.eq(at(page, 0, 12), "OT/", "OT stays")
  for _, e in ipairs(page) do
    T.check(e.x + #e.text <= (e.x < 10 and 10 or 20), "inside its column: " .. e.text)
  end
  local psychic = { dvs = Ivs.pack({ hp = 31, attack = 31, defense = 30, speed = 30, specialAttack = 31,
    specialDefense = 31 }) }
  T.eq(Ivs.hiddenPowerType(Ivs.unpack(psychic.dvs)), "PSYCHIC_TYPE", "a Psychic one")
  T.eq(at(Summary.place(Ivs, { mon = psychic, gleamingIvsView = true }, crystalPage(), name), 2, 16), "PSYCHIC",
    "the type by its printed name")
end

do
  local crystal = { dvs = { attack = 15, defense = 10, speed = 7, special = 4, hp = 10 } }
  local page = Summary.place(Ivs, { mon = crystal, gleamingIvsView = true }, crystalPage(), name)
  T.eq(at(page, 17, 10), " 31", "Crystal's DVs shown as what they convert to (15 -> 31)")
  T.check(not Ivs.isIvs(crystal.dvs), "and only read: the save converts them")
  local egg = Summary.place(Ivs, { mon = { isEgg = true }, gleamingIvsView = true }, crystalPage(), name)
  T.eq(at(egg, 11, 8), "ATTACK", "an egg: nothing")
end

-- ------------------------------------------------------------ SELECT

local function menu(page, m)
  return { page = page, mon = m, game = { input = { pressed = nil,
    wasPressed = function(self, b) return self.pressed == b end } } }
end

-- Alone: stats <-> IVs.
do
  local calls = 0
  local Menu = { BLUE_PAGE = 3, GREEN_PAGE = 2 }
  function Menu.bluePlacements() return crystalPage() end
  function Menu.update(self)
    calls = calls + 1
    if self.game.input.pressed == "select" then self.moveDetail = true end
  end
  Summary.install(Patch, Menu, Ivs, function() return false end, name)
  T.check(not Summary.install(Patch, Menu, Ivs, function() return false end, name), "installed once only")
  local m = menu(3, mon)
  m.game.input.pressed = "select"
  Menu.update(m)
  T.check(m.gleamingIvsView == true and calls == 0, "alone: SELECT goes to the IVs, the menu not told")
  T.eq(at(Menu.bluePlacements(m), 11, 8), "IVs", "the wrapped page shows them")
  Menu.update(m)
  T.check(not m.gleamingIvsView and not m.gleamingEvsView, "SELECT again: back to the stats")
  m.game.input.pressed = "a"
  Menu.update(m)
  T.eq(calls, 1, "other buttons reach the menu")
  local g = menu(2, mon)
  g.game.input.pressed = "select"
  Menu.update(g)
  T.check(not g.gleamingIvsView and g.moveDetail, "the green page's SELECT is the menu's")
  local e = menu(3, { isEgg = true })
  e.game.input.pressed = "select"
  Menu.update(e)
  T.check(not e.gleamingIvsView, "an egg: SELECT does nothing of ours")
end

-- With Gleaming EVs' SELECT inside (as it is when that mod loads first and
-- this one wraps at game.ready): stats -> EVs -> IVs -> stats.
do
  local Menu = { BLUE_PAGE = 3 }
  function Menu.bluePlacements() return crystalPage() end
  function Menu.update() end
  -- Gleaming EVs' wrap, as its src/Summary.lua does it.
  local inner = Menu.update
  Menu.update = function(self, ...)
    if self.page == 3 and self.game.input:wasPressed("select") then
      self.gleamingEvsView = not self.gleamingEvsView
      return
    end
    return inner(self, ...)
  end
  Summary.install(Patch, Menu, Ivs, function() return true end, name)
  local m = menu(3, mon)
  m.game.input.pressed = "select"
  local seen = {}
  for _ = 1, 4 do
    Menu.update(m)
    seen[#seen + 1] = (m.gleamingEvsView and "evs" or "") .. (m.gleamingIvsView and "ivs" or "")
  end
  T.eq(table.concat(seen, ","), "evs,ivs,,evs", "with EVs: stats -> EVs -> IVs -> stats -> EVs")
end

T.finish("gleaming_ivs summary")
