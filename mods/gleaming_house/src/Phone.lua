-- Nora's number and her calls (docs/dev/house-plan.md, decision 10; pull
-- request 11).  Ported from Gleaming Crystal's own (gpicart/gleaming-
-- crystal, cart/runtime/HouseAgentPhone.lua; gpicart 2026-12-07: "when you
-- buy the house she gives you her number, and calls when there are new
-- upgrades, naming them briefly; for more, go and see her").
--
--   * the number: on buying the house Nora gives hers, with the register
--     jingle.  With the phone full she says so, and offers it again each
--     time you talk to her.  It cannot be deleted (as Mom's and Elm's);
--   * she calls when an upgrade's milestone is reached after the number is
--     in the phone and the upgrade can be bought then: five badges
--     (GARDEN, GARDENER), six (CATALOGUE), the Hall of Fame (the TRAINER,
--     with its mods).  One call names all that opened together.  An
--     upgrade reached while it cannot be bought (BOUTIQUE before the
--     CATALOGUE, the pen's next level) is told silently: Nora says it at
--     her desk when a purchase opens it.  When the number is registered,
--     every upgrade already reached counts as told;
--   * calling her: she names what is open to buy, or says nothing is new.
--
-- Pure: the record and the words.  The save (the mod's, key "phone"):
-- { registered = true, told = { key = true } }.
local base = (...):gsub("Phone$", "")
local Upgrades = require(base .. "Upgrades")
local Agent = require(base .. "Agent")

local Phone = {}

Phone.KEY = "phone"
-- The contact's id and its index in the phone book: explicit, so a save
-- keeps it whatever other mods add (Gleaming Rivals' Kris is 38).
Phone.ID = "PHONE_GLEAMING_NORA"
Phone.INDEX = 39
Phone.NAME = "NORA"
-- Crystal's ANYTIME (MORN | DAY | NITE): she answers at any hour.
Phone.ANYTIME = 7

-- Her words (" / " a line, " // " a new box; 18 letters a line).
Phone.SOURCE = {
  number = "Take my number / too! I'll call / when there's / something new for / your house.",
  registered = "{PLAYER} got / NORA's number!",
  full = "Oh, your phone's / full! Make room / and I'll give you / my number.",
  again = "Oh! Here's my / number, as I / promised.",
  callHello = "Hello, {PLAYER}! / NORA here, your / estate agent. // New for your / house:",
  callBye = "My colleague at / the desk can tell / you all about it. / See you soon!",
  outHello = "NORA speaking! // Ready for your / house:",
  outBye = "Come by the / DEPT.STORE!",
  outNothing = "NORA speaking! / Nothing new for / your house yet. / I'll call you!",
}
Phone.TEXT = {}
for k, v in pairs(Phone.SOURCE) do Phone.TEXT[k] = Agent.lines(v) end

-- ------------------------------------------------------------ the record

local function get(store, key)
  if type(store) ~= "table" then return nil end
  if type(store.get) == "function" then return store:get(key) end
  return store[key]
end
local function set(store, key, value)
  if type(store) ~= "table" then return end
  if type(store.set) == "function" then return store:set(key, value) end
  store[key] = value
end

function Phone.record(store)
  local rec = get(store, Phone.KEY)
  local out = { registered = false, told = {} }
  if type(rec) == "table" then
    out.registered = rec.registered == true
    if type(rec.told) == "table" then
      for k, v in pairs(rec.told) do if v == true then out.told[k] = true end end
    end
  end
  return out
end

local function write(store, rec)
  set(store, Phone.KEY, { registered = rec.registered or nil, told = rec.told })
end

function Phone.registered(store) return Phone.record(store).registered end

-- The number is in: every upgrade reached now counts as told.
function Phone.register(store, progress)
  local rec = Phone.record(store)
  rec.registered = true
  for _, key in ipairs(Upgrades.ORDER) do
    if Upgrades.qualifies(key, progress) then rec.told[key] = true end
  end
  write(store, rec)
end

-- The call due now: the upgrades reached and not told yet that can be
-- bought, in Nora's order (an empty list when none).  The others reached
-- (bought already, or waiting on another) are marked told here, silently.
function Phone.due(store, progress)
  local rec = Phone.record(store)
  if not (rec.registered and Upgrades.owned(store)) then return {} end
  local open, changed = {}, false
  for _, key in ipairs(Upgrades.ORDER) do
    if not rec.told[key] and Upgrades.qualifies(key, progress) then
      if Upgrades.has(store, key) or Upgrades.waiting(store, key) then
        rec.told[key] = true
        changed = true
      else
        open[#open + 1] = key
      end
    end
  end
  if changed then write(store, rec) end
  return open
end

-- The call made: its upgrades told.
function Phone.markTold(store, keys)
  local rec = Phone.record(store)
  for _, key in ipairs(keys or {}) do rec.told[key] = true end
  write(store, rec)
end

-- ------------------------------------------------------------ the words

-- The upgrades' names, one a line, "and" before the last; the pen's levels
-- as one.
function Phone.names(keys)
  local out, pen = {}, false
  for _, key in ipairs(keys) do
    local u = Upgrades.LIST[key]
    if key:match("^pen%d$") then
      if not pen then out[#out + 1] = "a finer PEN" end
      pen = true
    else
      out[#out + 1] = u and u.label or key
    end
  end
  if #out > 1 then out[#out] = "and " .. out[#out] end
  return Agent.lines(table.concat(out, " / "))
end

-- The call she makes about `keys`.
function Phone.callText(keys)
  local T = Phone.TEXT
  return T.callHello .. "\f" .. Phone.names(keys) .. "\f" .. T.callBye
end

-- Her answer when called: `open` the upgrades open to buy now.
function Phone.answerText(open)
  local T = Phone.TEXT
  if #open == 0 then return T.outNothing end
  return T.outHello .. "\f" .. Phone.names(open) .. "\f" .. T.outBye
end

-- The phone book's row: a contact of the engine's phone_contacts registry.
-- `callee` the script key run when she is called.
function Phone.contact(callee, map)
  return { index = Phone.INDEX, name = Phone.NAME, map = map, calleeTime = Phone.ANYTIME, calleeKey = callee,
    callerTime = 0 }
end

return Phone
