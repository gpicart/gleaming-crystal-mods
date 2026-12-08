-- GIFTS TO PC: a gift Pokemon or Egg received with a full party goes to the
-- current box, as a catch does, with Crystal's own line for it
-- ("<MON> was sent to BILL's PC.", GivePoke's box arm).
--
-- Crystal's gift scripts ask the party first: `readvar VAR_PARTYCOUNT /
-- ifequal PARTY_LENGTH, .PartyFull` in front of the `givepoke` or `giveegg`
-- (Dratini, Eevee, Tyrogue, the Togepi Egg, the Odd Egg, the Game Corner's
-- prizes).  So the comfort has two halves:
--   * the gate: while the script asking is one of those (the `readvar` is
--     followed by that `ifequal` and a gift comes after it in the same list),
--     a full party is read as five when the current box has room;
--   * the gift: the engine's own routine runs on a party of five (a copy of
--     the first five), and the Pokemon it adds is moved to the box.
-- Kirk's Shuckie asks in its own routine (GiveShuckle), which gets the same
-- party of five.  A gift that carries its own OT and a letter (Kenya, the
-- Spearow to deliver) still needs room in the party: a boxed Pokemon cannot
-- hold mail, so that script is never a gate here.
--
-- The current box only, as Crystal sends a catch: with it full the gift is
-- refused as in Crystal ("party full").  The line is shown once the script
-- that gave it has ended, so it comes after the nickname and the gift's own
-- lines.
local GiftsToPc = {}

GiftsToPc.PARTY_LENGTH = 6
GiftsToPc.VAR_PARTYCOUNT = 1
GiftsToPc.LINE = "_WasSentToBillsPCText"

-- Ops that end a command list: nothing after them runs.
local ENDS = { ["end"] = true, endall = true, sjump = true, farsjump = true, stopandsjump = true,
  reloadend = true, endcallback = true }

-- What a row means for a gate: "gift", "keep" (a gift that must stay in the
-- party) or nil.  `nameOf(id)` names a special.
local function giftKind(row, nameOf)
  local op = row.op
  if op == "givepoke" then
    local trainer = row.trainer or (row.args and row.args[4]) or 0
    return trainer == 0 and "gift" or "keep"
  end
  if op == "giveegg" then return "gift" end
  if op == "givepokemail" then return "keep" end
  if op == "special" and nameOf and nameOf(row.id or (row.args and row.args[1])) == "GiveOddEgg" then
    return "gift"
  end
  return nil
end

-- Whether list[i] is a gift script's party question.
local cache = setmetatable({}, { __mode = "k" })
function GiftsToPc.isGate(list, i, nameOf)
  if type(list) ~= "table" or type(i) ~= "number" then return false end
  local row, nextRow = list[i], list[i + 1]
  if not (type(row) == "table" and row.op == "readvar"
      and (row.var or (row.args and row.args[1])) == GiftsToPc.VAR_PARTYCOUNT) then
    return false
  end
  if not (type(nextRow) == "table" and nextRow.op == "ifequal"
      and (nextRow.value or (nextRow.args and nextRow.args[1])) == GiftsToPc.PARTY_LENGTH) then
    return false
  end
  local byList = cache[list]
  if byList and byList[i] ~= nil then return byList[i] end
  local answer = false
  for j = i + 2, #list do
    local r = list[j]
    if type(r) ~= "table" then break end
    local kind = giftKind(r, nameOf)
    if kind then answer = kind == "gift" break end
    if ENDS[r.op] then break end
  end
  byList = byList or {}
  byList[i] = answer
  cache[list] = byList
  return answer
end

local function boxes() return require("src.core.gen2.Boxes") end

function GiftsToPc.currentBox(save)
  local Boxes = boxes()
  local index = math.floor(tonumber(save and save.currentBox) or 1)
  return math.max(1, math.min(Boxes.NUM_BOXES, index))
end

-- Full party, room in the current box.
function GiftsToPc.applies(save)
  if type(save) ~= "table" then return false end
  if #(save.party or {}) < GiftsToPc.PARTY_LENGTH then return false end
  return not boxes().isFull(save, GiftsToPc.currentBox(save))
end

-- Runs `fn` with a party of five when GiftsToPc.applies; whatever it added
-- goes to the head of the current box (where SendMonIntoBox puts a catch)
-- and is returned after fn's own results as a list.
function GiftsToPc.withRoom(save, data, fn, ...)
  if not GiftsToPc.applies(save) then return { fn(...) }, nil end
  local party = save.party
  local five = {}
  for k = 1, GiftsToPc.PARTY_LENGTH - 1 do five[k] = party[k] end
  save.party = five
  local ok, results = pcall(function(...) return { fn(...) } end, ...)
  save.party = party
  if not ok then error(results, 0) end
  local sent = {}
  if #five >= GiftsToPc.PARTY_LENGTH then
    local box = boxes().box(save, GiftsToPc.currentBox(save))
    for k = GiftsToPc.PARTY_LENGTH, #five do
      local mon = five[k]
      boxes().enterBox(mon, data)
      table.insert(box, 1, mon)
      sent[#sent + 1] = mon
    end
  end
  return results, sent
end

-- The name the line prints: the nickname, else the species' name.
function GiftsToPc.name(data, mon)
  if type(mon) ~= "table" then return "" end
  if type(mon.nickname) == "string" and mon.nickname ~= "" then return mon.nickname end
  local def = data and data.pokemon and data.pokemon[mon.species]
  return (def and def.name) or tostring(mon.species or "")
end

return GiftsToPc
