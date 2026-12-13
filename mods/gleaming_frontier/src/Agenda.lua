-- Gleaming Frontier's entries in Gleaming Agenda's registry
-- (docs/dev/frontier-plan.md, pull request 8's AGENDA part).  Only used
-- when gleaming_agenda is installed: main.lua finds it at `game.ready` and
-- hands its exports here.
--
--   rows (today)   a saved tower run, a saved Hall or Arcade challenge,
--                  the weekly cup's rule until entered
--   rows (you)     the BP, the tower's best floor, the Hall's and the
--                  Arcade's best streaks (once there is one), titled
--                  short so the count fits beside them
--   guide          Battle Points, Trial Isle, the Battle Hall, the Arcade,
--                  the weekly cup
--   call           once the sailor sails (the fourth badge)
local Agenda = {}

Agenda.ID = "gleaming_frontier"
Agenda.ORDER = 40
-- The map a row opens: the island, which has its own place on the map.
Agenda.ISLE = "GLEAMING_TRIAL_ISLE"

-- 18 glyphs a line; \n a line, \v a scroll.
Agenda.GUIDE = {
  { "Battle Points", {
    "BP are won in the\nBATTLE TOWER and\von TRIAL ISLE.",
    "Spend them at the\nBP clerks: items,\vstones and TMs.",
  } },
  { "Trial Isle", {
    "From your fourth\nBADGE, a sailor in\vOLIVINE's port\vsails to TRIAL\vISLE.",
    "Its tower has ten\nfloors of rooms\vand two bosses.",
    "Without your PACK\nevery room pays\vdouble.",
  } },
  { "Battle Hall", {
    "In the annex, one\nPOKéMON battles at\vlevel 50.",
    "Pick a type before\neach battle. Each\vwin ranks it up.",
  } },
  { "Battle Arcade", {
    "In the annex,\nthree POKéMON at\vlevel 50.",
    "A roulette before\neach battle\vchanges the field.",
  } },
  { "Weekly Cup", {
    "After the HALL OF\nFAME, a cup a week\vat INDIGO PLATEAU.",
    "Each week has a\nrule: LITTLE,\vMONOTYPE, INVERSE,\vNO ITEMS, RENTAL.",
    "Three battles at\nlevel 50. A win\vpays BP.",
  } },
}

Agenda.CALL = {
  "A sailor in\nOLIVINE's port\vsails to TRIAL\vISLE now!",
  "Its tower has ten\nfloors. Win there\vfor Battle Points!",
}

-- The today rows.  `d` = main.lua's readers (see main.lua's AGENDA part):
-- run(), hall(), arcade() the states as kept; R, Hall, Arcade the rules.
function Agenda.today(_, d)
  local rows = {}
  local s = d.run()
  if s and s.active then
    rows[#rows + 1] = { icon = "swords", title = "Trial Isle run", map = Agenda.ISLE,
      detail = ("Floor %d - %d BP"):format(s.floor or 1, s.bp or 0) }
  end
  local h = d.hall()
  if h and h.active then
    rows[#rows + 1] = { icon = "ball", title = "Battle Hall", map = Agenda.ISLE,
      progress = { h.active.battle or 0, d.Hall.BATTLES } }
  end
  local a = d.arcade()
  if a and a.active then
    rows[#rows + 1] = { icon = "lucky", title = "Battle Arcade", map = Agenda.ISLE,
      progress = { a.active.battle or 0, d.Arcade.BATTLES } }
  end
  local cup = d.cup
  if cup and cup.open() and not cup.Cup.entered(cup.record(), cup.day()) then
    rows[#rows + 1] = { icon = "star", title = "Weekly Cup", map = cup.Steward.MAP,
      detail = cup.Cup.NAMES[cup.rule()] .. " rule" }
  end
  return rows
end

-- The You rows: the BP always, the records once there is one.
function Agenda.you(_, d)
  local rows = { { icon = "star", title = "Battle Points", count = d.count() } }
  local s = d.run()
  if s and (s.best or 0) > 0 then
    rows[#rows + 1] = { icon = "swords", title = "Tower floor", count = s.best }
  end
  local h = d.hall()
  if h and (h.record or 0) > 0 then
    rows[#rows + 1] = { icon = "ball", title = "Hall streak", count = h.record }
  end
  local a = d.arcade()
  if a and (a.record or 0) > 0 then
    rows[#rows + 1] = { icon = "lucky", title = "Arcade streak", count = a.record }
  end
  local cupWins = d.cup and d.cup.record().wins or 0
  if cupWins > 0 then
    rows[#rows + 1] = { icon = "star", title = "Cups won", count = cupWins }
  end
  return rows
end

-- `a` = the agenda's exports; `d` = main.lua's readers.
function Agenda.register(a, d)
  if not (a and a.API == 1 and a.add) then return false end
  a.add({ id = Agenda.ID .. ".today", kind = "row", page = "today", order = Agenda.ORDER,
    rows = function(ctx) return Agenda.today(ctx, d) end })
  a.add({ id = Agenda.ID .. ".you", kind = "row", page = "you", order = Agenda.ORDER,
    rows = function(ctx) return Agenda.you(ctx, d) end })
  for i, g in ipairs(Agenda.GUIDE) do
    a.add({ id = Agenda.ID .. ".guide" .. i, kind = "guide", order = Agenda.ORDER + i, title = g[1],
      pages = g[2] })
  end
  a.add({ id = Agenda.ID .. ".call_isle", kind = "call", lines = Agenda.CALL,
    when = function() return d.canSail() end })
  return true
end

return Agenda
