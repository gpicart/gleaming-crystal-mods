-- The phone call about Mr. Efficient (gpicart, 2026-12-15), only when
-- Gleaming IVs is not installed (its call about the Hyper Trainer names
-- him): the first time he is there (src/Efficient.lua, Efficient.open),
-- Kris calls to say so, or Prof. Elm when Kris's number is not held (Kris
-- is Gleaming Rivals').  Once in a save.  Pure.
local Call = {}

Call.KEY = "gleaming_evs:call"
Call.ID = "goldenrod"
Call.GAP = 64
Call.ELM = 4 -- Crystal's PHONE_ELM
Call.CALLERS = { "kris", "elm" }

-- \n the second line, \v a scroll, \f a new box; 18 glyphs a line.
Call.LINES = {
  kris = "Hi, it's KRIS!\fGuess what? A guy\nin GOLDENROD's\vPOKéMON CENTER\v"
    .. "sets EVs just\vthe way you like!\fHe's MR.EFFICIENT.\nSee you!",
  elm = "Hello, {PLAYER}?\nIt's PROF.ELM.\fMR.EFFICIENT in\nthe GOLDENROD\vPOKéMON CENTER\v"
    .. "sets EVs just\vthe way you like!\fGood luck!",
}

-- `holds(key)`: whether "kris" or "elm" can call; `contacts.kris` is
-- Gleaming Rivals' phone index.  { key, contact } or nil.
function Call.who(holds, contacts)
  contacts = contacts or {}
  for _, key in ipairs(Call.CALLERS) do
    local contact = key == "elm" and Call.ELM or contacts[key]
    if contact and holds(key) then return { key = key, contact = contact } end
  end
  return nil
end

function Call.script(key)
  local textKey = ("%s:%s:%s"):format(Call.KEY, Call.ID, key)
  return { { op = "writetext", text = textKey }, { op = "end" } }, { [textKey] = Call.LINES[key] }
end

return Call
