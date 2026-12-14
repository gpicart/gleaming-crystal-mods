-- Cap and Laser's ending (docs/dev/cap-laser-plan.md, pull requests 7a
-- and 7b):
-- Gleaming Crystal's cart/runtime/RivalsFinale.lua for Crystal.
--
--   * the calendar: the first day the player has beaten RED and both last
--     story battles are won is day 1; on day 2 the two have beaten RED too
--     (Saffron's scene lapses).  The record is the mod's save ("finale"):
--     { start, beat, phoned, runs, wins, lastWin, refused };
--   * the invitation: on day 2 both wait in Gleaming House's room (a scene
--     of src/CapLaserScenes.lua, seen once); a player who does not come
--     home gets Cap's call the day after, and one with no house gets it on
--     day 2.  Whichever comes first invites;
--   * the summit: from then on the two wait either side of the way to
--     RED's cell, two rows below him.  Coming near, or talking to either,
--     plays the two fights in a row: the first one's line and battle, the
--     second one's heal question (YES heals the party as a Center does)
--     and battle.  Both can be lost: no white-out, the party healed, the
--     two stay.  Who goes second alternates with each win, Laser the
--     first time (as in Gleaming).  The
--     teams are their last story teams, raised so the highest is the
--     higher of RED's highest and the player's;
--   * the first win: the closing lines, a decoration from each (Gleaming
--     House), a GOLD CAP (Gleaming IVs) and 10 BP (Gleaming Frontier).
--     After it the summit is empty;
--   * the weekly rematch: seven days after the last win they wait at the
--     summit again, the same two fights, 5 BP (no closing lines).  The
--     AGENDA's You page says so while they wait;
--   * GLEAMING NEWS: for three days from the day they beat RED;
--   * after the first win: Lavender's scene (src/CapLaserScenes.lua) and
--     new ask lines on their house visits (Finale.ASK_AFTER).
--
-- Pure: the main file runs the commands.
local Finale = {}

Finale.KEY = "gleaming_rivals:finale"
Finale.SAVE = "finale"
Finale.MAP = "SILVER_CAVE_ROOM_3"
-- RED stands at (9,10); they wait two rows below, either side of the way.
Finale.SUMMIT = { cap = { 7, 12, "right" }, laser = { 11, 12, "left" } }
-- How near the player must be (columns, rows) to either before it starts.
Finale.SIGHT = { 5, 2 }
Finale.OBJECT_FLAG = { cap = 4730, laser = 4731 }
Finale.DAYS = 1      -- from day 1 to the day both have beaten RED
Finale.CALL_DAYS = 1 -- from that day to Cap's call, with a house
Finale.BP_FIRST = 10
Finale.BP_WEEK = 5
Finale.WEEK = 7      -- from a win to the next rematch
Finale.NEWS_DAYS = 3 -- the news from the day they beat RED
Finale.VAR_BATTLETYPE, Finale.BATTLETYPE_CANLOSE = 0x03, 1

-- The mod commands.
Finale.PREP = Finale.KEY .. ":prep"
Finale.LOAD = Finale.KEY .. ":load"
Finale.RESULT = Finale.KEY .. ":result"
Finale.HEAL = Finale.KEY .. ":heal"
Finale.CLOSE = Finale.KEY .. ":close"
Finale.PRIZES = Finale.KEY .. ":prizes"
Finale.LOST = Finale.KEY .. ":lost"

Finale.NAMES = { cap = "CAP", laser = "LASER" }

-- Gleaming's summit lines, Crystal's way of writing names.  `first`: his
-- line before the first fight; `win`: in battle when he loses; `loss`: in
-- battle when he wins; `second`: the heal question; `yes`/`no` its
-- answers.
Finale.LINES = {
  cap = {
    first = "Right on time,\n{PLAYER}!\fMe first, then\nLASER. No breaks!\fLet's go!",
    win = "Ugh! Even up here!",
    loss = "Got you this\ntime!",
    second = "My turn! Wait…\fWhat, can't you?\nNeed to heal\vfirst?",
    yes = "Ha! Go on, then.\nI'll wait.",
    no = "No? Whoa. Okay,\nthat's cool. Bring\vit!",
    lost = "Ha! Heal up and\ntry again!",
  },
  laser = {
    first = "Took you long\nenough.\fMe first. CAP's\nnext. Try to keep\vup.",
    win = "Tch. Again.",
    loss = "Too slow!",
    second = "My turn.\fWhat, can't you?\nNeed to heal\vfirst?",
    yes = "Figures. Go on.\nI'm not going\vanywhere.",
    no = "No? Huh.\fFine. I respect\nthat. A little.",
    lost = "Again. Whenever\nyou're ready.",
  },
}
-- The closing scene after the first win: where they set out to finish
-- their own battle at last.
Finale.CLOSING = {
  { "cap", "So… we both lost." },
  { "laser", "Same day. Same\nCHAMPION." },
  { "cap", "Then it's our\nturn. Ready?" },
  { "laser", "Take your forty\nturns. I'll wait." },
  { "cap", "Ha! No stalling\ntoday. Promise!" },
  { "laser", "Heh. Stay and\nwatch, {PLAYER}.\fThis one we\nfinish." },
  { "cap", "Thanks, {PLAYER}.\nReally." },
  { "laser", "Come by LAVENDER\nsome time. We'll\vtell you who won." },
}
-- Cap's call with the invitation (the house empty, or no house).
Finale.CALL = {
  house = "{PLAYER}! It's CAP.\fWe went to your\nhouse. Nobody\vhome!\fBig news: we beat\nRED! Both of us!\f" ..
    "Now we finish\nours. On MT.\vSILVER's summit.\fWe need a witness.\nYou! But first\vyou fight us.\f" ..
    "LASER says don't\nbe late. See ya!",
  noHouse = "{PLAYER}! It's CAP.\fWe looked all over\nfor you!\fBig news: we beat\nRED! Both of us!\f" ..
    "Now we finish\nours. On MT.\vSILVER's summit.\fWe need a witness.\nYou! But first\vyou fight us.\f" ..
    "LASER says don't\nbe late. See ya!",
}
Finale.TEXT = {
  bp = "{PLAYER} got\n{N} BP!",
  item = "{PLAYER} received\n{WHAT}!",
  deco = "{WHAT}\nwas sent home!",
  agenda = "Cap & Laser wait",
  news = "Mt. Silver summit: Cap and Laser have beaten Red!",
}
-- Their house visits' ask line after the first win (the new battle of
-- their own they started).
Finale.ASK_AFTER = {
  cap = "We finished it!\nSo we started a\vnew one.\fWarm me up for\nit? Match!",
  laser = "CAP says he's\nwinning the new\vone.\fHe isn't. I need\npractice. Battle?",
}

local function other(who) return who == "cap" and "laser" or "cap" end
Finale.other = other

-- ------------------------------------------------------------ the record

function Finale.record(rec)
  rec = type(rec) == "table" and rec or {}
  rec.runs = tonumber(rec.runs) or 0
  rec.wins = tonumber(rec.wins) or 0
  return rec
end

-- The calendar moved on to `day`; `ready`: RED beaten and both last story
-- battles won.  Answers the record.
function Finale.update(rec, day, ready)
  rec = Finale.record(rec)
  if not ready or not day then return rec end
  if rec.start == nil then rec.start = day end
  if rec.beat == nil and day - rec.start >= Finale.DAYS then rec.beat = day end
  return rec
end

-- "none", "climbing" (day 1), "beaten" (they have beaten RED, the
-- invitation waits), "invited" (at the summit), "won".  `seen`: the room's
-- invitation was seen.
function Finale.stage(rec, seen)
  rec = Finale.record(rec)
  if rec.wins > 0 then return "won" end
  if rec.phoned or seen then return "invited" end
  if rec.beat then return "beaten" end
  if rec.start then return "climbing" end
  return "none"
end

-- Holds `name` ("climbed": they have beaten RED; or a stage).
function Finale.is(rec, seen, name)
  local stage = Finale.stage(rec, seen)
  if name == "climbed" then return stage == "beaten" or stage == "invited" or stage == "won" end
  return stage == name
end

-- Cap's call is due on `day`: the invitation still waits, a day after
-- they beat RED with a house (`house`), that day without.
function Finale.callDue(rec, seen, day, house)
  rec = Finale.record(rec)
  if Finale.stage(rec, seen) ~= "beaten" or not day then return false end
  return day - rec.beat >= (house and Finale.CALL_DAYS or 0)
end

-- They wait at the summit on `day`: from the invitation to the first
-- win, then a week after each win.
function Finale.atSummit(rec, seen, day)
  rec = Finale.record(rec)
  local stage = Finale.stage(rec, seen)
  if stage == "invited" then return true end
  if stage ~= "won" or not day then return false end
  return day - (tonumber(rec.lastWin) or day) >= Finale.WEEK
end

-- Who fights first this time: Laser goes second the first time, then
-- they swap with each win (a lost run keeps the order).
function Finale.order(rec)
  rec = Finale.record(rec)
  local first = rec.wins % 2 == 0 and "cap" or "laser"
  return { first, other(first) }
end

-- The news station's line on `day`, or nil: three days from the day they
-- beat RED.
function Finale.news(rec, day)
  rec = Finale.record(rec)
  if not (rec.beat and day) then return nil end
  local since = day - rec.beat
  if since >= 0 and since < Finale.NEWS_DAYS then return Finale.TEXT.news end
  return nil
end

-- The AGENDA's row on `day` while they wait at the summit, or nil.
function Finale.agendaRow(rec, seen, day)
  if not Finale.atSummit(rec, seen, day) then return nil end
  return { icon = "swords", title = "Mt. Silver", detail = Finale.TEXT.agenda, map = Finale.MAP }
end

-- The ask line of `who`'s house visit after the first win, or nil.
function Finale.askLine(rec, who)
  if Finale.record(rec).wins > 0 then return Finale.ASK_AFTER[who] end
  return nil
end

-- The level their teams go up to: the higher of RED's and the player's.
function Finale.top(redTop, playerTop)
  return math.max(tonumber(redTop) or 0, tonumber(playerTop) or 0)
end

-- ------------------------------------------------------------ the script

function Finale.k(name) return Finale.KEY .. ":" .. name end

-- The summit's script: the texts are filled by PREP (who goes first).
-- `heal`: HealParty's special id.
function Finale.scripts(heal)
  local k = Finale.k
  local healRow = heal and { op = "special", id = heal } or nil
  local function fight(i)
    return {
      { op = "winlosstext", winText = k("win" .. i), lossText = k("loss" .. i) },
      { op = "modcommand", verb = Finale.LOAD, args = { i } },
      { op = "loadvar", args = { Finale.VAR_BATTLETYPE, Finale.BATTLETYPE_CANLOSE } },
      { op = "startbattle" },
      { op = "modcommand", verb = Finale.RESULT, args = { i } },
      { op = "reloadmap" },
      { op = "iffalse", script = k("lost") },
    }
  end
  local s = {}
  local main = {
    { op = "modcommand", verb = Finale.PREP, args = {} },
    { op = "opentext" },
    { op = "writetext", text = k("first") },
    { op = "waitbutton" },
    { op = "closetext" },
  }
  for _, r in ipairs(fight(1)) do main[#main + 1] = r end
  for _, r in ipairs({
    { op = "opentext" },
    { op = "writetext", text = k("second") },
    { op = "yesorno" },
    { op = "iffalse", script = k("no") },
  }) do main[#main + 1] = r end
  if healRow then main[#main + 1] = healRow end
  for _, r in ipairs({
    { op = "modcommand", verb = Finale.HEAL, args = { true } },
    { op = "writetext", text = k("yes") },
    { op = "waitbutton" },
    { op = "closetext" },
    { op = "sjump", script = k("fight2") },
  }) do main[#main + 1] = r end
  s[k("summit")] = main
  s[k("no")] = {
    { op = "modcommand", verb = Finale.HEAL, args = { false } },
    { op = "writetext", text = k("no") },
    { op = "waitbutton" },
    { op = "closetext" },
    { op = "sjump", script = k("fight2") },
  }
  -- CLOSE leaves 1 after the first win (the closing lines), 0 after a
  -- weekly one (the BP only).
  local two = fight(2)
  for _, r in ipairs({
    { op = "opentext" },
    { op = "modcommand", verb = Finale.CLOSE, args = {} },
    { op = "iffalse", script = k("week") },
  }) do two[#two + 1] = r end
  for i in ipairs(Finale.CLOSING) do
    two[#two + 1] = { op = "writetext", text = k("closing" .. i) }
    two[#two + 1] = { op = "waitbutton" }
  end
  for _, r in ipairs({
    { op = "modcommand", verb = Finale.PRIZES, args = {} },
    { op = "closetext" },
    { op = "end" },
  }) do two[#two + 1] = r end
  s[k("fight2")] = two
  s[k("week")] = {
    { op = "modcommand", verb = Finale.PRIZES, args = {} },
    { op = "closetext" },
    { op = "end" },
  }
  local lost = {}
  if healRow then lost[#lost + 1] = healRow end
  for _, r in ipairs({
    { op = "opentext" },
    { op = "writetext", text = k("lost") },
    { op = "waitbutton" },
    { op = "closetext" },
    { op = "modcommand", verb = Finale.LOST, args = {} },
    { op = "end" },
  }) do lost[#lost + 1] = r end
  s[k("lost")] = lost
  s[k("call")] = { { op = "writetext", text = k("call") }, { op = "end" } }
  return s
end

-- The texts of one run, `order` { first, second }, `spoken(who, text)`
-- the line with its speaker.  `loser`: who beat the player (the lost line).
function Finale.texts(order, spoken, loser)
  local k = Finale.k
  local a, b = order[1], order[2]
  local t = {
    [k("first")] = spoken(a, Finale.LINES[a].first),
    [k("win1")] = Finale.LINES[a].win, [k("loss1")] = Finale.LINES[a].loss,
    [k("second")] = spoken(b, Finale.LINES[b].second),
    [k("yes")] = spoken(b, Finale.LINES[b].yes), [k("no")] = spoken(b, Finale.LINES[b].no),
    [k("win2")] = Finale.LINES[b].win, [k("loss2")] = Finale.LINES[b].loss,
  }
  for i, line in ipairs(Finale.CLOSING) do t[k("closing" .. i)] = spoken(line[1], line[2]) end
  t[k("lost")] = spoken(loser or a, Finale.LINES[loser or a].lost)
  return t
end

-- The summit's two objects (their facing is set by the main file).
function Finale.objects(scriptKey, sprites)
  local out = {}
  for who, at in pairs(Finale.SUMMIT) do
    local look = (sprites or {})[who] or {}
    out[who] = {
      type = 0, radius = { x = 0, y = 0 }, hours = { -1, -1 }, sight = 0,
      x = at[1], y = at[2],
      sprite = look.sprite, palette = look.palette or 0, eventFlag = Finale.OBJECT_FLAG[who],
      scriptKey = scriptKey, gleamingRivals = Finale.KEY .. ":" .. who, gleamingRivalsWho = who,
    }
  end
  return out
end

-- The player is near enough to either (Finale.SIGHT).
function Finale.near(x, y)
  for _, at in pairs(Finale.SUMMIT) do
    if math.abs(x - at[1]) <= Finale.SIGHT[1] and math.abs(y - at[2]) <= Finale.SIGHT[2] then return true end
  end
  return false
end

-- Days since 1970-01-01 of a calendar date (as Gleaming House's Day).
function Finale.civilDays(year, month, day)
  year = month <= 2 and year - 1 or year
  local era = math.floor(year / 400)
  local yoe = year - era * 400
  local mp = (month + 9) % 12
  local doy = math.floor((153 * mp + 2) / 5) + day - 1
  local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
  return era * 146097 + doe - 719468
end

-- Today: Gleaming Clock's day, else the computer's date.
function Finale.today(clock, stamp)
  if type(clock) == "table" and type(clock.day) == "function" then
    local ok, d = pcall(clock.day)
    if ok and type(d) == "number" then return math.floor(d) end
  end
  local t = os.date("*t", stamp)
  return Finale.civilDays(t.year, t.month, t.day)
end

return Finale
