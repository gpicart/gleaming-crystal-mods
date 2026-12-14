-- Gleaming Moments PR 9 (docs/dev/screens-rest-plan.md, decision 14): the
-- Hall of Fame's photo (the places, the caption), each Pokemon's card, the
-- viewer's keys, and the caption kept when a team is written.
--
-- The real screens are the driver's (tests/drivers/hall.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_moments.tests.FakeKit")
local Hall = require("mods.gleaming_moments.src.Hall")
local HallScreen = require("mods.gleaming_moments.src.HallScreen")
local Patch = require("mods.gleaming_moments.src.Patch")

local function find(list, key, value)
  for _, d in ipairs(list) do if d[key] == value then return d end end
  return nil
end

-- ------------------------------------------------------------ the photo

do
  for count = 1, 6 do
    local places = Hall.places(count)
    local mons, player = {}, 0
    for _, p in ipairs(places) do
      if p.player then player = player + 1 else mons[#mons + 1] = p.mon end
      T.check(p.x >= 0 and p.x + 56 <= 160, count .. ": every picture inside the frame's width")
    end
    T.eq(#mons, count, count .. ": every Pokemon has a place")
    T.eq(player, 1, count .. ": and the player")
    T.check(places[#places].player == true, count .. ": the player drawn last, in front")
  end
  T.eq(#Hall.places(0), 1, "no Pokemon: the player alone")

  T.eq(Hall.dateText({ year = 2026, month = 11, day = 26 }), "26 Nov 2026", "the day")
  T.eq(Hall.dateText(nil), nil, "no day")
  local cap = Hall.caption({ name = "KRIS", badges = 16, caught = 120, hours = 31, minutes = 7 },
    { year = 2026, month = 12, day = 14 })
  T.eq(cap.date.day, 14, "the caption keeps the day")

  local list = Hall.photo(kit, 3, cap)
  T.eq(find(list, "bar", "Hall of Fame").note, "No.3", "No.3 at the bar's right")
  T.check(find(list, "call", "photo") ~= nil, "the pictures")
  T.check(find(list, "text", "KRIS") ~= nil, "the name")
  T.check(find(list, "pill", "Champion") ~= nil, "Champion")
  T.check(find(list, "small", "Time 31:07") ~= nil, "the play time")
  T.check(find(list, "small", "14 Dec 2026") ~= nil, "the day")
  T.check(find(list, "small", "16 badges, Pok\xc3\xa9dex 120") ~= nil, "the badges and the Pokedex")
  T.check(find(list, "small", "A Next") ~= nil, "A Next")

  local bare = Hall.photo(kit, 1, { name = "KRIS" }, false)
  T.eq(find(bare, "small", "Time 0:00"), nil, "no kept caption: no time")
  T.eq(find(bare, "small", "A Next"), nil, "no A Next when asked")
end

-- ------------------------------------------------------------ one Pokemon

do
  local def = { name = "TYPHLOSION", dex = 157, types = { "FIRE", "FIRE" } }
  local view = Hall.view({ species = "TYPHLOSION", nickname = "BLAZE", level = 52, otId = 1234,
    gender = "male", shiny = true }, def)
  T.eq(view.name, "Blaze", "the nickname in mixed case")
  T.eq(view.species, "Typhlosion", "the species")
  T.eq(#view.types, 1, "one type")
  local list = Hall.card(kit, view)
  T.check(find(list, "text", "Blaze") ~= nil, "the name in the game's font")
  T.check(find(list, "small", "Lv52") ~= nil, "the level")
  T.check(find(list, "small", "No.157") ~= nil, "the number")
  T.check(find(list, "small", "ID 01234") ~= nil, "the ID")
  T.check(find(list, "small", "M") ~= nil, "the gender")
  T.check(find(list, "glyph", require("mods.gleaming_moments.src.Stage").STAR) ~= nil, "the star")
  T.eq(Hall.countNote(2, { mons = { {}, {}, {} } }), "2/3", "2/3")
  T.eq(Hall.countNote(1, { mons = {} }), nil, "no team: no note")
end

-- ------------------------------------------------------------ the viewer's keys

do
  local function keys(...)
    local set = {}
    for _, k in ipairs({ ... }) do set[k] = true end
    return { wasPressed = function(_, k) return set[k] == true end }
  end
  local entry = { mons = { {}, {} } }
  T.eq(Hall.viewStep("gleamingPhoto", false, 1, entry, keys("a"), 1, 3), "first", "A on a photo: its first Pokemon")
  T.eq(Hall.viewStep("gleamingPhoto", true, 1, entry, keys("a"), 1, 3), "team", "A on the closing photo: the next team")
  T.eq(Hall.viewStep("gleamingPhoto", false, 1, entry, keys("b"), 1, 3), "out", "B leaves")
  T.eq(Hall.viewStep("gleamingPhoto", false, 1, entry, keys("left"), 1, 3), "stay", "left on the newest: stays")
  T.eq(Hall.viewStep("gleamingPhoto", false, 1, entry, keys("left"), 2, 3), "prev", "left: the team before")
  T.eq(Hall.viewStep("gleamingPhoto", false, 1, entry, keys("right"), 3, 3), "stay", "right on the oldest: stays")
  T.eq(Hall.viewStep("gleamingPhoto", false, 1, entry, keys("start"), 1, 3), "team", "START: the next team")
  T.eq(Hall.viewStep("display", false, 1, entry, keys("a"), 1, 3), nil, "A on the first: the engine's next")
  T.eq(Hall.viewStep("display", false, 2, entry, keys("a"), 1, 3), "photo", "A on the last: back to the photo")
  T.eq(Hall.viewStep("display", false, 1, entry, keys("b"), 1, 3), nil, "B on a Pokemon: the engine's")
end

-- ------------------------------------------------------------ the wraps

do
  local kept = {}
  local Core = {
    buildParty = function(save) return { winCount = save.count, mons = { { species = "A" } } } end,
    team = function(_, i) return i <= 2 and { winCount = 3 - i, mons = { { species = "A" }, { species = "B" } } } end,
    teamCount = function() return 2 end,
  }
  local Screen = {}
  Screen.__index = Screen
  function Screen:enterView()
    self.entry = Core.team(nil, self.team)
    if not self.entry then return self:finish() end
    self.phase = "display"
  end
  function Screen:viewInput() self.engineInput = true end
  function Screen.step() return false end
  function Screen:finish() self.done = true end
  function Screen.drawPanel() end
  local moments = "gleaming"
  HallScreen.install({
    Patch = Patch, HallOfFame = Screen, Core = Core, kit = kit, paint = {},
    Save = { summary = function(save) return { name = "KRIS", badges = save.count } end },
    on = function() return moments ~= "crystal" end,
    captions = { get = function(n) return kept[n] end, set = function(n, c) kept[n] = c end },
    now = function() return { year = 2026, month = 12, day = 14 } end,
  })
  Core.buildParty({ count = 4 })
  T.eq(kept[4] and kept[4].name, "KRIS", "the caption kept under the win count")
  T.eq(kept[4].date.year, 2026, "with the day")

  local function keys(k) return { wasPressed = function(_, x) return x == k end } end
  local s = setmetatable({ team = 1, index = 1 }, Screen)
  s:enterView()
  T.eq(s.phase, "gleamingPhoto", "the viewer opens on the photo")
  s:viewInput(keys("a"))
  T.eq(s.phase, "display", "A: its first Pokemon")
  s.index = 2
  s:viewInput(keys("a"))
  T.eq(s.phase, "gleamingPhoto", "A on the last: the photo again")
  s:viewInput(keys("a"))
  T.eq(s.team, 2, "A again: the next team")
  T.eq(s.phase, "gleamingPhoto", "on its photo")
  s:viewInput(keys("b"))
  T.check(s.done, "B leaves")

  moments = "crystal"
  local c = setmetatable({ team = 1, index = 1 }, Screen)
  c:enterView()
  T.eq(c.phase, "display", "MOMENTS CRYSTAL: Crystal's viewer")
  c:viewInput(keys("a"))
  T.check(c.engineInput, "and its keys")
end

T.finish("gleaming_moments hall")
