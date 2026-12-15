-- The two phone calls about the TMs on sale (gpicart, 2026-12-15):
--
--   * "marts": once Falkner is beaten, the POKé MARTs sell TMs and each
--     leader beaten opens the TMs of that town's mart (src/Places.lua);
--   * "goldenrod": with the eight Johto badges, ICE BEAM, THUNDERBOLT and
--     FLAMETHROWER are on Goldenrod's TM floor;
--   * "egg5" and "egg8": the egg-move tutor on Route 34 (src/EggTutor.lua)
--     teaches moves of up to 80 power from five Johto badges, any from
--     eight (the power rule, Places.powerCap; "egg5" is skipped once the
--     player already has eight).
--
-- Each call is said once in a save, by the first caller whose number is
-- held: Cap, then Elm for "marts" and "egg5"; Kris, then Elm for
-- "goldenrod"; Elm for "egg8".  Cap
-- and Kris are Gleaming Rivals' (only with that mod); Elm's number is the
-- player's from the start.
--
--   MartCalls.due(has, told)    the first call due and not told, or nil
--   MartCalls.who(call, holds)  { contact, lines } of its caller, or nil
--
-- `has(region, name, position)` answers a badge (Places.badges);
-- `holds(key)` whether "cap", "kris" or "elm" can call.  Pure.
local MartCalls = {}

MartCalls.KEY = "gleaming_moveset:call"
-- Steps between two tries (and after a call), as Gleaming Agenda's.
MartCalls.GAP = 64
-- Crystal's PHONE_ELM.
MartCalls.ELM = 4

-- \n the second line, \v a scroll, \f a new box; 18 glyphs a line.
MartCalls.CALLS = {
  {
    id = "marts",
    badges = { { "johto", "ZEPHYR", 1 } },
    callers = { "cap", "elm" },
    lines = {
      cap = "Hey, it's CAP!\fGuess what? The\nPOKé MARTs sell\vTMs now!\f"
        .. "Beat a GYM LEADER\nand that town's\vMART opens its\vTMs. Later!",
      elm = "Hello, {PLAYER}?\nIt's PROF.ELM.\fYou won a BADGE!\nPOKé MARTs sell\vTMs to trainers\vlike you now.\f"
        .. "Each LEADER you\nbeat opens the\vTMs of that\vtown's MART.",
    },
  },
  {
    id = "egg5",
    johto = 5,
    below = 8,
    callers = { "cap", "elm" },
    lines = {
      cap = "Hey, it's CAP!\fFive BADGES, huh?\fThe tutor in the\nROUTE 34 DAY-CARE\vhouse can teach\vstronger EGG\vmoves now!\f"
        .. "Later!",
      elm = "Hello, {PLAYER}?\nIt's PROF.ELM.\fFive BADGES! The\nEGG-move tutor in\vROUTE 34's DAY-\vCARE house can\f"
        .. "teach stronger\nmoves now.",
    },
  },
  {
    id = "goldenrod",
    johto = 8,
    callers = { "kris", "elm" },
    lines = {
      kris = "Eight BADGES! Way\nto go!\fGOLDENROD DEPT.\nSTORE has new TMs\von the 5th floor:\f"
        .. "ICE BEAM,\nTHUNDERBOLT and\vFLAMETHROWER!",
      elm = "Hello, {PLAYER}?\nIt's PROF.ELM.\fEight BADGES! I'm\nso proud of you.\f"
        .. "GOLDENROD DEPT.\nSTORE has new TMs\von the 5th floor:\f"
        .. "ICE BEAM,\nTHUNDERBOLT and\vFLAMETHROWER!",
    },
  },
  {
    id = "egg8",
    johto = 8,
    callers = { "elm" },
    lines = {
      elm = "Hello, {PLAYER}?\nIt's PROF.ELM.\fOne more thing!\nThe EGG-move tutor\von ROUTE 34 can\vteach any EGG move\f"
        .. "now. Have fun!",
    },
  },
}

local JOHTO = {
  { "johto", "ZEPHYR", 1 }, { "johto", "HIVE", 2 }, { "johto", "PLAIN", 3 }, { "johto", "FOG", 4 },
  { "johto", "MINERAL", 5 }, { "johto", "STORM", 6 }, { "johto", "GLACIER", 7 }, { "johto", "RISING", 8 },
}

function MartCalls.isDue(call, has)
  for _, b in ipairs(call.badges or {}) do
    if not has(b[1], b[2], b[3]) then return false end
  end
  if call.johto or call.below then
    local n = 0
    for _, b in ipairs(JOHTO) do if has(b[1], b[2], b[3]) then n = n + 1 end end
    if call.johto and n < call.johto then return false end
    if call.below and n >= call.below then return false end
  end
  return true
end

function MartCalls.due(has, told)
  if type(has) ~= "function" then return nil end
  for _, call in ipairs(MartCalls.CALLS) do
    if not (told or {})[call.id] and MartCalls.isDue(call, has) then return call end
  end
  return nil
end

-- `contacts` = { cap = index, kris = index } (Gleaming Rivals'); Elm's is
-- Crystal's.
function MartCalls.who(call, holds, contacts)
  contacts = contacts or {}
  for _, key in ipairs(call and call.callers or {}) do
    local contact = key == "elm" and MartCalls.ELM or contacts[key]
    if contact and holds(key) then return { key = key, contact = contact, lines = call.lines[key] } end
  end
  return nil
end

-- The call's script (run inside the phone's ring) and its text:
-- rows, { key = text }.
function MartCalls.script(call, who)
  local key = ("%s:%s:%s"):format(MartCalls.KEY, call.id, who.key)
  return { { op = "writetext", text = key }, { op = "end" } }, { [key] = who.lines }
end

return MartCalls
