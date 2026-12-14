-- The weekly cup (docs/dev/casual-cup-shiny-plan.md, part 1), the rules'
-- side: the week, its rule, the record kept in the mod's save, the checks
-- of an entry and the RESULTS lines.  Pure: no game, no engine.
--
--   * the week: the day (Gleaming Clock's counter, or the computer's date
--     as days since 1970-01-01) in sevens, from Monday;
--   * five rules, one a week in turn: LITTLE, MONOTYPE, INVERSE, NO ITEMS
--     and RENTAL;
--   * one entry a week, won or lost; a refused entry is not spent;
--   * the record: { week = the week entered, wins, byRule = { RULE = n },
--     rivalWins = { kris = n, cap = n, laser = n } (finals won against
--     each), rivalNext } under the save's "cup";
--   * the rival (Gleaming Rivals): Kris (Chris) in the final every other
--     week; once Cap's and Laser's last story battles are won, Cap, Laser
--     and Kris in turn, the turn moving on once one has been fought.
local Cup = {}

Cup.KEY = "cup"
Cup.RULES = { "LITTLE", "MONOTYPE", "INVERSE", "NO_ITEMS", "RENTAL" }
Cup.NAMES = { LITTLE = "LITTLE", MONOTYPE = "MONOTYPE", INVERSE = "INVERSE", NO_ITEMS = "NO ITEMS",
  RENTAL = "RENTAL" }
Cup.SIZE = 3
Cup.LEVEL = 50
Cup.WEEK = 7
-- 1970-01-01 was a Thursday: three days on, every week starts on Monday.
Cup.MONDAY = 3

-- 18 glyphs a line.
Cup.TEXT = {
  greeting = "Welcome to the\nweekly CUP!\fThis week's rule\nis %s.",
  LITTLE = "Only #MON that\ncan evolve and\vhave not evolved.",
  MONOTYPE = "Your three must\nshare a type.",
  INVERSE = "Any #MON, but\ntype matchups are\vturned around!",
  NO_ITEMS = "Any #MON, but\nnobody holds an\vitem.",
  RENTAL = "You'll battle with\n#MON I lend\vyou. Pick three!",
  menu = "What would you\nlike to do?",
  enter = "Three #MON,\nall at level 50.\fPick your first.",
  second = "Now your second.",
  third = "And your third.",
  same = "That one is in\nalready.",
  later = "Come back any\ntime this week!",
  done = "You've had this\nweek's CUP.\fCome back next\nweek!",
  refuseEgg = "An EGG can't\nenter.",
  refuseLittle = "%s can't\nenter: it evolved\vor can't evolve.",
  refuseMono = "Those three don't\nshare a type.",
  refuseSpecies = "Two of the same\n#MON can't\venter.",
  refuseItems = "Two #MON can't\nhold the same\vitem.",
  rentalPick = "Pick three of my\n#MON.",
  stripped = "Your #MON will\nbattle without\vtheir items.",
  ready = "Three battles in\na row, healed in\vbetween.\fGood luck!",
  next = "Battle %d of 3!",
  lost = "That's the CUP\nover for you.",
  won = "You won the\n%s CUP!",
  bp = "{PLAYER} got\n%d BP!",
  item = "{PLAYER} received\n%s!",
  win = "You're too good!",
  loss = "The CUP is mine!",
  results = "CUPS won:",
  resultRow = "%s %d",
  rivalRow = "Finals VS %s %d",
  noResults = "No CUPS won yet.",
}
-- The prizes: BP_CUP for the cup, BP_FIGHT for each battle won short of
-- it; every cup won a GOLD CAP with Gleaming IVs, or BP_NO_CAP more.
Cup.FIGHTS = 3
Cup.BP_CUP, Cup.BP_FIGHT, Cup.BP_NO_CAP = 8, 2, 16

function Cup.points(wins)
  wins = math.floor(tonumber(wins) or 0)
  if wins >= Cup.FIGHTS then return Cup.BP_CUP end
  return Cup.BP_FIGHT * math.max(0, wins)
end

-- The rival waits in the final every other week.
function Cup.rivalWeek(day) return Cup.week(day) % 2 == 1 end

-- The rivals' turn once Cap and Laser are retired.
Cup.RIVALS = { "cap", "laser", "kris" }
local RIVAL = { cap = true, laser = true, kris = true }

-- Who waits in a rival week's final: Kris until Cap's and Laser's last
-- story battles are won (`retired`), then the turn.
function Cup.rivalOf(r, retired)
  if not retired then return "kris" end
  return RIVAL[r and r.rivalNext] and r.rivalNext or Cup.RIVALS[1]
end

-- The final against `key` fought: the turn moves on (once retired).
function Cup.fought(store, key, retired)
  if not retired then return end
  local r = Cup.record(store)
  for i, k in ipairs(Cup.RIVALS) do
    if k == key then r.rivalNext = Cup.RIVALS[i % #Cup.RIVALS + 1] end
  end
  Cup.save(store, r)
end

Cup.MENU = { "ENTER", "RESULTS", "CANCEL" }
Cup.MENU_DONE = { "RESULTS", "CANCEL" }

-- ------------------------------------------------------------ the week

-- Days since 1970-01-01 of a calendar date (as Gleaming Daily's Today: no
-- os.time, so no time zone or daylight saving moves it).
function Cup.civilDays(year, month, day)
  year = month <= 2 and year - 1 or year
  local era = math.floor(year / 400)
  local yoe = year - era * 400
  local mp = (month + 9) % 12
  local doy = math.floor((153 * mp + 2) / 5) + day - 1
  local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
  return era * 146097 + doe - 719468
end

-- The day: Gleaming Clock's counter (`clock`, its exports), else the
-- computer's local date (`stamp`, an os.time value, for tests).
function Cup.today(clock, stamp)
  if type(clock) == "table" and type(clock.day) == "function" then
    local ok, day = pcall(clock.day)
    if ok and type(day) == "number" then return math.floor(day) end
  end
  local t = os.date("*t", stamp)
  return Cup.civilDays(t.year, t.month, t.day)
end

function Cup.week(day)
  return math.floor(((tonumber(day) or 0) + Cup.MONDAY) / Cup.WEEK)
end

function Cup.rule(day)
  return Cup.RULES[Cup.week(day) % #Cup.RULES + 1]
end

-- The day this week's rule ends on (the next Monday's day).
function Cup.nextWeek(day)
  return (Cup.week(day) + 1) * Cup.WEEK - Cup.MONDAY
end

-- ------------------------------------------------------------ the record

local function whole(n) return math.max(0, math.floor(tonumber(n) or 0)) end

-- The record in `store` (anything with get/set), mended where broken.
function Cup.record(store)
  local r = store and store:get(Cup.KEY)
  if type(r) ~= "table" then r = {} end
  r.wins = whole(r.wins)
  if type(r.byRule) ~= "table" then r.byRule = {} end
  for _, rule in ipairs(Cup.RULES) do r.byRule[rule] = whole(r.byRule[rule]) end
  local rw = r.rivalWins
  if type(rw) ~= "table" then rw = { kris = rw } end
  r.rivalWins = { kris = whole(rw.kris), cap = whole(rw.cap), laser = whole(rw.laser) }
  if not RIVAL[r.rivalNext] then r.rivalNext = nil end
  if r.week ~= nil then r.week = tonumber(r.week) end
  return r
end

function Cup.save(store, r)
  if store then store:set(Cup.KEY, r) end
end

function Cup.entered(r, day)
  return r.week ~= nil and r.week == Cup.week(day)
end

-- Spends this week's entry.
function Cup.enter(store, day)
  local r = Cup.record(store)
  r.week = Cup.week(day)
  Cup.save(store, r)
  return r
end

-- A cup won under `rule` (and against the rival `rival`: "kris", "cap",
-- "laser"; true is Kris).
function Cup.won(store, rule, rival)
  local r = Cup.record(store)
  r.wins = r.wins + 1
  if r.byRule[rule] ~= nil then r.byRule[rule] = r.byRule[rule] + 1 end
  if rival == true then rival = "kris" end
  if RIVAL[rival] then r.rivalWins[rival] = r.rivalWins[rival] + 1 end
  Cup.save(store, r)
  return r
end

-- ------------------------------------------------------------ the rules

local function typesOf(pokemon, id)
  local row = pokemon and pokemon[id]
  local t = type(row) == "table" and row.types or {}
  local out = {}
  if t[1] then out[1] = t[1] end
  if t[2] and t[2] ~= t[1] then out[#out + 1] = t[2] end
  return out
end
Cup.typesOf = typesOf

-- What each species evolves from.  Kept per table.
local preOf = setmetatable({}, { __mode = "k" })
local function evolvedFrom(pokemon, id)
  local pre = preOf[pokemon]
  if not pre then
    pre = {}
    for from, def in pairs(pokemon or {}) do
      for _, e in ipairs(type(def) == "table" and def.evolutions or {}) do
        if type(e) == "table" and type(e.into) == "string" then pre[e.into] = from end
      end
    end
    preOf[pokemon] = pre
  end
  return pre[id]
end

local function evolves(pokemon, id)
  local def = pokemon and pokemon[id]
  for _, e in ipairs(type(def) == "table" and def.evolutions or {}) do
    if type(e) == "table" and type(e.into) == "string" then return true end
  end
  return false
end

-- LITTLE's species: can still evolve, did not evolve from anything (Pichu
-- yes, Pikachu no).
function Cup.little(pokemon, id)
  return evolves(pokemon, id) and evolvedFrom(pokemon, id) == nil
end

-- The types all of `ids` share, sorted.
function Cup.shared(pokemon, ids)
  local count = {}
  for _, id in ipairs(ids) do
    for _, t in ipairs(typesOf(pokemon, id)) do count[t] = (count[t] or 0) + 1 end
  end
  local out = {}
  for t, n in pairs(count) do if n == #ids then out[#out + 1] = t end end
  table.sort(out)
  return out
end

local function isEgg(mon)
  return type(mon) ~= "table" or mon.isEgg == true or mon.egg == true or mon.species == "EGG"
end

local function held(mon)
  local item = mon.item
  if item == nil or item == 0 or item == "NO_ITEM" or item == "" then return nil end
  return item
end

-- The entry checked.  `mons`: the three party Pokemon; `name(mon)` writes a
-- Pokemon's name for the refusals; `egg(mon)` (the engine's
-- Breeding.isEgg) says an Egg.  Answers true, nil, the shared types
-- (MONOTYPE); or false and the steward's line.  The Battle Tower's clauses
-- hold under every rule: no Eggs, no two of a species, no two holding the
-- same item (but under NO ITEMS, where nobody holds anything).
function Cup.check(rule, mons, pokemon, name, egg)
  local ids, species, items = {}, {}, {}
  for i, mon in ipairs(mons) do
    if isEgg(mon) or (egg and egg(mon)) then return false, Cup.TEXT.refuseEgg end
    ids[i] = mon.species
    if species[mon.species] then return false, Cup.TEXT.refuseSpecies end
    species[mon.species] = true
    local item = held(mon)
    if item and rule ~= "NO_ITEMS" then
      if items[item] then return false, Cup.TEXT.refuseItems end
      items[item] = true
    end
  end
  if rule == "LITTLE" then
    for i, id in ipairs(ids) do
      if not Cup.little(pokemon, id) then
        local n = name and name(mons[i]) or tostring(id)
        return false, Cup.TEXT.refuseLittle:format(n)
      end
    end
  elseif rule == "MONOTYPE" then
    local shared = Cup.shared(pokemon, ids)
    if #shared == 0 then return false, Cup.TEXT.refuseMono end
    return true, nil, shared
  end
  return true
end

-- ------------------------------------------------------------ RESULTS

-- One line per rule, and the finals won against each rival (`names`:
-- { kris = name, cap = name, laser = name } with Gleaming Rivals; a
-- string is Kris's).
function Cup.resultLines(r, names)
  if type(names) == "string" then names = { kris = names } end
  if r.wins == 0 then return { Cup.TEXT.noResults } end
  local lines = {}
  for _, rule in ipairs(Cup.RULES) do
    lines[#lines + 1] = Cup.TEXT.resultRow:format(Cup.NAMES[rule], r.byRule[rule] or 0)
  end
  for _, key in ipairs({ "kris", "cap", "laser" }) do
    local n = r.rivalWins[key] or 0
    if names and names[key] and n > 0 then lines[#lines + 1] = Cup.TEXT.rivalRow:format(names[key], n) end
  end
  return lines
end

-- The lines as text boxes of two, after "CUPS won:".
function Cup.resultText(lines)
  if #lines == 1 and lines[1] == Cup.TEXT.noResults then return lines[1] end
  local out = Cup.TEXT.results
  for i, line in ipairs(lines) do
    out = out .. (i % 2 == 1 and "\f" or "\n") .. line
  end
  return out
end

return Cup
