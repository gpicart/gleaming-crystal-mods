-- The phone call about the Hyper Trainer (gpicart, 2026-12-15): the first
-- time he is there (CASUAL on and Whitney's PLAINBADGE, HyperTrainer.open),
-- Kris calls to say so, or Prof. Elm when Kris's number is not held (Kris
-- is Gleaming Rivals').  With Gleaming EVs installed the call names Mr.
-- Efficient too, who stands beside him on the same rule.  Once in a save.
--
--   Call.who(holds, contacts)   { key, contact } of the caller, or nil
--   Call.lines(key, efficient)  what the caller says
--   Call.script(key, efficient) rows, { textKey = text }
--
-- `holds(key)` answers whether "kris" or "elm" can call.  Pure.
local Call = {}

Call.KEY = "gleaming_ivs:call"
Call.ID = "goldenrod"
-- Steps between two tries, as Gleaming Moveset's mart calls.
Call.GAP = 64
-- Crystal's PHONE_ELM.
Call.ELM = 4
Call.CALLERS = { "kris", "elm" }

-- \n the second line, \v a scroll, \f a new box; 18 glyphs a line.
local OPEN = {
  kris = "Hi, it's KRIS!\fGuess what? A guy\nin GOLDENROD's\vPOKéMON CENTER\vdoes HYPER\vTRAINING!\f",
  elm = "Hello, {PLAYER}?\nIt's PROF.ELM.\fThere's a HYPER\nTRAINER in the\vGOLDENROD POKéMON\vCENTER now!\f",
}
local CAPS = "He sells BOTTLE\nCAPS and maxes\vyour POKéMON's\vIVs with them."
local BOTH = "\fAnd MR.EFFICIENT\nnext to him sets\vEVs just the way\vyou like them!"
local CLOSE = { kris = "\fSee you!", elm = "\fGood luck!" }

function Call.lines(key, efficient)
  if not OPEN[key] then return nil end
  return OPEN[key] .. CAPS .. (efficient and BOTH or "") .. CLOSE[key]
end

-- `contacts.kris` is Gleaming Rivals' phone index; Elm's is Crystal's.
function Call.who(holds, contacts)
  contacts = contacts or {}
  for _, key in ipairs(Call.CALLERS) do
    local contact = key == "elm" and Call.ELM or contacts[key]
    if contact and holds(key) then return { key = key, contact = contact } end
  end
  return nil
end

function Call.script(key, efficient)
  local textKey = ("%s:%s:%s"):format(Call.KEY, Call.ID, key)
  return { { op = "writetext", text = textKey }, { op = "end" } }, { [textKey] = Call.lines(key, efficient) }
end

return Call
