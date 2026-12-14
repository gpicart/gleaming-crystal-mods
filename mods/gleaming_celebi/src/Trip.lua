-- The shrine again: when Celebi takes the player to the past
-- (docs/dev/celebi-plan.md, decision 4 and pull request 3).
--
-- The trip opens at the Ilex Forest shrine once its own event is done (the
-- GS Ball placed there, Celebi met), with a Celebi leading the party, any
-- Celebi, caught or traded, and CELEBI EVENT on.  Once Giovanni is beaten
-- (pull request 4 writes the mod's save key "trip" = "won") it stays shut.
--
--   Trip.open(env)        env = { on, party, placed, celebiCaught, trip }
--   Trip.leads(party)     a Celebi, not an egg, first in the party
--
-- Pure: main.lua reads the game and puts the answer in the script.
local Trip = {}

Trip.SPECIES = "CELEBI"
-- The mod's save: "placed" (the shrine's ball placed, seen by this mod) and
-- "trip" (nil, "lost" or "won", written by the cave's battle).
Trip.PLACED, Trip.TRIP = "placed", "trip"
Trip.WON = "won"

local function speciesOf(mon)
  if type(mon) ~= "table" then return nil end
  local s = mon.species
  if type(s) == "table" then s = s.id or s.name end
  return s and tostring(s):upper() or nil
end

function Trip.leads(party)
  local first = type(party) == "table" and party[1] or nil
  if type(first) ~= "table" or first.isEgg then return false end
  return speciesOf(first) == Trip.SPECIES
end

-- The shrine's own event is done: this mod saw the ball placed, or
-- Crystal's own record says Celebi was caught there (a save from before
-- this mod, or converted from the 3DS Virtual Console).
function Trip.placed(env)
  env = env or {}
  return env.placed == true or env.celebiCaught == true
end

function Trip.open(env)
  env = env or {}
  if not env.on then return false end
  if env.trip == Trip.WON then return false end
  if not Trip.placed(env) then return false end
  return Trip.leads(env.party)
end

return Trip
