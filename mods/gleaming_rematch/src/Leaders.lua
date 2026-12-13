-- The leaders' rematches (docs/dev/events-plan.md, decision 12, gleaming_rematch
-- PR 2).
--
-- Once Red has been beaten (Crystal writes no mark for it: the mod keeps
-- one), each of the sixteen leaders fights again in their own gym, once a
-- day, with a second team written by hand (src/LeaderTeams.lua).  Talking
-- to them: a line of their own, the battle (the money is paid, as for any
-- trainer; no badge, no TM, the gym's trainers do not come back), then
-- "Let's battle again tomorrow!".  Talked to again the same day, only that
-- line.  Before Red, or with the GYM REMATCHES row OFF, the leader is
-- Crystal's.
--
-- "Today" (decision 1): with Gleaming Clock installed its day counter,
-- otherwise the computer's date.  The day each leader was last beaten is
-- kept in the mod's save data, and so is every leader beaten at least once
-- (for Gleaming Records later).
local Leaders = {}

-- { class, gym map, the leader's sprite }.
Leaders.LIST = {
  { "FALKNER", "VIOLET_GYM", "SPRITE_FALKNER" },
  { "BUGSY", "AZALEA_GYM", "SPRITE_BUGSY" },
  { "WHITNEY", "GOLDENROD_GYM", "SPRITE_WHITNEY" },
  { "MORTY", "ECRUTEAK_GYM", "SPRITE_MORTY" },
  { "CHUCK", "CIANWOOD_GYM", "SPRITE_CHUCK" },
  { "JASMINE", "OLIVINE_GYM", "SPRITE_JASMINE" },
  { "PRYCE", "MAHOGANY_GYM", "SPRITE_PRYCE" },
  { "CLAIR", "BLACKTHORN_GYM_1F", "SPRITE_CLAIR" },
  { "BROCK", "PEWTER_GYM", "SPRITE_BROCK" },
  { "MISTY", "CERULEAN_GYM", "SPRITE_MISTY" },
  { "LT_SURGE", "VERMILION_GYM", "SPRITE_SURGE" },
  { "ERIKA", "CELADON_GYM", "SPRITE_ERIKA" },
  { "JANINE", "FUCHSIA_GYM", "SPRITE_JANINE" },
  { "SABRINA", "SAFFRON_GYM", "SPRITE_SABRINA" },
  { "BLAINE", "SEAFOAM_GYM", "SPRITE_BLAINE" },
  { "BLUE", "VIRIDIAN_GYM", "SPRITE_BLUE" },
}

Leaders.RED = "RED"
-- The second team's id in the roster.
Leaders.MEMBER_SUFFIX = "_REMATCH"
-- The HARD and ULTRA team's (src/LeaderTeamsHard.lua).
Leaders.HARD_SUFFIX = "_REMATCH_HARD"
Leaders.TEXT_PREFIX = "gleaming_rematch:leader:"
Leaders.WON = "gleaming_rematch:leader_won"
-- Battle Points a leader's daily rematch pays with Gleaming Frontier, on
-- top of the money, through this verb.
Leaders.PAY_BP = "gleaming_rematch:pay_bp"
Leaders.BP = 2

-- Their lines, 18 glyphs a line (\n the second line, \v a scroll).
Leaders.LINES = {
  FALKNER = { "My birds flew far\nsince then.\vLet's battle!", "Grounded again…\nYou soar high." },
  BUGSY = { "I've studied a lot\nmore bugs since!\vLet's go!", "Fascinating! You\nare still ahead." },
  WHITNEY = { "You're back! This\ntime I won't cry!", "Waaah! …Kidding!\nThat was fun!" },
  MORTY = { "I saw you coming\nback. I'm ready.", "Your future is\nbright indeed." },
  CHUCK = { "Wahahah! My fists\nhave been waiting!", "Wahah! What a\nworkout!" },
  JASMINE = { "Oh… Hello again.\nShall we battle?", "You are strong…\nas steel." },
  PRYCE = { "Hm. Old ice still\nbites. Come!", "The ice thawed\nagain. Well done." },
  CLAIR = { "You again? This\ntime I'm serious!", "…Hmph. You're\nworthy. Again." },
  BROCK = { "My rock-hard will\nstands. Battle!", "Solid as ever.\nGreat battle!" },
  MISTY = { "Back for more? My\nwater's ready!", "Ugh! You splashed\nme again!" },
  LT_SURGE = { "Hey, kid! Ready\nfor a shock?", "Whoa! You're\nelectrifying!" },
  ERIKA = { "Oh, welcome back.\nShall we battle?", "Lovely… You\nbloom so well." },
  JANINE = { "You found me! Now\nface my poison!", "Ugh… Father would\nbe impressed." },
  SABRINA = { "I knew you would\ncome today.", "I foresaw this…\nbut still." },
  BLAINE = { "Hah! Back to get\nburned again?", "Hah! You've still\ngot the fire!" },
  BLUE = { "Back to lose to\nme? Bring it!", "Tch… You're still\nthe best, huh?" },
}
Leaders.TOMORROW = "Let's battle again\ntomorrow!"

function Leaders.textKey(class, what) return Leaders.TEXT_PREFIX .. class .. ":" .. what end

-- The leader standing at `mapId` with `sprite`, or nil.
function Leaders.at(mapId, sprite)
  for _, row in ipairs(Leaders.LIST) do
    if row[2] == mapId and row[3] == sprite then return row[1] end
  end
  return nil
end

-- ------------------------------------------------------------ the day

-- The computer's date as a day number (local midday, so a change of the
-- clock's hour never moves it).
function Leaders.pcDay(now)
  local t = os.date("*t", now or os.time())
  t.hour, t.min, t.sec = 12, 0, 0
  return math.floor(os.time(t) / 86400)
end

-- `clockDay`: Gleaming Clock's day() or nil.
function Leaders.today(clockDay, now)
  if clockDay ~= nil then return clockDay end
  return Leaders.pcDay(now)
end

-- `beaten`: the save's { [class] = day last beaten }.
function Leaders.foughtToday(beaten, class, today)
  return type(beaten) == "table" and beaten[class] == today
end

-- ------------------------------------------------------------ the roster

-- Puts each leader's second team in the game's roster as one more member
-- of their class (TRAINERTYPE_ITEM_MOVES), with the id CLASS .. `suffix`
-- (MEMBER_SUFFIX by default).  Returns { [class] = member number } for the
-- classes found; running it again adds nothing.
function Leaders.install(trainers, teams, suffix)
  local members = {}
  local classes = type(trainers) == "table" and trainers.classes
  if type(classes) ~= "table" then return members end
  for _, row in ipairs(Leaders.LIST) do
    local class = classes[row[1]]
    local team = teams[row[1]]
    if type(class) == "table" and team then
      class.trainers = class.trainers or {}
      local id = row[1] .. (suffix or Leaders.MEMBER_SUFFIX)
      local at
      for i, t in ipairs(class.trainers) do
        if t.id == id then at = i end
      end
      if not at then
        local party = {}
        for i, m in ipairs(team) do
          local moves = {}
          for j, mv in ipairs(m.moves) do moves[j] = mv end
          party[i] = { species = m.species, level = m.level, moves = moves, item = m.item }
        end
        local first = class.trainers[1]
        at = #class.trainers + 1
        class.trainers[at] = { id = id, index = at, name = first and first.name or row[1],
          trainerType = "TRAINERTYPE_ITEM_MOVES", party = party }
      end
      members[row[1]] = at
    end
  end
  return members
end

-- Whether `memberId` is one of the second teams (NORMAL's or HARD's).
function Leaders.isRematch(memberId)
  if type(memberId) ~= "string" then return false end
  return memberId:sub(-#Leaders.MEMBER_SUFFIX) == Leaders.MEMBER_SUFFIX
    or memberId:sub(-#Leaders.HARD_SUFFIX) == Leaders.HARD_SUFFIX
end

-- Gives each Pokemon of a second team its ability from `abilities`
-- ({ [species] = ability id }) through Gleaming Abilities' exports `ab`
-- (list, setSlot).  Answers how many were set.
function Leaders.giveAbilities(party, ab, abilities)
  if type(party) ~= "table" or type(ab) ~= "table" or not (ab.list and ab.setSlot) then return 0 end
  local n = 0
  for _, mon in ipairs(party) do
    local id = type(mon) == "table" and abilities[mon.species]
    local list = id and ab.list(mon.species)
    for slot = 1, 3 do
      if list and list[slot] == id then
        if ab.setSlot(mon, slot) then n = n + 1 end
        break
      end
    end
  end
  return n
end

-- Their lines in the game's text pool.
function Leaders.installText(text)
  for class, lines in pairs(Leaders.LINES) do
    text[Leaders.textKey(class, "hello")] = lines[1]
    text[Leaders.textKey(class, "win")] = lines[2]
  end
  text[Leaders.TEXT_PREFIX .. "tomorrow"] = Leaders.TOMORROW
end

-- ------------------------------------------------------------ the script

local function say(key)
  return { { op = "opentext" }, { op = "writetext", text = key }, { op = "waitbutton" }, { op = "closetext" } }
end

local function append(rows, more)
  for _, r in ipairs(more) do rows[#rows + 1] = r end
  return rows
end

-- The script a talk to `class` runs once the rematches are open:
-- `classIndex` the class's number, `member` the second team's.  With the
-- day's rematch done, the "tomorrow" line only.  `bp` (Gleaming Frontier
-- installed): the win pays that many Battle Points.
function Leaders.script(class, classIndex, member, foughtToday, bp)
  local tomorrow = Leaders.TEXT_PREFIX .. "tomorrow"
  local rows = { { op = "faceplayer" } }
  if foughtToday then
    append(rows, say(tomorrow))
    rows[#rows + 1] = { op = "end" }
    return rows
  end
  append(rows, say(Leaders.textKey(class, "hello")))
  append(rows, {
    { op = "winlosstext", winText = Leaders.textKey(class, "win"), lossText = nil },
    { op = "loadtrainer", class = classIndex, member = member, args = { classIndex, member } },
    { op = "startbattle" },
    { op = "reloadmapafterbattle" },
    -- Reached only after a win: a loss whites out and unwinds the list.
    { op = "modcommand", verb = Leaders.WON, args = { class } },
  })
  if bp and bp > 0 then
    append(rows, { { op = "opentext" }, { op = "modcommand", verb = Leaders.PAY_BP, args = { bp } },
      { op = "closetext" } })
  end
  append(rows, say(tomorrow))
  rows[#rows + 1] = { op = "end" }
  return rows
end

return Leaders
