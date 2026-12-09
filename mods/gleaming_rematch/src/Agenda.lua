-- Gleaming Rematch's entries in Gleaming Agenda's registry
-- (docs/dev/events-plan.md, gleaming_rematch PR 3; the registry is
-- mods/gleaming_agenda/README.md, API 1).  Only used when that mod is
-- installed: main.lua asks `mod.find("gleaming_agenda")` when the game is
-- ready and hands its exports here.
--
--   row   (You)  "Gym leaders": once Red is beaten, the leaders ready for
--                today by name, how many have been beaten at least once
--                (n/16), a tick once every leader is done for the day
--   guide        "Rematches": REMATCH and the leaders' rematches
--   call         once Red is beaten: the leaders want their rematch
local Agenda = {}

Agenda.ID = "gleaming_rematch"

local NAMES = { LT_SURGE = "Lt. Surge" }

-- "FALKNER" -> "Falkner", "LT_SURGE" -> "Lt. Surge".
function Agenda.name(class)
  if NAMES[class] then return NAMES[class] end
  local s = tostring(class or "?"):lower()
  return (s:gsub("^%l", string.upper))
end

-- The "Gym leaders" row, or nil before the rematches open.  `env` =
-- { open, list, days, ever, today } (the leaders' list, { [class] = day
-- last beaten }, { [class] = true }, today's number).
function Agenda.row(env)
  if not env.open then return nil end
  local ready, ever = {}, 0
  for _, row in ipairs(env.list) do
    local class = row[1]
    if (env.days or {})[class] ~= env.today then ready[#ready + 1] = Agenda.name(class) end
    if (env.ever or {})[class] then ever = ever + 1 end
  end
  local out = { icon = "swords", title = "Gym leaders", progress = { ever, #env.list } }
  if #ready == 0 then
    out.done = true
    out.detail = "All beaten today"
  else
    out.names = ready
  end
  return out
end

Agenda.GUIDE = {
  "Talk to a trainer you have beaten: they ask \"Battle again?\". "
    .. "YES fights them again with the same team, and pays.",
  "Not the leaders, the Elite Four, the Champion, Red, your rival or the executives: their battles are the story's.",
  "Once you have beaten Red on Mt. Silver, each gym leader battles you again in their gym, "
    .. "once a day, with a new team.",
}

Agenda.CALL = {
  "Did you hear? Every gym leader is talking about how you beat Red!",
  "They all want a rematch. Each of them will battle you in their gym, once a day. Go show them!",
}

-- Adds the entries to the registry `a` (gleaming_agenda's exports, API 1).
-- `deps` = { open(), list, days(), ever(), today(), redBeaten() }.
-- Answers how many were added.
function Agenda.register(a, deps)
  if not (a and a.API == 1 and type(a.add) == "function") then return 0 end
  local n = 0
  local function add(spec)
    if a.add(spec) then n = n + 1 end
  end
  add({ id = Agenda.ID .. ".leaders", kind = "row", page = "you", rows = function()
    return Agenda.row({ open = deps.open(), list = deps.list, days = deps.days(), ever = deps.ever(),
      today = deps.today() })
  end })
  add({ id = Agenda.ID .. ".guide", kind = "guide", title = "Rematches", pages = Agenda.GUIDE })
  add({ id = Agenda.ID .. ".call", kind = "call", when = function() return deps.open() end, lines = Agenda.CALL })
  return n
end

return Agenda
