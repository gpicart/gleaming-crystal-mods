-- Gleaming Pokegear PR 2 (docs/dev/ui-plan.md): the phone book's rules
-- (src/PhoneBook.lua), the list and a number's card as draw lists
-- (src/PhoneView.lua), and the phone's patches (src/Phone.lua) on a
-- stand-in Pokegear: the held numbers without holes, up and down, SELECT's
-- card, Delete taking out the number picked, POKEGEAR CRYSTAL.
--
-- gleaming_ui's kit is a small stand-in; the real game is the driver's
-- (tests/drivers/phone.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local PhoneBook = require("mods.gleaming_pokegear.src.PhoneBook")
local PhoneView = require("mods.gleaming_pokegear.src.PhoneView")
local Phone = require("mods.gleaming_pokegear.src.Phone")
local Patch = require("mods.gleaming_pokegear.src.Patch")

local drawn = {}
local kit = {
  SmallFont = { width = function(text) return #tostring(text) * 4 end },
  Draw = {
    card = function(out, x, y, w, h) out[#out + 1] = { card = true, x = x, y = y, w = w, h = h } end,
    fit = function(text) return text end,
    list = function(list) drawn[#drawn + 1] = list end,
  },
}
local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end
local function count(list, pred)
  local n = 0
  for _, d in ipairs(list) do if pred(d) then n = n + 1 end end
  return n
end

-- ---------------------------------------------------------- the book

do
  local idx = PhoneBook.index({ "ENGINE_JOEY_READY_FOR_REMATCH", "ENGINE_BEVERLY_HAS_NUGGET",
    "ENGINE_JOEY_MONDAY_AFTERNOON", "ENGINE_DAY_CARE_MAN_HAS_EGG", "ENGINE_QWILFISH_SWARM" })
  T.eq(idx.JOEY.rematch, "ENGINE_JOEY_READY_FOR_REMATCH", "Joey's rematch flag")
  T.eq(idx.JOEY.day.weekday, 1, "Joey calls on Mondays")
  T.eq(idx.JOEY.day.period, "day", "in the afternoon")
  T.eq(idx.BEVERLY.item.item, "Nugget", "Beverly's Nugget")
  T.check(idx.DAY_CARE_MAN == nil, "the Day-Care's egg is not a phone gift")
  T.eq(idx.RALPH.news, "ENGINE_QWILFISH_SWARM", "Ralph's news is Crystal's Qwilfish swarm")
  T.eq(PhoneBook.key({ member = "JOEY1" }), "JOEY", "JOEY1 is Joey")
  local on = { ENGINE_JOEY_READY_FOR_REMATCH = true }
  local marks = PhoneBook.marks({ member = "JOEY1" }, idx, function(f) return on[f] end)
  T.eq(#marks == 1 and marks[1].kind, "rematch", "a rematch mark when the flag is on")
  T.eq(#PhoneBook.marks({ member = "BEVERLY1" }, idx, function(f) return on[f] end), 0, "none when off")
  T.eq(table.concat(PhoneBook.compact({ 1, 0, 4, 0, 0, 9 }), ","), "1,4,9", "holes out")
  local c, s = PhoneBook.step(3, 0, 1, 7, 4)
  T.eq(c .. "+" .. s, "3+1", "down past the fourth row scrolls")
  c, s = PhoneBook.step(3, 3, 1, 7, 4)
  T.eq(c .. "+" .. s, "3+3", "and stops at the last number")
  c, s = PhoneBook.clamp(3, 3, 5, 4)
  T.eq(c .. "+" .. s, "3+1", "a shorter list pulls the cursor back")
  T.eq(PhoneBook.second("Youngster", "Route 30", 200, kit.SmallFont.width), "Youngster - Route 30",
    "class - place")
  T.eq(PhoneBook.second("Bug Catcher", "National Park", 40, kit.SmallFont.width), "National Park",
    "the place alone when both do not fit")
  T.eq(Phone.title("POKéFAN"), "Pokéfan", "Pokéfan")
  T.eq(Phone.title("PROF.ELM"), "Prof.Elm", "Prof.Elm")
  T.eq(Phone.title("ROUTE\n30"), "Route 30", "Route 30")
end

-- ---------------------------------------------------------- the views

do
  local rows = {
    { id = 1, name = "Mom", second = "New Bark Town", marks = {} },
    { id = 7, name = "Joey", second = "Youngster - Route 30", marks = { { kind = "rematch" } } },
    { id = 9, name = "Beverly", second = "Pokéfan", marks = { { kind = "item" }, { kind = "news" } } },
  }
  local list = PhoneView.screen({ rows = rows, cursor = 1, above = false, below = true, hint = "SELECT Info",
    service = true, lines = { "Whom do you want", "to call?" } }, kit)
  T.eq(count(list, function(d) return d.call == "sprite" end), 3, "a sprite a row")
  local picked = find(list, function(d) return d.rect == PhoneView.COLOURS.picked end)
  T.eq(picked and picked.y, PhoneView.ROW_Y + PhoneView.ROW_H, "the picked row is the second")
  local joey = find(list, function(d) return d.name == 7 end)
  T.eq(joey and joey.paper, PhoneView.COLOURS.picked, "its name on the highlight")
  T.eq(count(list, function(d) return d.mark end), 3, "three marks")
  local item = find(list, function(d) return d.mark == "item" end)
  local news = find(list, function(d) return d.mark == "news" end)
  T.check(item.x < news.x and news.x + 11 == PhoneView.MARK_RIGHT, "marks right-aligned, in order")
  T.check(find(list, function(d) return d.arrow == "down" end) ~= nil, "the down arrow")
  T.check(find(list, function(d) return d.arrow == "up" end) == nil, "no up arrow at the top")
  T.eq(count(list, function(d) return d.box end), 2, "the box's two lines")
  T.check(find(list, function(d) return d.signal == true end) ~= nil, "the signal")
  local cards = count(list, function(d) return d.card end)
  T.eq(cards, 2, "the list's card and the box's")
  local menu = PhoneView.screen({ rows = rows, cursor = 0, lines = {},
    menu = { entries = { "Call", "Delete", "Cancel" }, cursor = 1, y = 30 } }, kit)
  T.eq(count(menu, function(d) return d.card end), 3, "the menu is a card too")
  local del = find(menu, function(d) return d.entry == 2 end)
  T.eq(del and del.paper, PhoneView.COLOURS.picked, "Delete picked")
  local noSignal = PhoneView.screen({ rows = {}, cursor = -1, lines = {}, service = false }, kit)
  local sig = find(noSignal, function(d) return d.signal == false end)
  T.eq(sig and sig.glyph[1]:sub(9), "..", "no service: the last bar empty")

  local info = PhoneView.info({ id = 7, name = "Joey", className = "Youngster", place = "Route 30",
    day = { weekday = 1, period = "day" }, marks = { { kind = "rematch", text = "Wants a rematch!" } } }, kit)
  T.check(find(info, function(d) return d.call == "pic" and d.sprite and d.sprite.scale == 2 end) ~= nil,
    "the class's pic, else the sprite twice its size")
  T.check(find(info, function(d) return d.small == "Calls: Mon day" end) ~= nil, "when Joey calls")
  local line = find(info, function(d) return d.small == "Wants a rematch!" end)
  T.eq(line and line.colour, PhoneView.TEXT_COLOURS.rematch, "the rematch line in red")
  local mom = PhoneView.info({ id = 1, name = "Mom", place = "New Bark Town", marks = {},
    about = "Saves your money for you" }, kit)
  T.check(find(mom, function(d) return d.small == "Saves your money for you" end) ~= nil, "what calling Mom does")
end

-- ---------------------------------------------------------- the patches

local EnginePhone = {
  CONTACTS = { [1] = { number = 1, map = "PLAYERS_HOUSE_1F" }, [7] = { class = "YOUNGSTER", member = "JOEY1",
    map = "ROUTE_30" }, [9] = { class = "POKEFANF", member = "BEVERLY1", map = "NATIONAL_PARK" } },
  removed = {},
}
function EnginePhone.contactName(id)
  if id == 1 then return "MOM", nil end
  if id == 7 then return "JOEY", "YOUNGSTER" end
  return "BEVERLY", "POKéFAN"
end
function EnginePhone.removeContact(save, id)
  EnginePhone.removed[#EnginePhone.removed + 1] = id
  for i, v in ipairs(save.list) do if v == id then save.list[i] = 0 end end
end
function EnginePhone.mapHasService() return true end

local calls = {}
local Pokegear = { PHONE_SUBMENUS = { callDeleteCancel = { entries = { "CALL", "DELETE", "CANCEL" },
  label = "X" } } }
Pokegear.__index = Pokegear
function Pokegear.phoneSelection() calls[#calls + 1] = "phoneSelection" return 0 end
function Pokegear.updatePhone() calls[#calls + 1] = "updatePhone" end
function Pokegear.updatePhoneSubmenu() calls[#calls + 1] = "updatePhoneSubmenu" end
function Pokegear.drawPhone() calls[#calls + 1] = "drawPhone" end
function Pokegear:phoneList() return self.save.list end
function Pokegear:callContact(id) self.called = id end
function Pokegear.phoneContext() return {} end
function Pokegear.phoneText() return "Whom do you want to call?" end
function Pokegear.romLine() return "CALL\nDELETE\nCANCEL" end

local onValue = true
local failed
Phone.install(Patch, {
  Pokegear = Pokegear, Phone = EnginePhone,
  Chrome = { wrap = function(t) return { t } end, printThrough = function() end },
  SpriteRenderer = { new = function() return nil end }, Palettes = {},
  EngineFlags = { id = function() return 1 end },
}, kit, function() return onValue end, function(err) failed = err end)

local pressed = {}
local input = { wasPressed = function(_, b)
  if pressed[b] then pressed[b] = nil return true end
  return false
end }
local g = setmetatable({ save = { list = { 1, 0, 7, 9 } }, phoneCursor = 0, phoneScroll = 0,
  game = { data = {} } }, Pokegear)
local function press(b, fn)
  pressed[b] = true
  g[fn or "updatePhone"](g, input)
  pressed = {}
end

T.eq(g:phoneSelection(), 1, "the first held number")
press("down")
T.eq(g:phoneSelection(), 7, "down skips the hole: Joey")
press("down")
press("down")
T.eq(g:phoneSelection(), 9, "and stops on the last")
press("select")
T.check(g.gleamingInfo, "SELECT opens the card")
press("up")
T.eq(g:phoneSelection(), 7, "up on the card: the number above")
press("b")
T.check(not g.gleamingInfo, "B closes it")
T.eq(#calls, 0, "all of it the mod's")
press("a")
T.eq(calls[#calls], "updatePhone", "A is the engine's (it opens the menu)")

g.phoneSubmenu, g.phoneSubmenuCursor = "callDeleteCancel", 1
press("a", "updatePhoneSubmenu")
T.eq(EnginePhone.removed[1], 7, "DELETE takes out Joey, the number picked")
T.check(g.phoneSubmenu == nil, "and closes the menu")
T.eq(g:phoneSelection(), 9, "the cursor on the next number")
g.phoneSubmenu, g.phoneSubmenuCursor = "callDeleteCancel", 0
press("a", "updatePhoneSubmenu")
T.eq(g.called, 9, "CALL calls the number picked")
g.phoneSubmenu = "callDeleteCancel"
press("down", "updatePhoneSubmenu")
T.eq(calls[#calls], "updatePhoneSubmenu", "the menu's own moves are the engine's")
g.phoneSubmenu = nil

drawn = {}
g:drawPhone()
T.eq(#drawn, 1, "the phone drawn as one list")
local v = g.gleamingPhoneView
T.eq(#v.rows, 2, "two numbers held now")
T.eq(v.rows[2].name, "Beverly", "Beverly")
T.eq(v.rows[2].className, "Pokéfan", "Pokéfan")
T.check(find(drawn[1], function(d) return d.bar == "phone" end) ~= nil, "with the phone's bar")
g.gleamingInfo = true
g:drawPhone()
T.check(g.gleamingPhoneView.info ~= nil and g.gleamingPhoneView.info.id == g:phoneSelection(), "the card drawn")
T.check(failed == nil, "no error (%s)", tostring(failed))

onValue = false
local before = #calls
g:phoneSelection()
g:updatePhone(input)
g:drawPhone()
T.eq(table.concat(calls, ",", before + 1), "phoneSelection,updatePhone,drawPhone", "CRYSTAL: the engine's")

T.finish("gleaming_pokegear phone")
