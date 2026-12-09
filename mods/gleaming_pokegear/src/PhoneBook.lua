-- What the Pokegear's phone list knows about each number
-- (docs/dev/ui-plan.md, gleaming_pokegear PR 2).  Pure: the game's state
-- comes in as arguments.  Ported from Gleaming Crystal's own
-- (gpicart/gleaming-crystal, cart/runtime/PhoneBook.lua); Crystal has the
-- same engine flags.
--
--   PhoneBook.index(names)       the engine flags by trainer, from the flag
--                                names: ENGINE_<WHO>_READY_FOR_REMATCH,
--                                ENGINE_<WHO>_HAS_<ITEM>,
--                                ENGINE_<WHO>_<WEEKDAY>_<PERIOD> and the
--                                news flags (the swarms, the sale)
--   PhoneBook.key(contact)       the trainer a contact is ("JOEY1" -> JOEY)
--   PhoneBook.marks(...)         what waits: a rematch, an item, news
--   PhoneBook.second(...)        the row's second line
--   PhoneBook.compact(list)      the numbers held, in order, no holes
--   PhoneBook.step / clamp       the list's cursor and scroll
local PhoneBook = {}

-- The rows in view on the card: Crystal's four.
PhoneBook.ROWS = 4

-- The contacts whose call tells news, and the flag that says it is on
-- (Crystal's phone scripts: Ralph's Qwilfish, Anthony's Dunsparce, Arnie's
-- Yanma, Todd's sale).
PhoneBook.NEWS = {
  RALPH = "ENGINE_QWILFISH_SWARM",
  ANTHONY = "ENGINE_DUNSPARCE_SWARM",
  ARNIE = "ENGINE_YANMA_SWARM",
  TODD = "ENGINE_GOLDENROD_DEPT_STORE_SALE_IS_ON",
}
PhoneBook.NEWS_TEXT = {
  RALPH = "Qwilfish swarm",
  ANTHONY = "Dunsparce swarm",
  ARNIE = "Yanma swarm",
  TODD = "Sale on",
}

PhoneBook.WEEKDAYS = { SUNDAY = 0, MONDAY = 1, TUESDAY = 2, WEDNESDAY = 3,
  THURSDAY = 4, FRIDAY = 5, SATURDAY = 6 }
PhoneBook.PERIODS = { MORNING = "morn", AFTERNOON = "day", NIGHT = "nite" }

-- "PINK_BOW" -> "Pink Bow"; "THUNDERSTONE" -> "Thunderstone".
function PhoneBook.words(name)
  local out = {}
  for w in tostring(name or ""):gmatch("[^_]+") do
    out[#out + 1] = w:sub(1, 1):upper() .. w:sub(2):lower()
  end
  return table.concat(out, " ")
end

-- One flag name read: { who, kind = "rematch" | "item" | "day", item, weekday,
-- period }, or nil.
function PhoneBook.parse(name)
  name = tostring(name or "")
  local who = name:match("^ENGINE_(.-)_READY_FOR_REMATCH$")
  if who then return { who = who, kind = "rematch" } end
  local item
  who, item = name:match("^ENGINE_(.-)_HAS_(.+)$")
  if who and who ~= "DAY_CARE_MAN" and who ~= "DAY_CARE_LADY" then
    return { who = who, kind = "item", item = item ~= "ITEM" and PhoneBook.words(item) or nil }
  end
  local day, period
  who, day, period = name:match("^ENGINE_(.-)_(%u+DAY)_(%u+)$")
  if who and PhoneBook.WEEKDAYS[day] and PhoneBook.PERIODS[period] then
    return { who = who, kind = "day", weekday = PhoneBook.WEEKDAYS[day], period = PhoneBook.PERIODS[period] }
  end
  return nil
end

-- The flags by trainer: index[WHO] = { rematch = name, item = { flag, item },
-- day = { flag, weekday, period }, news = name }.
function PhoneBook.index(names)
  local out = {}
  local function of(who)
    out[who] = out[who] or {}
    return out[who]
  end
  for _, name in ipairs(names or {}) do
    local p = PhoneBook.parse(name)
    if p and p.kind == "rematch" then of(p.who).rematch = name
    elseif p and p.kind == "item" then of(p.who).item = { flag = name, item = p.item }
    elseif p and p.kind == "day" then of(p.who).day = { flag = name, weekday = p.weekday, period = p.period } end
  end
  for who, flag in pairs(PhoneBook.NEWS) do of(who).news = flag end
  return out
end

-- The trainer a contact is: its member without the team number.
function PhoneBook.key(contact)
  local member = type(contact) == "table" and contact.member
  if type(member) ~= "string" then return nil end
  return (member:gsub("_?%d+$", ""))
end

-- What waits for the player: a list of { kind = "rematch" }, { kind =
-- "item", item = name or nil }, { kind = "news", text = ... }, in that order.
-- `isSet(flagName)` answers an engine flag.
function PhoneBook.marks(contact, index, isSet)
  local who = PhoneBook.key(contact)
  local row = who and index and index[who]
  local out = {}
  if not row then return out end
  local function on(flag) return flag ~= nil and isSet(flag) == true end
  if on(row.rematch) then out[#out + 1] = { kind = "rematch" } end
  if row.item and on(row.item.flag) then out[#out + 1] = { kind = "item", item = row.item.item } end
  if on(row.news) then out[#out + 1] = { kind = "news", text = PhoneBook.NEWS_TEXT[who] } end
  return out
end

-- The row's second line in `max` pixels: "class - place", the place alone,
-- or whatever of them fits.  `width(text)` measures.
function PhoneBook.second(className, place, max, width)
  className, place = className or "", place or ""
  if className ~= "" and place ~= "" then
    local both = className .. " - " .. place
    if width(both) <= max then return both end
  end
  if place ~= "" then return place end
  return className
end

-- The numbers held, in order, holes taken out (the list the card shows and
-- the slots the engine's Delete counts).
function PhoneBook.compact(list)
  local out = {}
  for _, id in ipairs(list or {}) do
    if tonumber(id) and tonumber(id) ~= 0 then out[#out + 1] = tonumber(id) end
  end
  return out
end

-- The cursor (0-based, on the rows in view) and the scroll after a step of
-- `delta` (-1 up, +1 down) in a list of `count` numbers.  Neither wraps.
function PhoneBook.step(cursor, scroll, delta, count, rows)
  rows = rows or PhoneBook.ROWS
  cursor, scroll = cursor or 0, scroll or 0
  local at = scroll + cursor + delta
  if at < 0 or at >= count then return PhoneBook.clamp(cursor, scroll, count, rows) end
  if at < scroll then scroll = at
  elseif at >= scroll + rows then scroll = at - rows + 1 end
  return at - scroll, scroll
end

-- The cursor and the scroll kept inside a list of `count` numbers (after a
-- delete, or a list that shrank).
function PhoneBook.clamp(cursor, scroll, count, rows)
  rows = rows or PhoneBook.ROWS
  cursor, scroll = cursor or 0, scroll or 0
  if count <= 0 then return 0, 0 end
  local at = math.max(0, math.min(scroll + cursor, count - 1))
  scroll = math.max(0, math.min(scroll, count - rows))
  if at < scroll then scroll = at end
  if at >= scroll + rows then scroll = at - rows + 1 end
  return at - scroll, scroll
end

return PhoneBook
