-- Gleaming Clock's entries in Gleaming Agenda's registry
-- (docs/dev/events-plan.md, gleaming_clock PR 4, decision 6).  Only used
-- when gleaming_agenda is installed: main.lua finds it at `game.ready` and
-- hands its exports here.
--
--   row (today)   "Clock": the next part of the day and when it starts,
--                 and DAY LENGTH ("Night at 18:00 - 72 min days")
--   guide         "The clock": DAY LENGTH, the bed, the slow dusk
local Agenda = {}

Agenda.ID = "gleaming_clock"
Agenda.PARTS = { { 4, "Morning" }, { 10, "Day" }, { 18, "Night" } }

-- The next part of the day after `hour`: its name and hour.
function Agenda.next(hour)
  for _, p in ipairs(Agenda.PARTS) do
    if p[1] > hour then return p[2], p[1] end
  end
  return Agenda.PARTS[1][2], Agenda.PARTS[1][1]
end

-- "72 min days", "3 h days", "PC clock".
function Agenda.lengthText(length)
  if length == "pc" then return "PC clock" end
  length = tonumber(length) or 72
  if length % 60 == 0 then return ("%d h days"):format(length / 60) end
  return ("%d min days"):format(length)
end

Agenda.GUIDE = {
  "The game has its\nown clock. It runs\vonly while you\vplay.",
  "DAY LENGTH in the\nOPTIONS sets how\vlong a day lasts:\v24 or 72 minutes,\v3 hours, or the\vPC's own clock.",
  "The bed in your\nroom sleeps until\vmorning, day or\vnight. It does not\vheal.",
  "In the half hour\nbefore morning,\vday and night, the\vcolours change\vlittle by little.",
}

-- `a` = the agenda's exports; `length()` answers DAY LENGTH.
function Agenda.register(a, length)
  if not (a and a.API == 1 and a.add) then return false end
  a.add({ id = Agenda.ID .. ".clock", kind = "row", page = "today", order = 5,
    rows = function(ctx)
      local name, h = Agenda.next(tonumber(ctx and ctx.hour) or 0)
      return { icon = "clock", title = "Clock",
        detail = ("%s at %d:00 - %s"):format(name, h, Agenda.lengthText(length())) }
    end })
  a.add({ id = Agenda.ID .. ".guide", kind = "guide", title = "The clock", pages = Agenda.GUIDE })
  return true
end

return Agenda
