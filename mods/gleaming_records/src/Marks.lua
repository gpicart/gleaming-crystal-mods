-- The marks (docs/dev/events-plan.md, gleaming_records PR 3): things done
-- once, read from the save when the card opens.  Each is a row of the
-- trainer card's RECORDS 2 page, with ■ once it is done.
--
--   champion   the Hall of Fame entered
--   badges     the sixteen badges, Johto's and Kanto's
--   red        Red beaten on Mt. Silver (Crystal writes it nowhere: the
--              mod keeps it, from the day it is installed)
--   dex        every species caught but Mew and Celebi, which Crystal only
--              gives at an event (src/EventOnly.lua: Gleaming Celebi has
--              Celebi counted)
--   unown      the 26 Unown caught
--   shiny      a shiny Pokemon caught (counted from the day the mod is
--              installed)
--   tower      the Battle Tower won (seven in a row: its prize was paid)
--   beasts     Raikou, Entei and Suicune caught
--   lugia      Lugia caught
--   hoOh       Ho-Oh caught
--   gyarados   the red Gyarados of the Lake of Rage fought
--   sudowoodo  the Sudowoodo on Route 36 fought
--   snorlax    the Snorlax by Diglett's Cave fought
--   level100   a Pokemon at level 100, in the party or a box
--   eevee      Vaporeon, Jolteon, Flareon, Espeon and Umbreon caught
--
-- Other mods add marks of their own with `register`.
local EventOnly = require((...):gsub("Marks$", "EventOnly"))

local Marks = {}

Marks.LIST = {
  { "champion", "Champion" }, { "badges", "16 Badges" }, { "red", "Red" }, { "dex", "Pokédex" },
  { "unown", "Unown" }, { "shiny", "Shiny" }, { "tower", "Tower" },
  { "beasts", "Beasts" }, { "lugia", "Lugia" }, { "hoOh", "Ho-Oh" }, { "gyarados", "Red Gyarados" },
  { "sudowoodo", "Sudowoodo" }, { "snorlax", "Snorlax" }, { "level100", "Lv. 100" }, { "eevee", "Eeveelutions" },
}
Marks.BEASTS = { "RAIKOU", "ENTEI", "SUICUNE" }
Marks.EEVEE = { "VAPOREON", "JOLTEON", "FLAREON", "ESPEON", "UMBREON" }
-- Crystal's event flags (constants/event_flags.asm) set once the battle
-- was fought, whatever its end.
Marks.EVENTS = {
  gyarados = "EVENT_LAKE_OF_RAGE_RED_GYARADOS",
  sudowoodo = "EVENT_FOUGHT_SUDOWOODO",
  snorlax = "EVENT_FOUGHT_SNORLAX",
}
-- The species the Pokedex mark does not ask for (unless counted).
Marks.EVENT_ONLY = EventOnly.SPECIES
Marks.UNOWN = 26
Marks.RED = "RED"

local function count(set)
  local n = 0
  for _, v in pairs(type(set) == "table" and set or {}) do if v then n = n + 1 end end
  return n
end

-- The species the Pokedex mark asks for, caught and in all.
function Marks.dexCount(save, data)
  local caught = type(save) == "table" and save.pokedex and save.pokedex.caught or {}
  local have, all = 0, 0
  for id, def in pairs(data and data.pokemon or {}) do
    if type(id) == "string" and id ~= "EGG" and type(def) == "table" and def.baseStats
      and not EventOnly.leftOut(id) then
      all = all + 1
      if caught[id] then have = have + 1 end
    end
  end
  return have, all
end

local function caughtAll(save, list)
  local caught = type(save.pokedex) == "table" and type(save.pokedex.caught) == "table" and save.pokedex.caught or {}
  for _, id in ipairs(list) do if not caught[id] then return false end end
  return true
end

-- A Pokemon at level 100 in the party or a box.
function Marks.level100(save)
  for _, mon in ipairs(type(save.party) == "table" and save.party or {}) do
    if type(mon) == "table" and (tonumber(mon.level) or 0) >= 100 then return true end
  end
  for _, box in pairs(type(save.boxes) == "table" and save.boxes or {}) do
    for _, mon in pairs(type(box) == "table" and box or {}) do
      if type(mon) == "table" and (tonumber(mon.level) or 0) >= 100 then return true end
    end
  end
  return false
end

-- { key -> true/false }.  `env`: hofEntered, red (the mod's record),
-- shinyCaught (the mod's count), data (the game's data), event(name) (an
-- event flag of Crystal's, by its name).
function Marks.compute(save, env)
  save = type(save) == "table" and save or {}
  env = env or {}
  local player = type(save.player) == "table" and save.player or {}
  local have, all = Marks.dexCount(save, env.data)
  local tower = type(save.battleTower) == "table" and save.battleTower or {}
  local function event(name) return type(env.event) == "function" and env.event(name) == true end
  return {
    champion = env.hofEntered and true or false,
    badges = count(player.badges) + count(player.kantoBadges) >= 16,
    red = env.red and true or false,
    dex = all > 0 and have >= all,
    unown = #(type(save.unownDex) == "table" and save.unownDex or {}) >= Marks.UNOWN,
    shiny = (tonumber(env.shinyCaught) or 0) > 0,
    tower = tower.reward ~= nil or (tonumber(tower.best) or 0) >= 7,
    beasts = caughtAll(save, Marks.BEASTS),
    lugia = caughtAll(save, { "LUGIA" }),
    hoOh = caughtAll(save, { "HO_OH" }),
    gyarados = event(Marks.EVENTS.gyarados),
    sudowoodo = event(Marks.EVENTS.sudowoodo),
    snorlax = event(Marks.EVENTS.snorlax),
    level100 = Marks.level100(save),
    eevee = caughtAll(save, Marks.EEVEE),
  }
end

-- Other mods' marks: { key, label, met = function(save) -> bool, after =
-- one of the marks' keys or nil (last) }.  `done` is read as `met`.
Marks.extra = {}
function Marks.register(mark)
  if type(mark) ~= "table" then return false end
  local met = mark.met or mark.done
  if type(mark.key) ~= "string" or type(mark.label) ~= "string" or type(met) ~= "function" then
    return false
  end
  for _, own in ipairs(Marks.LIST) do if own[1] == mark.key then return false end end
  local entry = { key = mark.key, label = mark.label, met = met, after = mark.after }
  for i, m in ipairs(Marks.extra) do
    if m.key == mark.key then
      Marks.extra[i] = entry
      return true
    end
  end
  Marks.extra[#Marks.extra + 1] = entry
  return true
end

-- Every mark in order: { key, label, met, done } (done = met).
function Marks.rows(save, env)
  local done = Marks.compute(save, env)
  local out = {}
  local function extra(m)
    local ok, yes = pcall(m.met, save)
    local met = ok and yes and true or false
    out[#out + 1] = { key = m.key, label = m.label, met = met, done = met }
  end
  local after, last = {}, {}
  for _, m in ipairs(Marks.extra) do
    if m.after then
      after[m.after] = after[m.after] or {}
      table.insert(after[m.after], m)
    else
      last[#last + 1] = m
    end
  end
  local placed = {}
  local function place(key)
    for _, m in ipairs(after[key] or {}) do
      placed[m] = true
      extra(m)
      place(m.key)
    end
  end
  for _, m in ipairs(Marks.LIST) do
    out[#out + 1] = { key = m[1], label = m[2], met = done[m[1]], done = done[m[1]] }
    place(m[1])
  end
  for _, m in ipairs(last) do
    placed[m] = true
    extra(m)
    place(m.key)
  end
  -- A mark placed after a key nobody has goes last.
  for _, m in ipairs(Marks.extra) do
    if not placed[m] and m.after then extra(m) end
  end
  return out
end

return Marks
