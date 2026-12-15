-- Cap and Laser in the phone (docs/dev/cap-laser-plan.md, pull request 5):
-- Gleaming Crystal's cart/runtime/RivalPhone.lua and rivals/Calls.lua, the
-- house's and the summit's lines left for later pull requests.
--
--   * the number: after the first battle against each, won or lost, he
--     gives it in a box of his own and the register jingle plays (no yes or
--     no).  A save already past that battle gets it on its next map, without
--     the box; so does one whose phone was full then, once there is room;
--   * the row: a contact of the engine's book ("CAP", "LASER"), with no
--     place during the story;
--   * calling him: with a tip waiting (src/Tips.lua), a greeting and the
--     tip; with none, a short line in character;
--   * he calls: while he has a tip waiting he is in Crystal's draw of
--     random callers (callerTime), and the call tells it;
--   * the number cannot be deleted (as Kris's).
--
-- Pure: the main file registers the contacts and runs the mod commands.
local CapLaserPhone = {}

CapLaserPhone.KEY = "gleaming_rivals:phone"
-- Contact ids and their indices in the phone book: past Kris (38) and Nora
-- (Gleaming House, 39), explicit so a save keeps them.
CapLaserPhone.ID = { cap = "PHONE_GLEAMING_CAP", laser = "PHONE_GLEAMING_LASER" }
CapLaserPhone.INDEX = { cap = 40, laser = 41 }
CapLaserPhone.KEYS = { "cap", "laser" }
CapLaserPhone.NAMES = { cap = "CAP", laser = "LASER" }
-- Event flags: the number given (past the scenes' 4700s).
CapLaserPhone.GIVEN_FLAG = { cap = 4720, laser = 4721 }
CapLaserPhone.ANYTIME = 7
-- Crystal's SFX_REGISTER_PHONE_NUMBER.
CapLaserPhone.SFX_REGISTER = 147
-- The mod commands: GIVE (the number after the first battle), CALL (the
-- player calls him, or he calls: what he says).
CapLaserPhone.GIVE = CapLaserPhone.KEY .. ":give"
CapLaserPhone.CALL = CapLaserPhone.KEY .. ":call"

-- Gleaming's lines, Crystal's way of writing names.
CapLaserPhone.LINES = {
  cap = {
    number = "Wait! Take my\nnumber.\fI'll call when I\nwant a rematch!",
    registered = "{PLAYER} registered\nCAP's number.",
    idle = "CAP here! What,\nmiss me already?\fI'm busy. Working\non a new trick!\fSee ya!",
  },
  laser = {
    number = "Here. My number.\fDon't call just to\nchat.\fI'll call you when\nI'm bored.",
    registered = "{PLAYER} registered\nLASER's number.",
    idle = "What? I said don't\ncall to chat.\fI'm training.\nDon't fall\vbehind.",
  },
}

function CapLaserPhone.keyOf(index)
  for key, i in pairs(CapLaserPhone.INDEX) do if i == index then return key end end
  return nil
end

local function k(key, name) return ("%s:%s:%s"):format(CapLaserPhone.KEY, key, name) end
CapLaserPhone.k = k

-- The contact row: `callerTime` ANYTIME while he has a tip to tell.
-- `look` = { sprite, palette (object palette row), colors (fn), class }: his
-- picture in the Pokégear's list (as he walks) and card (his battle pic).
function CapLaserPhone.contact(key, calling, look)
  look = look or {}
  return {
    index = CapLaserPhone.INDEX[key], name = CapLaserPhone.NAMES[key],
    calleeTime = CapLaserPhone.ANYTIME, calleeKey = k(key, "out"),
    callerTime = calling and CapLaserPhone.ANYTIME or 0, callerKey = k(key, "in"),
    sprite = look.sprite, spritePalette = look.palette, spriteColors = look.colors, trainerClass = look.class,
    spriteTag = look.colors and ("rivals:" .. key) or nil,
  }
end

-- The scripts and texts of `key`.  The number's script is called (scall)
-- from the first battle's tails: GIVE answers 1 when the number goes in now.
-- A call: CALL writes what he says into the `say` texts and answers 1 for
-- a tip (greeting, then the tip), 0 for his idle line.
function CapLaserPhone.scripts(key)
  local s, t = {}, {}
  local lines = CapLaserPhone.LINES[key]
  t[k(key, "number")] = lines.number
  t[k(key, "registered")] = lines.registered
  t[k(key, "idle")] = lines.idle
  s[k(key, "none")] = { { op = "end" } }
  s[k(key, "number")] = {
    { op = "modcommand", verb = CapLaserPhone.GIVE, args = { key } },
    { op = "iffalse", script = k(key, "none") },
    { op = "opentext" },
    { op = "writetext", text = k(key, "number") },
    { op = "promptbutton" },
    { op = "writetext", text = k(key, "registered") },
    { op = "playsound", id = CapLaserPhone.SFX_REGISTER },
    { op = "waitsfx" },
    { op = "waitbutton" },
    { op = "closetext" },
    { op = "end" },
  }
  s[k(key, "idle")] = { { op = "writetext", text = k(key, "idle") }, { op = "end" } }
  for _, way in ipairs({ "out", "in" }) do
    s[k(key, way)] = {
      { op = "modcommand", verb = CapLaserPhone.CALL, args = { key, way } },
      { op = "iffalse", script = k(key, "idle") },
      { op = "writetext", text = k(key, "greet") },
      { op = "promptbutton" },
      { op = "writetext", text = k(key, "tip") },
      { op = "end" },
    }
  end
  return s, t
end

-- Every script and text into the game's tables.
function CapLaserPhone.apply(data)
  data.gen2Scripts = data.gen2Scripts or {}
  data.gen2Text = data.gen2Text or {}
  for _, key in ipairs(CapLaserPhone.KEYS) do
    local s, t = CapLaserPhone.scripts(key)
    for name, rows in pairs(s) do data.gen2Scripts[name] = rows end
    for name, body in pairs(t) do data.gen2Text[name] = body end
  end
end

-- The rows that give `key`'s number, for the first battle's tails.
function CapLaserPhone.giveRow(key)
  return { op = "scall", script = k(key, "number") }
end

-- The number into the phone: `has(index)`, `add(index)` (true when it
-- went in), `given`/`setGiven`.  Answers true when it went in now.
function CapLaserPhone.give(key, deps)
  local index = CapLaserPhone.INDEX[key]
  if deps.has(index) then
    deps.setGiven(key)
    return false
  end
  if deps.add(index) then
    deps.setGiven(key)
    return true
  end
  return false
end

return CapLaserPhone
