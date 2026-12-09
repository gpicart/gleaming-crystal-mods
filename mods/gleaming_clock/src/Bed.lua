-- The bed in the player's room (docs/dev/events-plan.md, gleaming_clock
-- PR 2, decision 4).
--
-- A on the bed's two tiles reads "Sleep until…" with MORNING, DAY, NIGHT
-- and CANCEL.  A choice fades the screen to black, moves the game's clock
-- forward to the next 6:00, 10:00 or 20:00 (tomorrow when that hour has
-- gone by today: a new day, so Crystal's daily things renew) and fades back
-- in with "…Zzz… It's <period> now."  The period the clock is already in
-- answers "It's already <period>!".  It does not heal: the bed is a clock,
-- not a Center.  It works on PC CLOCK too (the clock keeps an offset).
--
-- Mechanism: two BGEVENT_READ events on Crystal's PLAYERS_HOUSE_2F, and a
-- script of Crystal's own commands around two of the mod's verbs:
--
--   opentext
--   modcommand gleaming_clock:bed_menu      "Sleep until…" held open under
--                                           the menu; wScriptVar = 0 cancel,
--                                           1..3
--   ifequal 1 / 2 / 3  -> the period's script
--   closetext / end
--
--   a period's script:
--   modcommand gleaming_clock:bed_already N  wScriptVar = 1 when already N
--   iftrue  the period's "already" script
--   closetext / special FadeOutToBlack
--   modcommand gleaming_clock:bed_sleep N    the clock moves
--   special FadeInFromBlack / opentext / writetext woke / waitbutton
--   closetext / end
local Bed = {}

Bed.MAP = "PLAYERS_HOUSE_2F"
Bed.CELLS = { { 0, 4 }, { 0, 5 } }
Bed.KEY = "gleaming_clock:bed"
Bed.MENU = "gleaming_clock:bed_menu"
Bed.ALREADY = "gleaming_clock:bed_already"
Bed.SLEEP = "gleaming_clock:bed_sleep"
Bed.FADE_OUT, Bed.FADE_IN = "FadeOutToBlack", "FadeInFromBlack"

-- Crystal's periods (morning from 4:00, day from 10:00, night from 18:00)
-- and the hour each choice wakes at.
Bed.CHOICES = {
  { label = "MORNING", hour = 6, daytime = "MORN", name = "morning" },
  { label = "DAY", hour = 10, daytime = "DAY", name = "day" },
  { label = "NIGHT", hour = 20, daytime = "NITE", name = "night" },
}

Bed.TEXT = {
  ask = "Sleep until…",
  already = "It's already\n%s!",
  woke = "…Zzz…\nIt's %s now.",
}

function Bed.labels()
  local out = {}
  for _, c in ipairs(Bed.CHOICES) do out[#out + 1] = c.label end
  out[#out + 1] = "CANCEL"
  return out
end

-- The choice the clock is already in, by Crystal's periods
-- (`daytimeOf(hour)` answers MORN, DAY or NITE).
function Bed.already(index, hour, daytimeOf)
  local row = Bed.CHOICES[index]
  return row ~= nil and daytimeOf(hour) == row.daytime
end

local function key(...) return Bed.KEY .. ":" .. table.concat({ ... }, ":") end
Bed.key = key

-- The texts and scripts, as { texts = {}, scripts = {} }.  `special(name)`
-- answers a special's id in Crystal's order (nil drops the fade).
function Bed.content(special)
  local texts, scripts = {}, {}
  local rows = { { op = "opentext" }, { op = "modcommand", verb = Bed.MENU } }
  for i, c in ipairs(Bed.CHOICES) do
    rows[#rows + 1] = { op = "ifequal", value = i, script = key(c.name) }
    local alreadyText, wokeText = key(c.name, "already"), key(c.name, "woke")
    texts[alreadyText] = Bed.TEXT.already:format(c.name)
    texts[wokeText] = Bed.TEXT.woke:format(c.name)
    scripts[key(c.name, "already")] = { { op = "writetext", text = alreadyText }, { op = "waitbutton" },
      { op = "closetext" }, { op = "end" } }
    local s = { { op = "modcommand", verb = Bed.ALREADY, args = { i } },
      { op = "iftrue", script = key(c.name, "already") }, { op = "closetext" } }
    local out, back = special(Bed.FADE_OUT), special(Bed.FADE_IN)
    if out then s[#s + 1] = { op = "special", id = out } end
    s[#s + 1] = { op = "modcommand", verb = Bed.SLEEP, args = { i } }
    if back then s[#s + 1] = { op = "special", id = back } end
    s[#s + 1] = { op = "opentext" }
    s[#s + 1] = { op = "writetext", text = wokeText }
    s[#s + 1] = { op = "waitbutton" }
    s[#s + 1] = { op = "closetext" }
    s[#s + 1] = { op = "end" }
    scripts[key(c.name)] = s
  end
  rows[#rows + 1] = { op = "closetext" }
  rows[#rows + 1] = { op = "end" }
  scripts[Bed.KEY] = rows
  return { texts = texts, scripts = scripts }
end

-- Puts the texts and scripts in the game's pools and the bed's events on
-- the room.  Running it again adds nothing more.  The number of tiles added.
function Bed.install(data, special)
  local maps = data and data.gen2Maps
  local def = maps and maps[Bed.MAP]
  if type(def) ~= "table" then return 0 end
  def.bgEvents = def.bgEvents or {}
  for _, bg in ipairs(def.bgEvents) do
    if bg.gleamingClock then return 0 end
  end
  local content = Bed.content(special)
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for k, v in pairs(content.texts) do data.gen2Text[k] = v end
  for k, v in pairs(content.scripts) do data.gen2Scripts[k] = v end
  for _, cell in ipairs(Bed.CELLS) do
    def.bgEvents[#def.bgEvents + 1] = { x = cell[1], y = cell[2], kind = 0, event = "BGEVENT_READ",
      scriptKey = Bed.KEY, gleamingClock = true }
  end
  return #Bed.CELLS
end

return Bed
