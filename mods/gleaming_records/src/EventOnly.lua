-- The species Crystal only gives at an event (Mew, Celebi), which the
-- Pokedex mark (src/Marks.lua) and COMPLETION's Pokedex row
-- (src/Completion.lua) leave out, unless a mod that hands one out in the
-- game says to count it (Gleaming Celebi counts Celebi while its event is
-- on).
--
--   EventOnly.count(id, when)   counts species `id` while `when()` is true
--                               (a function; true for always); answers
--                               whether `id` is one of the event species
--   EventOnly.leftOut(id)       the species is left out of the counts now
local EventOnly = {}

EventOnly.SPECIES = { MEW = true, CELEBI = true }
EventOnly.counted = {}

function EventOnly.count(id, when)
  if not EventOnly.SPECIES[id] then return false end
  if when == true then when = function() return true end end
  if type(when) ~= "function" then return false end
  EventOnly.counted[id] = when
  return true
end

function EventOnly.leftOut(id)
  if not EventOnly.SPECIES[id] then return false end
  local when = EventOnly.counted[id]
  if not when then return true end
  local ok, yes = pcall(when)
  return not (ok and yes)
end

return EventOnly
