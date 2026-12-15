-- Gleaming Rockets' entries in Gleaming Agenda's registry
-- (docs/dev/events-plan.md, gleaming_rockets PR 5; the registry is
-- mods/gleaming_agenda/README.md, API 1).  Only used when that mod is
-- installed: main.lua asks `mod.find("gleaming_agenda")` when the game is
-- ready and hands its exports here.
--
--   row   (Today)  "Team Rocket": the place they hold and the days left;
--                  a tick once the squad is driven out
--   mark           the place on the Pokegear's map while they hold it
--   news           a line of the news station while they hold it
--   guide          "Team Rocket": the heists and ROCKET TEAMS
--   call           once, when Team Rocket first comes back
local Agenda = {}

Agenda.ID = "gleaming_rockets"

-- "3 days left", "1 day left", "Last day" (daysLeft counts today).
function Agenda.days(left)
  left = tonumber(left) or 0
  if left <= 1 then return "Last day" end
  return left .. " days left"
end

-- The Today row, or nil with no heist.  `heist` is the mod's today().
function Agenda.row(heist)
  if not (heist and heist.place) then return nil end
  local place = heist.place
  if heist.done then
    return { icon = "rocket", title = "Team Rocket", detail = "Driven out of " .. place.name, done = true,
      map = place.maps[1] }
  end
  return { icon = "rocket", title = "Team Rocket", detail = place.name .. " - " .. Agenda.days(heist.daysLeft),
    map = place.maps[1] }
end

-- The map's mark, or nil (none once they are driven out).
function Agenda.marks(heist)
  if not (heist and heist.place) or heist.done then return nil end
  return { { map = heist.place.maps[1], icon = "rocket" } }
end

-- "ARCHER" -> "Archer".
function Agenda.title(person)
  return person and (person:sub(1, 1) .. person:sub(2):lower()) or nil
end

-- The news station's line, or nil.  `person` the executive leading the
-- squad (EXECUTIVES on NAMES), or nil.
function Agenda.news(heist, person)
  if not (heist and heist.place) or heist.done then return nil end
  local who = person and ("Team Rocket's " .. Agenda.title(person)) or "Team Rocket"
  return who .. " has been seen at the " .. heist.place.name .. "! Trainers, stay away!"
end

Agenda.GUIDE = {
  "Once the Radio Tower is free, Team Rocket comes back: a squad holds one place for three days, "
    .. "then moves on.",
  "Three grunts stand watch, then an executive waits at the back. Beat all four to drive them out "
    .. "and get a prize.",
  "The AGENDA's Today page and the map say where they are. ROCKET HEISTS in the mod's options turns them off.",
  "ROCKET TEAMS GLEAMING gives the story's Rocket battles new teams; CRYSTAL keeps Crystal's own.",
  "EXECUTIVES NAMES: Archer, Ariana, Proton and Petrel, each with a face and colour of their own, "
    .. "leading the heists in turn. CRYSTAL: nameless.",
}

Agenda.CALL = {
  "Hey, it's me! Did you hear the radio? Team Rocket is back!",
  "They hold a different place every few days. Check your AGENDA and go drive them out!",
}

-- Adds the entries to the registry `a` (gleaming_agenda's exports, API 1).
-- `deps` = { today() (the mod's today(): the heist now, or nil),
-- person() (optional: the heist's executive by name, or nil) }.
-- Answers how many were added.
function Agenda.register(a, deps)
  if not (a and a.API == 1 and type(a.add) == "function") then return 0 end
  local n = 0
  local function add(spec)
    if a.add(spec) then n = n + 1 end
  end
  add({ id = Agenda.ID .. ".heist", kind = "row", page = "today",
    rows = function() return Agenda.row(deps.today()) end })
  add({ id = Agenda.ID .. ".mark", kind = "mark", marks = function() return Agenda.marks(deps.today()) end })
  local function person() return deps.person and deps.person() or nil end
  add({ id = Agenda.ID .. ".news", kind = "news", lines = function() return Agenda.news(deps.today(), person()) end })
  add({ id = Agenda.ID .. ".guide", kind = "guide", title = "Team Rocket", pages = Agenda.GUIDE })
  add({ id = Agenda.ID .. ".call", kind = "call", when = function() return deps.today() ~= nil end,
    lines = Agenda.CALL })
  return n
end

return Agenda
