-- The phone's two rules, as Gleaming Crystal plays them (asked for by
-- gpicart, 2026-12-09):
--
-- PHONE BOOK NO LIMIT: as many numbers as the contact table has rows (its
-- highest index, so a contact a mod adds has a slot too), where Crystal
-- keeps ten.  CRYSTAL gives back the ten, but never below the last slot
-- already held: numbers got with NO LIMIT stay listed and callable, only
-- new ones wait for a free slot inside the ten.
--
-- PHONE OFFERS KEEP: a trainer's rematch (ENGINE_<WHO>_READY_FOR_REMATCH)
-- and the item a trainer keeps for the player (ENGINE_<WHO>_HAS_<ITEM>) wait
-- until the player goes for them.  Crystal's daily reset
-- (Apricorns.dailyReset, CheckDailyResetTimer's wDailyRematchFlags and
-- wDailyPhoneItemFlags) drops both at midnight; the ones set before the
-- reset are put back after it.  Everything else the reset clears (the
-- trainers' call times, swarms, the sale, Kurt, the fruit trees) still
-- clears.  DAILY is Crystal's.
--
-- Pure apart from install: the tables it reads come in as arguments.
local base = tostring(...):gsub("Book$", "")
local PhoneBook = require(base .. "PhoneBook")

local Book = {}

Book.CRYSTAL_SIZE = 10

-- The highest index of the contact table.
function Book.rows(contacts)
  local size = 0
  for id in pairs(contacts or {}) do
    if type(id) == "number" and id > size then size = id end
  end
  return size
end

-- The last slot of a saved list that holds a number.
function Book.lastHeld(list)
  local last = 0
  for slot, id in pairs(type(list) == "table" and list or {}) do
    if type(slot) == "number" and (tonumber(id) or 0) ~= 0 and slot > last then last = slot end
  end
  return last
end

-- The list's size for a save: the rows with no limit, Crystal's ten (or the
-- last slot held past them) without.
function Book.size(unlimited, contacts, save)
  local state = type(save) == "table" and save.phone
  local held = Book.lastHeld(type(state) == "table" and state.list)
  local size = unlimited and math.max(Book.rows(contacts), Book.CRYSTAL_SIZE) or Book.CRYSTAL_SIZE
  return math.max(size, held)
end

-- The ids of the offers among the engine flags, from the constants' order
-- (0-based ids, as EngineFlags.id counts them).
function Book.offerIds(order)
  local out = {}
  for i, name in ipairs(order or {}) do
    local p = PhoneBook.parse(name)
    if p and (p.kind == "rematch" or p.kind == "item") then out[#out + 1] = i - 1 end
  end
  return out
end

-- The offers a save holds now.
function Book.held(save, ids)
  local flags = type(save) == "table" and save.engineFlags
  local kept = {}
  if type(flags) ~= "table" then return kept end
  for _, id in ipairs(ids) do
    if flags[id] then kept[#kept + 1] = id end
  end
  return kept
end

function Book.restore(save, kept)
  local flags = type(save) == "table" and save.engineFlags
  if type(flags) ~= "table" then return 0 end
  for _, id in ipairs(kept) do flags[id] = true end
  return #kept
end

-- engine = { Phone, Apricorns, EngineFlags }; unlimited() and keep() read
-- the options.
function Book.install(Patch, engine, unlimited, keep)
  local Phone, Apricorns, EngineFlags = engine.Phone, engine.Apricorns, engine.EngineFlags
  Patch.wrap(Phone, "state", "gleaming_pokegear.book", function(original, save, ...)
    local size = Book.size(unlimited(), Phone.CONTACTS, save)
    if Phone.CONTACT_LIST_SIZE ~= size then Phone.CONTACT_LIST_SIZE = size end
    return original(save, ...)
  end)
  local ids
  Patch.wrap(Apricorns, "dailyReset", "gleaming_pokegear.offers", function(original, save, ...)
    if not keep() then return original(save, ...) end
    ids = ids or Book.offerIds(EngineFlags.order())
    local kept = Book.held(save, ids)
    local r = original(save, ...)
    Book.restore(save, kept)
    return r
  end)
end

return Book
