-- Crystal's own weekly life as AGENDA entries (docs/dev/events-plan.md,
-- gleaming_agenda PR 1), added to the registry like any other mod's.
--
--   Crystal.WEEK              the things Crystal fixes to weekdays, each with
--                             `check`: where the game decides it, for the
--                             driver (tests/drivers/week.lua), which walks
--                             that script of the real game for each weekday
--   Crystal.register(reg, engine)
--                             adds the week entries and the Today and You
--                             rows; `engine` = { Swarm, Buena } (the
--                             engine's modules; either may be missing)
--
-- `check`: map, from ("objects" or "newmap", the map's callback, or
-- { coord = n }, its n-th coordinate event), and either `appear = n` (the
-- weekdays the script shows object n: Crystal's object numbering, the map's
-- n-th object is n + 1... as the script writes it) or `branch = "jump"` /
-- "stay" (the weekdays its VAR_WEEKDAY test sends elsewhere / lets through).
-- `assume` names the events and engine flags the walk takes as set.
--
-- Weekdays: 0 Sunday .. 6 Saturday (Crystal's SUNDAY .. SATURDAY).
local Crystal = {}

local SUN, MON, TUE, WED, THU, FRI, SAT = 0, 1, 2, 3, 4, 5, 6

local function event(name) return function(ctx) return ctx.event(name) end end
local function flag(name) return function(ctx) return ctx.flag(name) end end
local function visited(map) return function(ctx) return ctx.visited(map) end end
local function always() return true end
local function all(...)
  local fns = { ... }
  return function(ctx)
    for _, f in ipairs(fns) do if not f(ctx) then return false end end
    return true
  end
end

local function sibling(id, name, map, day, object, assume)
  return { id = id, icon = "sibling", title = name, map = map, days = { day },
    shown = event("EVENT_MET_" .. name:upper() .. "_OF_" .. ({ [0] = "SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY",
      "THURSDAY", "FRIDAY", "SATURDAY" })[day]),
    check = { map = map, from = "objects", appear = object, assume = assume } }
end

Crystal.WEEK = {
  { id = "contest", icon = "contest", title = "Bug Contest", map = "NATIONAL_PARK", days = { TUE, THU, SAT },
    shown = always, done = flag("ENGINE_DAILY_BUG_CONTEST"),
    check = { map = "ROUTE_36_NATIONAL_PARK_GATE", from = "objects", branch = "jump" } },
  sibling("monica", "Monica", "ROUTE_40", MON, 10),
  sibling("tuscany", "Tuscany", "ROUTE_29", TUE, 8, { "ENGINE_ZEPHYRBADGE" }),
  sibling("wesley", "Wesley", "LAKE_OF_RAGE", WED, 11),
  sibling("arthur", "Arthur", "ROUTE_36", THU, 8),
  sibling("frieda", "Frieda", "ROUTE_32", FRI, 14),
  sibling("santos", "Santos", "BLACKTHORN_CITY", SAT, 9),
  sibling("sunny", "Sunny", "ROUTE_37", SUN, 6),
  { id = "lapras", icon = "wave", title = "Lapras", map = "UNION_CAVE_B2F", days = { FRI },
    shown = event("EVENT_GOT_HM03_SURF"), done = flag("ENGINE_UNION_CAVE_LAPRAS"),
    check = { map = "UNION_CAVE_B2F", from = "objects", appear = 7 } },
  { id = "clefairy", icon = "moon", title = "Clefairy dance", map = "MOUNT_MOON_SQUARE", days = { MON },
    period = "nite", shown = event("EVENT_BEAT_ELITE_FOUR"), done = flag("ENGINE_MT_MOON_SQUARE_CLEFAIRY"),
    check = { map = "MOUNT_MOON_SQUARE", from = { coord = 1 }, appear = 2, period = "nite" } },
  { id = "bargain", icon = "market", title = "Bargains", map = "GOLDENROD_UNDERGROUND", days = { MON },
    period = "morn", shown = visited("GOLDENROD_UNDERGROUND"),
    check = { map = "GOLDENROD_UNDERGROUND", from = "objects", appear = 7, period = "morn" } },
  { id = "barberOlder", icon = "scissors", title = "Haircut", map = "GOLDENROD_UNDERGROUND",
    days = { TUE, THU, SAT }, shown = visited("GOLDENROD_UNDERGROUND"),
    check = { map = "GOLDENROD_UNDERGROUND", from = "objects", appear = 8 } },
  { id = "barberYounger", icon = "scissors", title = "Haircut", map = "GOLDENROD_UNDERGROUND",
    days = { SUN, WED, FRI }, shown = visited("GOLDENROD_UNDERGROUND"),
    check = { map = "GOLDENROD_UNDERGROUND", from = "objects", appear = 9 } },
  { id = "herbs", icon = "market", title = "Herb shop", map = "GOLDENROD_UNDERGROUND", days = { SUN, SAT },
    shown = visited("GOLDENROD_UNDERGROUND"),
    check = { map = "GOLDENROD_UNDERGROUND", from = "objects", appear = 10 } },
  { id = "deptStoreTM", icon = "present", title = "TM gift", map = "GOLDENROD_DEPT_STORE_5F", where = "Dept. Store",
    days = { SUN }, shown = visited("GOLDENROD_DEPT_STORE_5F"),
    check = { map = "GOLDENROD_DEPT_STORE_5F", from = "objects", appear = 7 } },
  { id = "rivalPlateau", icon = "swords", title = "Rival", map = "INDIGO_PLATEAU_POKECENTER_1F",
    where = "Indigo Plateau", days = { MON, WED },
    shown = all(event("EVENT_BEAT_RIVAL_IN_MT_MOON"), flag("ENGINE_FLYPOINT_INDIGO_PLATEAU")),
    done = flag("ENGINE_INDIGO_PLATEAU_RIVAL_FIGHT"),
    check = { map = "INDIGO_PLATEAU_POKECENTER_1F", from = { coord = 1 }, appear = 5,
      assume = { "EVENT_BEAT_RIVAL_IN_MT_MOON" } } },
  { id = "rivalDen", icon = "swords", title = "Rival", map = "DRAGONS_DEN_B1F", days = { TUE, THU },
    shown = event("EVENT_BEAT_RIVAL_IN_MT_MOON"),
    check = { map = "DRAGONS_DEN_B1F", from = "newmap", appear = 4, assume = { "EVENT_BEAT_RIVAL_IN_MT_MOON" } } },
  { id = "shipOlivine", icon = "ship", title = "S.S. Aqua", map = "OLIVINE_PORT", days = { MON, FRI },
    shown = function(ctx) return ctx.item("S_S_TICKET") end,
    check = { map = "OLIVINE_PORT", from = { coord = 1 }, branch = "stay",
      assume = { "EVENT_FAST_SHIP_FIRST_TIME" } } },
  { id = "shipVermilion", icon = "ship", title = "S.S. Aqua", map = "VERMILION_PORT", days = { SUN, WED },
    shown = function(ctx) return ctx.item("S_S_TICKET") end,
    check = { map = "VERMILION_PORT", from = { coord = 1 }, branch = "stay" } },
}

local function has(list, v)
  for _, x in ipairs(list) do if x == v then return true end end
  return false
end

-- The second line: "Route 40", "Mt. Moon Square - Night".
function Crystal.detail(ctx, map, where, period)
  local parts = { where or ctx.place(map) }
  if period then parts[#parts + 1] = ({ morn = "Morning", day = "Day", nite = "Night" })[period] end
  return table.concat(parts, " - ")
end

-- The phone's waiting offers: who is ready for a rematch, who keeps a gift,
-- from the engine flags' own names (ENGINE_<WHO>_READY_FOR_REMATCH,
-- ENGINE_<WHO>_HAS_<ITEM>).
function Crystal.offers(ctx)
  local order = ctx.data.gen2Constants and ctx.data.gen2Constants.engineFlagOrder or {}
  local rematch, gifts = {}, {}
  for _, name in ipairs(order) do
    local who = name:match("^ENGINE_(.-)_READY_FOR_REMATCH$")
    if who and ctx.flag(name) then rematch[#rematch + 1] = Crystal.name(who) end
    local giver, item = name:match("^ENGINE_(.-)_HAS_(.+)$")
    if giver and giver ~= "DAY_CARE_MAN" and giver ~= "DAY_CARE_LADY" and ctx.flag(name) then
      gifts[#gifts + 1] = Crystal.name(giver) .. (item ~= "ITEM" and (" (" .. Crystal.name(item) .. ")") or "")
    end
  end
  return rematch, gifts
end

-- "JOSE" -> "Jose", "PINK_BOW" -> "Pink Bow".
function Crystal.name(word)
  local out = {}
  for w in tostring(word):gmatch("[^_]+") do out[#out + 1] = w:sub(1, 1) .. w:sub(2):lower() end
  return table.concat(out, " ")
end

-- The swarms on now: { species, map } each.
Crystal.FISHING = { [1] = { "QWILFISH", "ROUTE_32" }, [2] = { "REMORAID", "ROUTE_12" } }
function Crystal.swarms(ctx, Swarm)
  local out = {}
  if not Swarm then return out end
  for _, kind in ipairs({ "DUNSPARCE", "YANMA" }) do
    local ok, map = pcall(Swarm.mapId, ctx.save, kind)
    if ok and type(map) == "string" then out[#out + 1] = { species = kind, map = map } end
  end
  local ok, fish = pcall(Swarm.fishing, ctx.save)
  local f = ok and Crystal.FISHING[fish]
  if f then out[#out + 1] = { species = f[1], map = f[2] } end
  return out
end

-- Kurt holds an Apricorn of the player's (constants/event_flags.asm
-- EVENT_GAVE_KURT_*_APRICORN).
Crystal.KURT_EVENTS = { "EVENT_GAVE_KURT_RED_APRICORN", "EVENT_GAVE_KURT_BLU_APRICORN",
  "EVENT_GAVE_KURT_YLW_APRICORN", "EVENT_GAVE_KURT_GRN_APRICORN", "EVENT_GAVE_KURT_WHT_APRICORN",
  "EVENT_GAVE_KURT_BLK_APRICORN", "EVENT_GAVE_KURT_PNK_APRICORN" }

function Crystal.today(ctx, engine)
  engine = engine or {}
  local rows = {}
  for _, e in ipairs(Crystal.WEEK) do
    if has(e.days, ctx.weekday) and e.shown(ctx) then
      rows[#rows + 1] = { icon = e.icon, title = e.title, detail = Crystal.detail(ctx, e.map, e.where, e.period),
        map = e.map, done = e.done and e.done(ctx) or false }
    end
  end
  for _, s in ipairs(Crystal.swarms(ctx, engine.Swarm)) do
    rows[#rows + 1] = { icon = "swarm", title = "Swarm", detail = ctx.species(s.species) .. " - " .. ctx.place(s.map),
      map = s.map }
  end
  if ctx.flag("ENGINE_GOLDENROD_DEPT_STORE_SALE_IS_ON") then
    rows[#rows + 1] = { icon = "market", title = "Sale", detail = "Dept. Store roof",
      map = "GOLDENROD_DEPT_STORE_ROOF" }
  end
  local lucky = tonumber(ctx.save.luckyNumber)
  if lucky or ctx.visited("RADIO_TOWER_1F") then
    rows[#rows + 1] = { icon = "lucky", title = "Lucky Number",
      detail = lucky and ("No. %05d"):format(lucky % 100000) or "Radio Tower",
      map = "RADIO_TOWER_1F", done = ctx.flag("ENGINE_LUCKY_NUMBER_SHOW") }
  end
  if ctx.visited("RADIO_TOWER_2F") then
    local word
    if engine.Buena and ctx.flag("ENGINE_BUENAS_PASSWORD") then
      local ok, category, index = pcall(engine.Buena.captured, ctx.save, ctx.data)
      if ok and category then
        local ok2, w = pcall(engine.Buena.word, ctx.data, category, index)
        word = ok2 and w or nil
      end
    end
    rows[#rows + 1] = { icon = "radio", title = "Buena's Password",
      detail = word and ("Password: " .. ctx.species(word)) or "On the radio at night",
      map = "RADIO_TOWER_2F", done = ctx.flag("ENGINE_BUENAS_PASSWORD_2") }
  end
  return rows
end

function Crystal.you(ctx)
  local rows = {}
  local rematch, gifts = Crystal.offers(ctx)
  if #rematch > 0 then
    rows[#rows + 1] = { icon = "swords", title = "Rematch", names = rematch, count = #rematch }
  end
  if #gifts > 0 then
    rows[#rows + 1] = { icon = "present", title = "Gifts", names = gifts, count = #gifts }
  end
  for _, name in ipairs(Crystal.KURT_EVENTS) do
    if ctx.event(name) then
      local making = ctx.flag("ENGINE_KURT_MAKING_BALLS")
      rows[#rows + 1] = { icon = "ball", title = "Kurt", detail = making and "Ball ready tomorrow" or "Ball ready",
        map = "KURTS_HOUSE" }
      break
    end
  end
  local dc = ctx.save.dayCare
  if type(dc) == "table" and dc.hasEgg then
    rows[#rows + 1] = { icon = "egg", title = "Day-Care", detail = "An Egg is waiting", map = "ROUTE_34" }
  end
  return rows
end

function Crystal.register(reg, engine)
  for _, e in ipairs(Crystal.WEEK) do
    assert(reg:add({ id = "gleaming_agenda." .. e.id, kind = "week", icon = e.icon, title = e.title, map = e.map,
      where = e.where, days = e.days, period = e.period, shown = e.shown, order = 10 }))
  end
  assert(reg:add({ id = "gleaming_agenda.today", kind = "row", page = "today", order = 10,
    rows = function(ctx) return Crystal.today(ctx, engine) end }))
  assert(reg:add({ id = "gleaming_agenda.you", kind = "row", page = "you", order = 10,
    rows = function(ctx) return Crystal.you(ctx) end }))
end

return Crystal
