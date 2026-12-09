-- Gleaming Pokegear, the phone's rules (src/Book.lua) on the engine's own
-- Phone and daily reset: PHONE BOOK NO LIMIT / CRYSTAL and PHONE OFFERS
-- KEEP / DAILY.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Book = require("mods.gleaming_pokegear.src.Book")
local Patch = require("mods.gleaming_pokegear.src.Patch")
local Phone = require("src.core.gen2.Phone")
local Apricorns = require("src.core.gen2.Apricorns")
local EngineFlags = require("src.core.gen2.EngineFlags")

-- The flag order: every ENGINE_ name the reset's sources know, so its
-- lookups by name resolve.
local order, seen = {}, {}
for _, file in ipairs({ "core/gen2/Apricorns", "core/gen2/Buena", "save_convert/gen2_state/clock_phone",
  "save_convert/gen2_state/daycare_wild" }) do
  local f = io.open(ENGINE .. "/src/" .. file .. ".lua")
  for name in (f and f:read("*a") or ""):gmatch("ENGINE_[%u%d_]*[%u%d]") do
    if not seen[name] then seen[name] = true; order[#order + 1] = name end
  end
  if f then f:close() end
end
EngineFlags.bind(order)

-- ------------------------------------------------------------ pure parts

T.eq(Book.rows({ [1] = {}, [3] = {}, [27] = {} }), 27, "the rows are the highest index")
T.eq(Book.lastHeld({ 4, 0, 9, 0 }), 3, "the last held slot")
T.eq(Book.size(true, { [27] = {} }, {}), 27, "no limit: every row")
T.eq(Book.size(true, { [5] = {} }, {}), 10, "never fewer than Crystal's ten")
T.eq(Book.size(false, { [27] = {} }, {}), 10, "CRYSTAL: ten")
local twelve = { phone = { list = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 } } }
T.eq(Book.size(false, { [27] = {} }, twelve), 12, "CRYSTAL keeps the numbers held past ten")
local ids = Book.offerIds({ "ENGINE_A", "ENGINE_JOEY_READY_FOR_REMATCH", "ENGINE_BEVERLY_HAS_NUGGET",
  "ENGINE_JACK_MONDAY_MORNING", "ENGINE_DAY_CARE_MAN_HAS_EGG" })
T.eq(#ids, 2, "rematches and kept items are offers, call times and the egg are not")
T.eq(ids[1], 1, "0-based ids")

-- ------------------------------------------------------- on the engine

local options = { unlimited = true, keep = true }
local saved = {}
for id = 1, 30 do saved[id] = Phone.CONTACTS[id] end
for id = 1, 30 do Phone.CONTACTS[id] = { class = "C", member = "M" .. id, map = "M", number = id } end
Book.install(Patch, { Phone = Phone, Apricorns = Apricorns, EngineFlags = EngineFlags },
  function() return options.unlimited end, function() return options.keep end)

local save = { version = "crystal" }
for id = 1, 14 do
  local ok, why = Phone.addContact(save, id)
  T.check(ok, "number " .. id .. " goes in with no limit (" .. tostring(why) .. ")")
end
T.eq(Phone.CONTACT_LIST_SIZE, 30, "the book has a slot per contact")
T.eq(#Phone.contacts(save), 30, "the list the Pokegear reads has them all")

options.unlimited = false
local ok, why = Phone.addContact(save, 15)
T.check(not ok and why == "full", "CRYSTAL: no fifteenth number")
T.eq(Phone.CONTACT_LIST_SIZE, 14, "CRYSTAL keeps the fourteen held")
T.eq(Phone.contacts(save)[14], 14, "the fourteenth is still listed")
options.unlimited = true
T.check(Phone.addContact(save, 15), "NO LIMIT again: the fifteenth goes in")

local function flag(name) return EngineFlags.id(name) end
save.engineFlags = {
  [flag("ENGINE_JOEY_READY_FOR_REMATCH")] = true,
  [flag("ENGINE_BEVERLY_HAS_NUGGET")] = true,
  [flag("ENGINE_JACK_MONDAY_MORNING")] = true,
  [flag("ENGINE_GOLDENROD_DEPT_STORE_SALE_IS_ON")] = true,
}
Apricorns.dailyReset(save)
local f = save.engineFlags
T.check(f[flag("ENGINE_JOEY_READY_FOR_REMATCH")], "KEEP: Joey's rematch waits past midnight")
T.check(f[flag("ENGINE_BEVERLY_HAS_NUGGET")], "KEEP: Beverly's Nugget waits")
T.check(not f[flag("ENGINE_WADE_HAS_ITEM")], "an offer not set stays unset")
T.check(not f[flag("ENGINE_JACK_MONDAY_MORNING")], "the call times still clear")
T.check(not f[flag("ENGINE_GOLDENROD_DEPT_STORE_SALE_IS_ON")], "the sale still ends")

options.keep = false
f[flag("ENGINE_JOEY_READY_FOR_REMATCH")] = true
Apricorns.dailyReset(save)
T.check(not save.engineFlags[flag("ENGINE_JOEY_READY_FOR_REMATCH")], "DAILY: Crystal drops it at midnight")
T.check(not save.engineFlags[flag("ENGINE_BEVERLY_HAS_NUGGET")], "DAILY: the Nugget too")

T.check(not Patch.wrap(Phone, "state", "gleaming_pokegear.book", function() end), "installed once")
for id = 1, 30 do Phone.CONTACTS[id] = saved[id] end
Phone.CONTACT_LIST_SIZE = 10
T.finish("gleaming_pokegear book")
