-- Gleaming Records' entries in Gleaming Agenda's registry
-- (docs/dev/events-plan.md, gleaming_records PR 5; the registry is
-- mods/gleaming_agenda/README.md, API 1).  Only used when that mod is
-- installed: main.lua asks `mod.find("gleaming_agenda")` when the game is
-- ready and hands its exports here.
--
--   row   (You)  "Completion": the COMPLETION page's share, n/100 over a
--                bar, a tick at 100
--   row   (You)  "Next prize": the achievement closest to its next tier,
--                "Caught 18/25" over a bar; none once every tier is paid
--   guide        "Records": the trainer card's pages and the achievements
local Agenda = {}

Agenda.ID = "gleaming_records"

-- The "Completion" row.  `total` 0 to 100.
function Agenda.completionRow(total)
  total = math.max(0, math.min(100, math.floor(tonumber(total) or 0)))
  return { icon = "star", title = "Completion", progress = { total, 100 }, done = total >= 100 or nil }
end

-- The "Next prize" row: of the counters with a tier left, the one closest
-- to it (the highest share; the first in the page's order on a tie), or
-- nil.  `nexts` = { { key, label, count, at } } in order.
function Agenda.prizeRow(nexts)
  local best, share
  for _, n in ipairs(nexts or {}) do
    local s = (n.at or 0) > 0 and math.min(1, (n.count or 0) / n.at) or 0
    if not best or s > share then best, share = n, s end
  end
  if not best then return nil end
  return { icon = "present", title = "Next prize", detail = best.label,
    progress = { math.min(best.count or 0, best.at), best.at } }
end

Agenda.GUIDE = {
  "The trainer card has three pages more after the badges. "
    .. "RECORDS counts your battles, catches, Eggs and steps; "
    .. "RECORDS 2 marks what is done once; COMPLETION says how much of the game you have done.",
  "Counters pay items at fixed tiers: potions for trainers, balls for wild Pokemon, "
    .. "Kurt's balls for catches, candies and vitamins for Eggs, Repels for steps. "
    .. "The box shows on the map once nothing else is going on.",
  "UP and DOWN scroll a page that does not fit. "
    .. "The counts start the day the mod is installed; the rest is read from your save.",
}

-- Adds the entries to the registry `a` (gleaming_agenda's exports, API 1).
-- `deps` = { total(), nexts() }.  Answers how many were added.
function Agenda.register(a, deps)
  if not (a and a.API == 1 and type(a.add) == "function") then return 0 end
  local n = 0
  local function add(spec)
    if a.add(spec) then n = n + 1 end
  end
  add({ id = Agenda.ID .. ".completion", kind = "row", page = "you",
    rows = function() return Agenda.completionRow(deps.total()) end })
  add({ id = Agenda.ID .. ".prize", kind = "row", page = "you",
    rows = function() return Agenda.prizeRow(deps.nexts()) end })
  add({ id = Agenda.ID .. ".guide", kind = "guide", title = "Records", pages = Agenda.GUIDE })
  return n
end

return Agenda
