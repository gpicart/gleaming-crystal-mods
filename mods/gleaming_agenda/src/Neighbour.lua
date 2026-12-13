-- The neighbour (docs/dev/events-plan.md, decision 7; gleaming_agenda
-- PR 5): the protagonist the player did not choose, at home in the
-- player's neighbour's house in New Bark Town.  KRIS for a player who is
-- the boy, CHRIS for one who is the girl, with that protagonist's own
-- walking sprite from the player's ROM.
--
-- The first talk is the introduction and the number, asked as Crystal's
-- trainers ask (yes or no); the number cannot be deleted and keeps a slot
-- of the phone's ten for itself, as Mom's and Elm's do.  Afterwards, at
-- home and on the phone, a line that follows the badges.
--
--   Neighbour.who(gender)          { name, sprite } of the one not chosen
--   Neighbour.tier(johto, kanto, champion)
--                                  which line: "start", "goldenrod",
--                                  "ecruteak", "rage", "league", "champion",
--                                  "silver"
--   Neighbour.contact(gender)      the phone contact record
--   Neighbour.apply(data, gender)  the object in the house, its scripts and
--                                  texts (again on each call: the sprite and
--                                  the name follow the save's player)
--
-- Pure but for the game's data tables `apply` writes.
local Neighbour = {}

Neighbour.MAP = "PLAYERS_NEIGHBORS_HOUSE"
-- The lower right stool, beside the table, facing it (left).
Neighbour.X, Neighbour.Y = 5, 4
Neighbour.STANDING_LEFT = 8
Neighbour.TAG = "gleaming_agenda:neighbour"
Neighbour.KEY = "gleaming_agenda:neighbour"
-- The mod command the house's script asks: 0 before the number is given,
-- else the line's number (Neighbour.TIERS).
Neighbour.STATE = "gleaming_agenda:neighbour_state"
-- The contact's id and its index in the phone book: explicit, so a save
-- keeps it whatever other mods add.
Neighbour.PHONE_ID = "PHONE_GLEAMING_NEIGHBOUR"
Neighbour.PHONE_INDEX = 38
-- Crystal's SFX_REGISTER_PHONE_NUMBER and askforphonenumber's answers.
Neighbour.SFX_REGISTER = 147
Neighbour.CONTACTS_FULL, Neighbour.REFUSED = 1, 2

Neighbour.WHO = {
  male = { name = "KRIS", sprite = "SPRITE_KRIS" },
  female = { name = "CHRIS", sprite = "SPRITE_CHRIS" },
}

function Neighbour.who(gender)
  return Neighbour.WHO[gender == "female" and "female" or "male"]
end

Neighbour.TIERS = { "start", "goldenrod", "ecruteak", "rage", "league", "champion", "silver" }

function Neighbour.tier(johto, kanto, champion)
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
Neighbour.TEXT = {
  intro = "Oh, hi! You're\n{PLAYER}, right?\fI'm %NAME%. I just\nmoved in next door.\f"
    .. "I keep a diary of\nwhat goes on in\vJohto every week.\f"
    .. "Want my number?\nI'll call you when\vsomething's up!",
  registered = "{PLAYER} registered\n%NAME%'s number.",
  thanks = "Talk to you soon!",
  refused = "Oh… OK. Come back\nif you change\vyour mind!",
  full = "Your phone's full?\nCome back when\vyou have room!",
  start = "I'm writing down\neverything that\vhappens in Johto!",
  goldenrod = "Goldenrod's huge,\nright? There are\vbargains in the\vUnderground on\vMondays!",
  ecruteak = "The Burned Tower\nin Ecruteak gives\vme the creeps…",
  rage = "They say a red\nGyarados showed\vup at the Lake of\vRage!",
  league = "Eight badges! The\nLeague is next.\fI'll cheer for you\nfrom here!",
  champion = "You're the\nChampion! Kanto's\vnext, isn't it?",
  silver = "All sixteen\nbadges… Is there\vanyone left?\fMt. Silver,\nmaybe…",
}

function Neighbour.contact(gender)
  return {
    index = Neighbour.PHONE_INDEX, name = Neighbour.who(gender).name, map = Neighbour.MAP,
    calleeTime = 7, calleeKey = Neighbour.KEY .. ":callee", callerTime = 0,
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
function Neighbour.scripts(phone)
  local K = Neighbour.KEY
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
    { op = "ifequal", value = Neighbour.CONTACTS_FULL, script = t("full") },
    { op = "ifequal", value = Neighbour.REFUSED, script = t("refused") },
    { op = "writetext", text = t("registered") },
    { op = "playsound", id = Neighbour.SFX_REGISTER },
    { op = "waitsfx" },
    { op = "promptbutton" },
    { op = "writetext", text = t("thanks") },
  })
  local rows = { { op = "faceplayer" }, { op = "opentext" }, { op = "modcommand", verb = Neighbour.STATE },
    { op = "ifequal", value = 0, script = t("intro") } }
  local callee = { { op = "modcommand", verb = Neighbour.STATE } }
  for i, name in ipairs(Neighbour.TIERS) do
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

function Neighbour.apply(data, gender)
  local maps = data and data.gen2Maps
  maps = maps and (maps.maps or maps)
  local def = maps and maps[Neighbour.MAP]
  if type(def) ~= "table" then return false end
  local who = Neighbour.who(gender)
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for name, body in pairs(Neighbour.TEXT) do
    data.gen2Text[Neighbour.KEY .. ":" .. name] = (body:gsub("%%NAME%%", who.name))
  end
  for k, rows in pairs(Neighbour.scripts(Neighbour.PHONE_INDEX)) do data.gen2Scripts[k] = rows end
  def.objects = def.objects or {}
  local object
  for _, o in ipairs(def.objects) do
    if o.gleamingAgenda == Neighbour.TAG then object = o end
  end
  if not object then
    object = {
      type = 0, movement = Neighbour.STANDING_LEFT, x = Neighbour.X, y = Neighbour.Y,
      radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0, eventFlag = 0xFFFF,
      scriptKey = Neighbour.KEY, index = nextIndex(def), gleamingAgenda = Neighbour.TAG,
    }
    table.insert(def.objects, object)
  end
  object.sprite = who.sprite
  return true
end

return Neighbour
