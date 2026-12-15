-- The call that tells the player the house is for sale (gpicart
-- 2026-12-15: "there's no call telling you the agent is there to sell you
-- the house in Goldenrod").  Ported from Gleaming Crystal's own
-- (gpicart/gleaming-crystal, cart/runtime/Announce.lua, "house": at four
-- badges Lyra, or Elm, says a friend sells houses at Goldenrod's Dept.
-- Store and has one in Cherrygrove).
--
--   * once in a save, the first time Nora is at her desk (the option
--     HOUSE on and four badges) while the house is not owned;
--   * said by Kris (Gleaming Rivals', with their number held), else by
--     Elm (Crystal's PHONE_ELM, the player's from the start);
--   * a house already owned when it would ring counts as told, silently.
--
--   SaleCall.due(here, owned, told)   whether the call should ring now
--   SaleCall.moot(owned, told)        whether it is told without ringing
--   SaleCall.who(holds, contacts)     { key, contact, lines }, or nil
--   SaleCall.script(who)              rows, { key = text }
--
-- `holds(key)` answers whether "kris" or "elm" can call; `contacts` =
-- { kris = index } (Gleaming Rivals').  The told mark lives in the mod's
-- save, key "saleCall".  Pure.
local SaleCall = {}

SaleCall.KEY = "gleaming_house:sale_call"
SaleCall.SAVE = "saleCall"
-- Crystal's PHONE_ELM.
SaleCall.ELM = 4
SaleCall.CALLERS = { "kris", "elm" }

-- \n the second line, \v a scroll, \f a new box; 18 letters a line.
SaleCall.LINES = {
  kris = "Hi, {PLAYER}! It's\nKRIS.\fA friend of my\nmom's sells houses\vat GOLDENROD's\vDEPT.STORE.\f"
    .. "She has one in\nCHERRYGROVE. Go\vand see her!",
  elm = "Hello, {PLAYER}!\nIt's PROF.ELM.\fA friend of mine\nsells houses at\vGOLDENROD's\vDEPT.STORE.\f"
    .. "She has one in\nCHERRYGROVE. Go\vand see her!",
}

function SaleCall.due(here, owned, told)
  return here == true and not owned and not told
end

function SaleCall.moot(owned, told)
  return owned == true and not told
end

function SaleCall.who(holds, contacts)
  contacts = contacts or {}
  for _, key in ipairs(SaleCall.CALLERS) do
    local contact = key == "elm" and SaleCall.ELM or contacts[key]
    if contact and holds(key) then return { key = key, contact = contact, lines = SaleCall.LINES[key] } end
  end
  return nil
end

function SaleCall.script(who)
  local key = SaleCall.KEY .. ":" .. who.key
  return { { op = "writetext", text = key }, { op = "end" } }, { [key] = who.lines }
end

return SaleCall
