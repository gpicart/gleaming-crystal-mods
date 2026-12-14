-- Gleaming Menus PR 6 (docs/dev/ui-plan.md): saving and the title menu with
-- the file card.  The card's view and draw list, the place's name, the
-- title menu's places and side steps, the question card, and the engine's
-- SaveMenu and MainMenu patched: one question, CONTINUE on one press,
-- Crystal's screens with FILE CARD CRYSTAL or after a draw error.  A small
-- stand-in for gleaming_ui's kit; the real one is the driver's
-- (tests/drivers/saving.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

_G.love = rawget(_G, "love") or {}
love.graphics = love.graphics or {}
local G = love.graphics
function G.setColor() end
function G.getShader() return nil end

local T = require("tests.modkit")
local FileCard = require("mods.gleaming_menus.src.FileCard")
local Saving = require("mods.gleaming_menus.src.Saving")
local Patch = require("mods.gleaming_menus.src.Patch")

local COL = setmetatable({}, { __index = function() return { 1, 2, 3 } end })
local kit = {
  SmallFont = { width = function(t) return #tostring(t) * 4 end },
  Palette = { COL = COL },
  Draw = {
    W = 160,
    card = function(out, x, y, w, h, fill) out[#out + 1] = { card = true, x = x, y = y, w = w, h = h, fill = fill } end,
    button = function(out, x, y, w, h, label, lit)
      out[#out + 1] = { button = label, x = x, y = y, w = w, h = h, lit = lit }
    end,
    bar = function(out, label, _, _, note) out[#out + 1] = { bar = label, note = note } end,
    fit = function(t) return t end,
    list = function() end,
  },
}
Saving.use(kit)

local function find(list, key, value)
  for _, d in ipairs(list) do if d[key] == value then return d end end
  return nil
end

-- ---------------------------------------------------------- the card

do
  T.eq(FileCard.time(3, 7), "3:07", "the time as h:mm")
  local save = { player = { gender = "female" }, party = {} }
  for i = 1, 7 do save.party[i] = { species = i == 2 and "EGG" or "PIDGEY", isEgg = i == 2 } end
  local view = FileCard.view(save, { name = "KRIS", badges = 5, caught = 40, hours = 12, minutes = 3 },
    "ECRUTEAK CITY", function(s) return s:sub(1, 1) .. s:sub(2):lower() end)
  T.eq(view.name, "Kris", "the name in mixed case")
  T.eq(view.gender, "female", "Kris's picture")
  T.eq(#view.party, 6, "six of the party at most")
  T.check(view.party[2].egg, "an egg is an egg")
  T.eq(FileCard.view(nil, {}), nil, "no save: no card")
  local maps = { ECRUTEAK_CITY = { landmark = 3 } }
  local landmarks = { order = { "A", "B", "C", "ECRUTEAK" }, landmarks = { ECRUTEAK = { name = "ECRUTEAK\nCITY" } } }
  T.eq(FileCard.place("ECRUTEAK_CITY", maps, landmarks), "ECRUTEAK CITY", "the landmark's name, one line")
  T.eq(FileCard.place("NOWHERE", maps, landmarks), nil, "a map with no landmark: none")
  local list = FileCard.layout(view, { lit = true, saved = true })
  local card = find(list, "card", true)
  T.check(card and card.fill and card.outline == nil, "the card filled, no outline colour on its entry")
  T.check(find(list, "small", "A Play") ~= nil, "lit: A Play")
  T.check(find(list, "small", "Saved") ~= nil, "saved: the Saved pill")
  T.check(find(list, "small", "12:03") ~= nil, "the time row")
  local minis = 0
  for _, d in ipairs(list) do if d.call == "mini" then minis = minis + 1 end end
  T.eq(minis, 6, "a mini a party slot")
  T.check(find(list, "call", "bust") ~= nil, "the bust")
end

-- ---------------------------------------------------------- the screens

do
  T.eq(Saving.clockText(4, 16, 7), "Wed 16:07", "the clock: weekday and 24-hour time")
  local items = { { value = "continue", label = "CONTINUE" }, { value = "new", label = "NEW GAME" },
    { value = "option", label = "OPTION" }, { value = "exit", label = "EXIT GAME" },
    { value = "autosave", label = "AUTOSAVE" } }
  local places = Saving.places(items, true)
  T.check(places[1].card, "CONTINUE is the card")
  T.eq(places[2].x .. "," .. places[2].y, "4,100", "NEW GAME: first button under the card")
  T.eq(places[5].row .. "," .. places[5].col, "1,0", "the fourth button starts a second row")
  T.eq(Saving.places(items, false)[1].y, 28, "no card: CONTINUE is a button at the top")
  T.eq(Saving.sideStep(items, 1, true, "right"), nil, "no side step on the card")
  T.eq(Saving.sideStep(items, 3, true, "left"), -1, "left on a button: one back")
  T.eq(Saving.label(items[2]), "New Game", "button labels in mixed case")
  local layout = Saving.titleLayout({ items = items, index = 2, file = { name = "Chris", party = {} },
    clock = "Wed 16:07" })
  T.eq(find(layout, "bar", "Crystal").note, "Wed 16:07", "the bar with the clock")
  T.check(find(layout, "button", "New Game").lit, "the picked button lit")
  T.eq(Saving.title("gold") .. "/" .. Saving.title("silver") .. "/" .. Saving.title("crystal"),
    "Gold/Silver/Crystal", "the title bar names the game")
  local gold = Saving.titleLayout({ items = items, index = 2, file = { name = "Gold", party = {} },
    title = Saving.title("gold") })
  T.check(find(gold, "bar", "Gold") ~= nil, "Gold's title menu says Gold")
  local have = { ["assets/generated/intro/cal.png"] = true }
  T.eq(FileCard.picturePath("male", function(p) return have[p] end), "assets/generated/intro/cal.png",
    "Gold and Silver: the player's picture is intro/cal.png")
  have["assets/generated/intro/chris.png"] = true
  T.eq(FileCard.picturePath("male", function(p) return have[p] end), "assets/generated/intro/chris.png",
    "Crystal: intro/chris.png")
  T.eq(FileCard.picturePath("female", function() return false end), nil, "no picture: none")
  local q = Saving.questionLayout({ phase = "confirm", lines = { "Save the game?" }, choice = 2, buttons = true })
  T.check(find(q, "button", "B Cancel").lit and not find(q, "button", "A Save").lit, "B Cancel lit")
  q = Saving.questionLayout({ phase = "saving", lines = { "SAVING... DON'T TURN", "OFF THE POWER." } })
  T.check(find(q, "text", "OFF THE POWER.") ~= nil and find(q, "button", "A Save") == nil,
    "writing: the engine's two lines, no buttons")
end

-- ---------------------------------------------------------- the patches

do
  local SaveMenu, MainMenu = {}, {}
  SaveMenu.__index, MainMenu.__index = SaveMenu, MainMenu
  local made, crystal = nil, { save = 0, title = 0 }
  function SaveMenu.new(_, opts) made = opts return setmetatable({ phase = "confirm", choice = 1 }, SaveMenu) end
  function SaveMenu.promptText() return "CRYSTAL'S" end
  function SaveMenu.update() end
  function SaveMenu.drawPanel() crystal.save = crystal.save + 1 end
  function MainMenu.update(self) self.updated = true end
  function MainMenu.drawPanel() crystal.title = crystal.title + 1 end
  local on, broke = true, nil
  local engine = { SaveMenu = SaveMenu, MainMenu = MainMenu, Save = { summary = function() return nil end },
    Chrome = { clear = function() end, dockPush = function() end, dockPop = function() end },
    Typer = { text = function(_, l) return l end }, Strings = function(s) return s end }
  Saving.install(Patch, engine, kit, function() return on end, function(why) broke = why end)
  SaveMenu.new({}, { existed = true })
  T.eq(made.existed, false, "one question: the file counts as new")
  local s = setmetatable({ phase = "confirm" }, SaveMenu)
  T.eq(s:promptText(), "Save the game?", "the question in Gleaming's words")
  on = false
  SaveMenu.new({}, { existed = true })
  T.eq(made.existed, true, "FILE CARD CRYSTAL: Crystal's two questions")
  T.eq(s:promptText(), "CRYSTAL'S", "and Crystal's words")
  s:drawPanel()
  T.eq(crystal.save, 1, "and Crystal's panel")
  on = true
  local continued
  local m = setmetatable({ phase = "confirm", save = "the save", onContinue = function(v) continued = v end }, MainMenu)
  m:update(0)
  T.eq(continued, "the save", "CONTINUE on one press")
  T.check(not m.updated, "without Crystal's second panel")
  m = setmetatable({ phase = "menu", hasSave = false, list = { items = {}, index = 1 } }, MainMenu)
  m.clockParts = function() error("boom") end
  m.hasSave = true
  m:drawPanel()
  T.check(broke ~= nil and crystal.title == 1, "a draw error: Crystal's title menu and the mod told")
end

T.finish("gleaming_menus saving")
