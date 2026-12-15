-- Kris, the first rival (docs/dev/rivals-plan.md): the protagonist the
-- player did not choose.  KRIS for a player who is the boy, CHRIS for one
-- who is the girl, with that protagonist's own walking sprite from the
-- player's ROM.  An optimistic rival who cheers the player on.
--
-- This file: Kris at home, in the player's neighbour's house in New Bark
-- Town.  The number is asked as Crystal's trainers ask (yes or no) the
-- first time (Elm's lab gives it in a later pull request; the house stays
-- the way in for a save that is already past the lab).  It cannot be
-- deleted.  Afterwards, at home and on the phone, a line that follows the
-- badges.
--
--   Kris.who(gender)          { name, sprite } of the one not chosen
--   Kris.tier(johto, kanto, champion)
--                             which line: "start", "goldenrod", "ecruteak",
--                             "rage", "league", "champion", "silver"
--   Kris.contact(gender)      the phone contact record
--   Kris.apply(data, gender)  the object in the house, its scripts and texts
--                             (again on each call: the sprite and the name
--                             follow the save's player)
--
-- Pure but for the game's data tables `apply` writes.
local Kris = {}

Kris.MAP = "PLAYERS_NEIGHBORS_HOUSE"
-- The lower right stool, beside the table, facing it (left).
Kris.X, Kris.Y = 5, 4
Kris.STANDING_LEFT = 8
-- The house object's event flag: set while Kris is away (before Elm's lab,
-- and in the lab until the battle).  Past Crystal's 2048, beside the lab's
-- (src/Lab.lua).
Kris.FLAG_AWAY = 4603
Kris.TAG = "gleaming_rivals:kris"
Kris.KEY = "gleaming_rivals:kris"
-- The mod command the house's script asks: 0 before the number is given,
-- else the line's number (Kris.TIERS).
Kris.STATE = "gleaming_rivals:kris_state"
-- The contact's id and its index in the phone book: explicit, so a save
-- keeps it whatever other mods add.
Kris.PHONE_ID = "PHONE_GLEAMING_KRIS"
Kris.PHONE_INDEX = 38
-- Crystal's SFX_REGISTER_PHONE_NUMBER and askforphonenumber's answers.
Kris.SFX_REGISTER = 147
Kris.CONTACTS_FULL, Kris.REFUSED = 1, 2

Kris.WHO = {
  male = { name = "KRIS", sprite = "SPRITE_KRIS", class = "KRIS" },
  female = { name = "CHRIS", sprite = "SPRITE_CHRIS", class = "CHRIS" },
}

function Kris.who(gender)
  return Kris.WHO[gender == "female" and "female" or "male"]
end

Kris.TIERS = { "start", "goldenrod", "ecruteak", "rage", "league", "champion", "silver" }

function Kris.tier(johto, kanto, champion)
  johto, kanto = johto or 0, kanto or 0
  if johto + kanto >= 16 then return "silver" end
  if champion then return "champion" end
  if johto >= 8 then return "league" end
  if johto >= 6 then return "rage" end
  if johto >= 4 then return "ecruteak" end
  if johto >= 2 then return "goldenrod" end
  return "start"
end

-- Crystal's text: \n the second line, \v scrolls on, \f a new box.
-- %NAME% is the neighbour's name.
Kris.TEXT = {
  intro = "Hi! You're\n{PLAYER}, right?\fI'm %NAME%! I live\nright next door!\f"
    .. "We're both just\nstarting out!\vLet's cheer each\vother on!\f"
    .. "Here, take my\nnumber! I'll call\vwhen something's\vup!",
  registered = "{PLAYER} registered\n%NAME%'s number.",
  thanks = "Go for it,\n{PLAYER}! You've\vgot this!",
  refused = "Aw, OK! Come back\nany time. I'll be\vcheering for you!",
  full = "Your phone's full?\nNo worries! Come\vback when you've\vgot room!",
  start = "The first badge is\nin Violet City!\fFALKNER uses bird\nPOKéMON. You can\vdo it!",
  goldenrod = "Two badges\nalready? Awesome!\fGoldenrod's huge.\nDon't get lost in\vthe Underground!",
  ecruteak = "Four badges! The\nBurned Tower gives\vme the creeps, but\vyou're braver!",
  rage = "Six badges! They\nsay a red GYARADOS\vshowed up at the\vLake of Rage!",
  league = "Eight badges! The\nLeague's next!\fI just know you'll\nwin, {PLAYER}!",
  champion = "You're the\nChampion! I knew\vit!\fKanto's next,\nright? Go get 'em!",
  silver = "All sixteen\nbadges… You're\vamazing!\fThey say someone\nwaits on top of\vMt. Silver…",
}

function Kris.contact(gender)
  return {
    index = Kris.PHONE_INDEX, name = Kris.who(gender).name, map = Kris.MAP,
    -- The picture in the Pokégear's list and card (gleaming_pokegear).
    sprite = Kris.who(gender).sprite, trainerClass = Kris.who(gender).class,
    calleeTime = 7, calleeKey = Kris.KEY .. ":callee", callerTime = 0,
  }
end

local function nextIndex(def)
  local n = 0
  for _, o in ipairs(def.objects or {}) do
    if (o.index or 0) > n then n = o.index end
  end
  return n + 1
end

-- The scripts: the house's (introduction and number, then the line) and the
-- phone's callee (the line).  `phone` is the contact's index.
function Kris.scripts(phone)
  local K = Kris.KEY
  local function t(name) return K .. ":" .. name end
  local s = {}
  local function close(rows)
    rows[#rows + 1] = { op = "waitbutton" }
    rows[#rows + 1] = { op = "closetext" }
    rows[#rows + 1] = { op = "end" }
    return rows
  end
  s[t("refused")] = close({ { op = "writetext", text = t("refused") } })
  s[t("full")] = close({ { op = "writetext", text = t("full") } })
  s[t("intro")] = close({
    { op = "writetext", text = t("intro") },
    { op = "askforphonenumber", args = { phone } },
    { op = "ifequal", value = Kris.CONTACTS_FULL, script = t("full") },
    { op = "ifequal", value = Kris.REFUSED, script = t("refused") },
    { op = "writetext", text = t("registered") },
    { op = "playsound", id = Kris.SFX_REGISTER },
    { op = "waitsfx" },
    { op = "promptbutton" },
    { op = "writetext", text = t("thanks") },
  })
  local rows = { { op = "faceplayer" }, { op = "opentext" }, { op = "modcommand", verb = Kris.STATE },
    { op = "ifequal", value = 0, script = t("intro") } }
  local callee = { { op = "modcommand", verb = Kris.STATE } }
  for i, name in ipairs(Kris.TIERS) do
    s[t("line:" .. name)] = close({ { op = "writetext", text = t(name) } })
    s[t("call:" .. name)] = { { op = "writetext", text = t(name) }, { op = "end" } }
    rows[#rows + 1] = { op = "ifequal", value = i, script = t("line:" .. name) }
    callee[#callee + 1] = { op = "ifequal", value = i, script = t("call:" .. name) }
  end
  rows[#rows + 1] = { op = "sjump", script = t("line:start") }
  callee[#callee + 1] = { op = "sjump", script = t("call:start") }
  s[K] = rows
  s[t("callee")] = callee
  return s
end

function Kris.apply(data, gender)
  local maps = data and data.gen2Maps
  maps = maps and (maps.maps or maps)
  local def = maps and maps[Kris.MAP]
  if type(def) ~= "table" then return false end
  local who = Kris.who(gender)
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for name, body in pairs(Kris.TEXT) do
    data.gen2Text[Kris.KEY .. ":" .. name] = (body:gsub("%%NAME%%", who.name))
  end
  for k, rows in pairs(Kris.scripts(Kris.PHONE_INDEX)) do data.gen2Scripts[k] = rows end
  def.objects = def.objects or {}
  local object
  for _, o in ipairs(def.objects) do
    if o.gleamingAgenda == Kris.TAG then object = o end
  end
  if not object then
    object = {
      type = 0, movement = Kris.STANDING_LEFT, x = Kris.X, y = Kris.Y,
      radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0, eventFlag = Kris.FLAG_AWAY,
      scriptKey = Kris.KEY, index = nextIndex(def), gleamingAgenda = Kris.TAG,
    }
    table.insert(def.objects, object)
  end
  object.sprite = who.sprite
  object.eventFlag = Kris.FLAG_AWAY
  return true
end

return Kris
