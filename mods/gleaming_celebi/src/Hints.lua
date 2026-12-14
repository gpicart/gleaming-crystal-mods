-- Gleaming Celebi's hints (docs/dev/celebi-plan.md, decision 11), each
-- only when its mod is installed: main.lua asks `mod.find` once the game is
-- ready and hands the exports here.
--
--   Gleaming Agenda    two GUIDE entries ("Celebi" from the Hall of Fame,
--                      "The shrine again" once a Celebi is caught) and two
--                      calls, rung by Gleaming Rivals' Kris (the receptionist
--                      has something for you; the shrine)
--   Gleaming Records   a CELEBI mark on RECORDS 2 (Giovanni beaten in the
--                      past), and Celebi counted by the Pokedex mark and
--                      COMPLETION's Pokedex row while CELEBI EVENT is on
--
-- `deps` = { stage() (src/Progress.lua's stage now), trip() (the trip's
-- outcome: nil, "lost" or "won"), enabled() }.
local Progress = require((...):gsub("Hints$", "Progress"))

local Hints = {}

Hints.ID = "gleaming_celebi"

Hints.GUIDE_BALL = {
  "Since you entered the Hall of Fame, the receptionist of Goldenrod's Pokemon Center has something "
    .. "for you: she calls you back as you head for the door.",
  "It is the GS BALL, a Poke Ball nobody can open. Show it to Kurt in Azalea Town: he keeps it a day "
    .. "to study it.",
  "Come back the next day. Kurt waits outside his house, hands the ball back and says Ilex Forest is "
    .. "restless.",
  "Take the GS BALL to the little shrine in the middle of Ilex Forest. Save first: what wakes there "
    .. "comes only once.",
}

Hints.GUIDE_AGAIN = {
  "Celebi travels through time. With a Celebi leading your party, go back to the Ilex Forest shrine.",
  "It takes you three years back, to Route 22, the day Team Rocket fell, and then to a cave where its "
    .. "boss waits for a call.",
  "Lose and Celebi brings you back before the trip, your party healed: try again whenever you like. "
    .. "Win, and it is over for good.",
}

Hints.CALL_BALL = {
  "Hey, it's me! Congratulations on the Hall of Fame!",
  "The receptionist at Goldenrod's Pokemon Center asked me about you. She has something to give you. "
    .. "Go see her!",
}

Hints.CALL_AGAIN = {
  "Hey, it's me! You caught Celebi? Amazing!",
  "They say Celebi travels through time. What if you took it back to the Ilex Forest shrine?",
}

-- The GUIDE's and the calls' conditions, from the stage.
function Hints.ballGuide(stage) return Progress.atLeast(stage, "ball") end
function Hints.againGuide(stage) return Progress.atLeast(stage, "again") end
-- The first call: only while the ball still waits at the receptionist.
function Hints.ballCall(stage) return stage == "ball" end
-- The second: a Celebi caught and the trip never tried.
function Hints.againCall(stage, trip) return stage == "again" and trip == nil end

-- Adds the entries to Gleaming Agenda's registry `a` (API 1).  Answers how
-- many were added.
function Hints.agenda(a, deps)
  if not (a and a.API == 1 and type(a.add) == "function") then return 0 end
  local n = 0
  local function add(spec) if a.add(spec) then n = n + 1 end end
  add({ id = Hints.ID .. ".guide", kind = "guide", title = "Celebi", pages = Hints.GUIDE_BALL,
    shown = function() return Hints.ballGuide(deps.stage()) end })
  add({ id = Hints.ID .. ".guide_again", kind = "guide", title = "The shrine again", pages = Hints.GUIDE_AGAIN,
    shown = function() return Hints.againGuide(deps.stage()) end })
  add({ id = Hints.ID .. ".call_ball", kind = "call", when = function() return Hints.ballCall(deps.stage()) end,
    lines = Hints.CALL_BALL })
  add({ id = Hints.ID .. ".call_again", kind = "call",
    when = function() return Hints.againCall(deps.stage(), deps.trip()) end, lines = Hints.CALL_AGAIN })
  return n
end

-- Gleaming Records' mark and Celebi in its Pokedex counts.  Answers how
-- many of the two took.
function Hints.records(r, deps)
  if type(r) ~= "table" then return 0 end
  local n = 0
  local addMark = r.addMark or r.registerMark
  if type(addMark) == "function" and addMark({ key = "celebi", label = "Celebi", after = "hoOh",
    met = function() return deps.trip() == "won" end }) then
    n = n + 1
  end
  if type(r.countEventSpecies) == "function" and r.countEventSpecies(Progress.SPECIES, deps.enabled) then
    n = n + 1
  end
  return n
end

return Hints
