-- The info key items (docs/dev/helpers-plan.md, section 5, gleaming_unlocks
-- PR 1): which item opens what, who gives it, and the rule every screen
-- asks.  Pure; tested without LOVE (tests/unlocks_test.lua).
--
--   Unlocks.has(save, id, all)   the item is in the bag, or INFO is ALL
--   Unlocks.owed(save, isSet)    the items a save is owed: the giver's
--                                event is set and the bag lacks the item
--   Unlocks.item(template, row)  the item's record
--
-- Nothing is stored but the items themselves: a save that loses this mod
-- keeps eight key items that do nothing.
local Unlocks = {}

-- The template the records copy: a key item that cannot be tossed, sold or
-- used (the S.S.TICKET).
Unlocks.TEMPLATE = "S_S_TICKET"

-- Story order.  `event` is the Crystal event the giver's script sets right
-- before the gift: the leader's TM (pokecrystal constants/event_flags.asm),
-- and for Elm the S.S.TICKET.  `intro` is the giver's line before the item,
-- `after` the line after it (Crystal's text: \n the second line, \v a
-- scroll, \f a new box).
Unlocks.ITEMS = {
  { id = "TM_RADAR", name = "TM RADAR", giver = "BUGSY", event = "EVENT_GOT_TM49_FURY_CUTTER",
    description = "Lists the TMs you<NEXT>are missing.",
    intro = "Here, take this\nradar too!",
    after = "It lists the TMs\nyou're missing,\vand where to find\nthem!" },
  { id = "STAT_SCOPE", name = "STAT SCOPE", giver = "WHITNEY", event = "EVENT_GOT_TM45_ATTRACT",
    description = "Shows IVs and EVs<NEXT>in the summary.",
    intro = "Oh, and this too!\nIt's my old scope!",
    after = "It shows your\nPOKéMON's IVs and\vEVs in their\nsummary. Cute!" },
  { id = "EVO_CHIP", name = "EVO CHIP", giver = "MORTY", event = "EVENT_GOT_TM30_SHADOW_BALL",
    description = "POKéDEX shows how<NEXT>POKéMON evolve.",
    intro = "Take this chip as\nwell.",
    after = "Your POKéDEX will\nnow see how each\vPOKéMON evolves." },
  { id = "MOVE_JOURNAL", name = "MOVE JOURNAL", giver = "CHUCK", event = "EVENT_GOT_TM01_DYNAMICPUNCH",
    description = "For relearning<NEXT>forgotten moves.",
    intro = "Wahahah! Take my\ntraining journal!",
    after = "With it, your\nPOKéMON can\vrelearn moves\nthey forgot!" },
  { id = "NAV_ANTENNA", name = "NAV ANTENNA", giver = "JASMINE", event = "EVENT_GOT_TM23_IRON_TAIL",
    description = "Lets the DEXNAV<NEXT>call POKéMON.",
    intro = "...And please take\nthis antenna.",
    after = "Your DEXNAV can\nnow call POKéMON\vout to you." },
  { id = "TYPE_PRISM", name = "TYPE PRISM", giver = "PRYCE", event = "EVENT_GOT_TM16_ICY_WIND",
    description = "Shows the type of<NEXT>HIDDEN POWER.",
    intro = "This prism is\nyours as well.",
    after = "It reveals the\ntype of HIDDEN\vPOWER." },
  { id = "MOVE_CHIP", name = "MOVE CHIP", giver = "CLAIR", event = "EVENT_GOT_TM24_DRAGONBREATH",
    description = "POKéDEX lists all<NEXT>moves learned.",
    intro = "And take this.\nYou earned it.",
    after = "Your POKéDEX will\nlist every move a\vPOKéMON learns." },
  { id = "NAV_BOOSTER", name = "NAV BOOSTER", giver = "ELM", event = "EVENT_GOT_SS_TICKET_FROM_ELM",
    description = "DEXNAV calls make<NEXT>chains.",
    intro = "And one more\nthing, {PLAYER}!",
    after = "It boosts your\nDEXNAV so calls\vcan build chains!" },
}
Unlocks.BY_ID = {}
for _, row in ipairs(Unlocks.ITEMS) do Unlocks.BY_ID[row.id] = row end

-- Whether the save's bag holds `id`.
function Unlocks.owned(save, id)
  local inv = type(save) == "table" and save.inventory
  return type(inv) == "table" and (tonumber(inv[id]) or 0) > 0
end

-- Whether a screen shows what `id` opens: the item, or INFO ALL (`all`).
-- An id this mod does not know is open.
function Unlocks.has(save, id, all)
  if not Unlocks.BY_ID[id] then return true end
  return all == true or Unlocks.owned(save, id)
end

-- The items a save is owed, in story order.  `isSet(eventName)` reads an
-- event flag by its Crystal name.
function Unlocks.owed(save, isSet)
  local out = {}
  if type(save) ~= "table" or type(isSet) ~= "function" then return out end
  for _, row in ipairs(Unlocks.ITEMS) do
    if not Unlocks.owned(save, row.id) and isSet(row.event) then out[#out + 1] = row.id end
  end
  return out
end

-- The item's record: the template's attributes, its own id, name and words.
function Unlocks.item(template, row)
  local out = {}
  for k, v in pairs(template or {}) do
    if k ~= "index" and k ~= "source" then out[k] = v end
  end
  out.id, out.name, out.description, out.price = row.id, row.name, row.description, 0
  out.pocket = "KEY_ITEM"
  out.fieldMenu = out.fieldMenu or "ITEMMENU_NOUSE"
  out.battleMenu = "ITEMMENU_NOUSE"
  out.canToss, out.canSelect = false, false
  return out
end

return Unlocks
