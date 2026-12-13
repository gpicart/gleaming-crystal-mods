-- The counters (docs/dev/events-plan.md, gleaming_records PR 1).
--
-- Crystal's save keeps none of these, so the mod keeps them in its own save
-- data (mod.save, one table per save file), counted from the day the mod is
-- installed:
--
--   trainerWins   trainer battles won (the Battle Tower's too; a link
--                 battle never)
--   wildKOs       wild Pokemon knocked out (a battle won against a wild
--                 Pokemon; caught or fled is not a knock-out)
--   caught        Pokemon caught (the Bug-Catching Contest's are only held
--                 until the judging, so Crystal does not announce them)
--   hatched       Eggs hatched
--   shiniesMet    shiny wild Pokemon met (caught or not)
--   steps         steps walked, on foot, on the bike or on the water
--   shiniesCaught shiny Pokemon caught (no row: the SHINY mark)
--
-- And Red beaten (redBeaten, the RED mark).
--
-- The play time is the save's own (save.playTime), so it counts from the
-- start of the game.
--
-- The catching tutorial and link battles count for nothing.  gen1recomp
-- announces `battle.started` and `battle.ended` twice for one Crystal
-- battle (the battle itself, then its screen); only the screen's notice is
-- read, since it is the one that knows the tutorial and a link battle.
--
-- Other mods add rows of their own (gleaming_daily's alphas, for example)
-- with `register`: the value is theirs to keep and to say.
local Counters = {}

Counters.KEY = "counters"
-- The highest a counter goes: seven digits.
Counters.MAX = 9999999

-- { key, the label }, in the order the RECORDS page will show them.
Counters.LIST = {
  { "trainerWins", "Trainers" }, { "wildKOs", "Wild KOs" }, { "caught", "Caught" },
  { "hatched", "Hatched" }, { "shiniesMet", "Shinies" }, { "steps", "Steps" },
  { "playTime", "Time" },
}

-- Counts kept but not shown as rows: the shinies caught (the SHINY mark of
-- RECORDS 2).
Counters.HIDDEN = { "shiniesCaught" }

local OWN = {}
for _, row in ipairs(Counters.LIST) do OWN[row[1]] = true end
for _, key in ipairs(Counters.HIDDEN) do OWN[key] = true end
OWN.playTime = nil

-- Red (Mt. Silver) beaten: Crystal writes it nowhere, so the mod keeps it.
Counters.RED_KEY = "redBeaten"
Counters.RED_CLASS = "RED"

-- The table of counts inside a mod.save-like store ({ get, set }).
function Counters.state(store)
  local t = store:get(Counters.KEY)
  if type(t) ~= "table" then
    t = {}
    store:set(Counters.KEY, t)
  end
  return t
end

function Counters.get(store, key)
  local t = store and store:get(Counters.KEY)
  local n = type(t) == "table" and tonumber(t[key]) or 0
  return math.floor(n)
end

-- Adds `n` (1 by default) to an own counter; returns the new count.  A key
-- that is not one of the mod's own is refused (nil): another mod's row keeps
-- its own value.
function Counters.add(store, key, n)
  if not (store and OWN[key]) then return nil end
  local t = Counters.state(store)
  t[key] = math.min(Counters.MAX, math.max(0, (tonumber(t[key]) or 0) + (n or 1)))
  return t[key]
end

-- Sets an own counter (the debug menu's rows); returns the value kept.
function Counters.set(store, key, n)
  if not (store and OWN[key]) then return nil end
  local t = Counters.state(store)
  t[key] = math.min(Counters.MAX, math.max(0, math.floor(tonumber(n) or 0)))
  return t[key]
end

-- The play time as "H:MM", from the save.
function Counters.playTime(save)
  local t = type(save) == "table" and type(save.playTime) == "table" and save.playTime or {}
  return ("%d:%02d"):format(math.floor(tonumber(t.hours) or 0), math.floor(tonumber(t.minutes) or 0))
end

-- ------------------------------------------------------------------ rows

-- The rows other mods added: { key, label, value = function(save) -> text }.
Counters.extra = {}

-- Adds (or replaces, by key) another mod's row.  `row.after` puts it after
-- one of the mod's own rows; without it the row goes last.
function Counters.register(row)
  if type(row) ~= "table" or type(row.key) ~= "string" or OWN[row.key] or row.key == "playTime" then
    return false
  end
  if type(row.label) ~= "string" or type(row.value) ~= "function" then return false end
  for i, r in ipairs(Counters.extra) do
    if r.key == row.key then
      Counters.extra[i] = row
      return true
    end
  end
  Counters.extra[#Counters.extra + 1] = row
  return true
end

-- Every row, in order: { key, label, value }, `value` the text to show.
function Counters.rows(store, save)
  local out = {}
  local after = {}
  local last = {}
  for _, r in ipairs(Counters.extra) do
    if r.after and (OWN[r.after] or r.after == "playTime") then
      after[r.after] = after[r.after] or {}
      table.insert(after[r.after], r)
    else
      last[#last + 1] = r
    end
  end
  local function extraRow(r)
    local ok, text = pcall(r.value, save)
    out[#out + 1] = { key = r.key, label = r.label, value = ok and text ~= nil and tostring(text) or "-" }
  end
  for _, row in ipairs(Counters.LIST) do
    local key = row[1]
    local value = key == "playTime" and Counters.playTime(save) or tostring(Counters.get(store, key))
    out[#out + 1] = { key = key, label = row[2], value = value }
    for _, r in ipairs(after[key] or {}) do extraRow(r) end
  end
  for _, r in ipairs(last) do extraRow(r) end
  return out
end

-- ------------------------------------------------------------------ events

-- The battle screen's payload: the screen and its battle, or nil for the
-- battle's own notice (whose `battle` has no `battle` inside it).
local function screenOf(payload)
  local b = type(payload) == "table" and payload.battle
  if type(b) == "table" and type(b.battle) == "table" then return b, b.battle end
  return nil
end

local function shiny(mon)
  return type(mon) == "table" and (mon.shiny == true or (type(mon.dvs) == "table" and mon.dvs.shiny == true))
end

-- What was already counted, so a notice heard twice counts once.
Counters.seenStart = setmetatable({}, { __mode = "k" })
Counters.seenEnd = setmetatable({}, { __mode = "k" })
Counters.seenCaught = setmetatable({}, { __mode = "k" })

-- `battle.started`: a shiny wild Pokemon met.
function Counters.onStarted(store, payload)
  local screen, core = screenOf(payload)
  if not (store and screen) or Counters.seenStart[core] then return end
  Counters.seenStart[core] = true
  if screen.tutorial or screen.link or not core.wild then return end
  if shiny(core.enemy) then Counters.add(store, "shiniesMet") end
end

-- `battle.ended`: a trainer battle won, a wild Pokemon knocked out.
function Counters.onEnded(store, payload)
  local screen, core = screenOf(payload)
  if not (store and screen) or Counters.seenEnd[core] then return end
  Counters.seenEnd[core] = true
  if screen.tutorial or screen.link then return end
  local result = payload.result or core.outcome
  if result ~= "win" then return end
  Counters.add(store, core.wild and "wildKOs" or "trainerWins")
  local trainer = not core.wild and type(core.trainer) == "table" and core.trainer
  if trainer and (trainer.classId or trainer.class) == Counters.RED_CLASS then store:set(Counters.RED_KEY, true) end
end

-- `pokemon.caught`: once for each Pokemon (Crystal's naming screen can hold
-- the notice back until the name is given).
function Counters.onCaught(store, payload)
  local mon = type(payload) == "table" and payload.mon
  if not store then return end
  if type(mon) == "table" then
    if Counters.seenCaught[mon] then return end
    Counters.seenCaught[mon] = true
  end
  Counters.add(store, "caught")
  if shiny(mon) then Counters.add(store, "shiniesCaught") end
end

-- Listens to the game's notices.  `store` is a function returning the
-- mod.save-like store (nil while no game is loaded).
function Counters.listen(events, store)
  events:on("battle.started", function(p) Counters.onStarted(store(), p) end)
  events:on("battle.ended", function(p) Counters.onEnded(store(), p) end)
  events:on("pokemon.caught", function(p) Counters.onCaught(store(), p) end)
  events:on("egg.hatched", function() Counters.add(store(), "hatched") end)
  events:on("world.stepped", function() Counters.add(store(), "steps") end)
end

return Counters
