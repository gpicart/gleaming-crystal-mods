-- The summary's view (docs/dev/ui-plan.md, gleaming_party PR 2): what
-- src/SummaryView.lua draws, read off the engine's SummaryMenu, which keeps
-- the model (the Pokemon, the page, the cry, the switch to the next one,
-- the move screen).
--
--   Summary.view(menu, opts)  { page, egg, nickname, speciesName, dex,
--                               level, gender, shiny, status, pokerus,
--                               types, ot, id, met, exp..., stats, hp,
--                               maxHp, dvs, extra, extraMode, hiddenPower,
--                               itemName, itemDesc }
--
-- Crystal's numbers: the DVs (0-15, HP's made of the other four's low
-- bits) and the stat experience (0-65535, one Special for both); with
-- Gleaming EVs installed, its six EVs (opts.evs = that mod's `get`).
--
-- Pure: tested without LOVE.
local here = (...):gsub("Summary$", "")
local Party = require(here .. "Party")

local Summary = {}

Summary.STAT_KEYS = { "hp", "attack", "defense", "specialAttack", "specialDefense", "speed" }

-- Hidden Power's type by the Attack and Defense DVs' two low bits
-- (engine/battle/hidden_power.asm): 4 * (Atk % 4) + Def % 4.
Summary.HIDDEN_POWER = {
  "FIGHTING", "FLYING", "POISON", "GROUND", "ROCK", "BUG", "GHOST", "STEEL",
  "FIRE", "WATER", "GRASS", "ELECTRIC", "PSYCHIC_TYPE", "ICE", "DRAGON", "DARK",
}

-- caughtTime's values (engine/pokemon/caught_data.asm): 1 morning, 2 day,
-- 3 night; 0 not recorded.
Summary.TIMES = { "morning", "day", "night" }
-- CAUGHT_EGG_LEVEL: a hatched one's caught level.
Summary.EGG_LEVEL = 1
-- The caught location's byte for a trade (LANDMARK_EVENT's neighbour in
-- caught_data.asm: $7e).
Summary.TRADE_LOCATION = 0x7e

local function dv(dvs, key) return math.floor(tonumber((dvs or {})[key]) or 0) end

-- The HP DV: the low bit of Attack, Defense, Speed and Special, in that
-- order, high to low.
function Summary.hpDv(dvs)
  return (dv(dvs, "attack") % 2) * 8 + (dv(dvs, "defense") % 2) * 4 + (dv(dvs, "speed") % 2) * 2
    + dv(dvs, "special") % 2
end

-- The six DVs a row shows (Special for both specials).
function Summary.dvs(dvs)
  return { hp = Summary.hpDv(dvs), attack = dv(dvs, "attack"), defense = dv(dvs, "defense"),
    specialAttack = dv(dvs, "special"), specialDefense = dv(dvs, "special"), speed = dv(dvs, "speed") }
end

function Summary.hiddenPower(dvs)
  return Summary.HIDDEN_POWER[(dv(dvs, "attack") % 4) * 4 + dv(dvs, "defense") % 4 + 1]
end

-- Crystal's stat experience as six (Special for both specials).
function Summary.statExp(statExp)
  local s = statExp or {}
  local function n(key) return math.floor(tonumber(s[key]) or 0) end
  return { hp = n("hp"), attack = n("attack"), defense = n("defense"), specialAttack = n("special"),
    specialDefense = n("special"), speed = n("speed") }
end

-- The met line's parts: { time, level, place, egg, trade } or nil when
-- nothing was recorded.  `placeName(byte)` names a landmark.
function Summary.met(mon, placeName)
  local time = Summary.TIMES[tonumber(mon.caughtTime) or 0]
  local level = tonumber(mon.caughtLevel) or 0
  local location = tonumber(mon.caughtLocation) or 0
  if not time and level == 0 and location == 0 then return nil end
  local out = { time = time }
  if location == Summary.TRADE_LOCATION then
    out.trade = true
  else
    if level == Summary.EGG_LEVEL then out.egg = true elseif level > 0 then out.level = level end
    if location > 0 and placeName then
      local ok, name = pcall(placeName, location)
      if ok and name then out.place = Party.mixedCase(tostring(name):gsub("¯", " ")) end
    end
  end
  return out
end

local function identity(view, menu, mon)
  local def = menu.speciesDef and menu:speciesDef() or {}
  view.nickname = mon.nickname or mon.name or mon.species or "?"
  view.speciesName = Party.mixedCase(def.name or mon.species or "")
  view.dex = def.dex or 0
  view.level = mon.level or 1
  view.gender = mon.gender
  view.shiny = mon.shiny and true or false
  view.hp = mon.hp or 0
  view.maxHp = Party.maxHp(mon)
  view.status = mon.status
  local pokerus = tonumber(mon.pokerus) or 0
  if pokerus > 0 then view.pokerus = (pokerus % 16 == 0) and "immune" or "infected" end
  view.types = {}
  for _, t in ipairs(mon.types or def.types or {}) do
    if t ~= view.types[1] then view.types[#view.types + 1] = t end
  end
end

local function trainer(view, menu, mon, opts)
  view.ot = menu.otName and menu:otName() or ""
  view.id = menu.otId and menu:otId() or 0
  view.met = Summary.met(mon, opts.placeName)
  view.experience = mon.experience or 0
  view.expToNext = menu.expToNext and menu:expToNext() or 0
  view.nextLevel = math.min(100, view.level + 1)
  view.expFraction = opts.expFraction or 0
end

local function numbers(view, mon, opts)
  view.stats = mon.stats or {}
  view.dvs = Summary.dvs(mon.dvs)
  view.hiddenPower = Summary.hiddenPower(mon.dvs)
  if opts.evs then
    view.extra, view.extraMode = opts.evs(mon), "evs"
    local total = 0
    for _, key in ipairs(Summary.STAT_KEYS) do total = total + (tonumber(view.extra[key]) or 0) end
    view.evTotal = total
  else
    view.extra, view.extraMode = Summary.statExp(mon.statExp), "statExp"
  end
end

local function held(view, menu, mon)
  if mon.item and mon.item ~= 0 and mon.item ~= "" then
    local item = menu.items and menu.items[mon.item]
    view.itemName = Party.mixedCase((item and item.name) or tostring(mon.item))
    view.itemDesc = item and item.description or nil
  end
end

-- The view of the summary as it stands.  `opts`: { evs = function(mon) or
-- nil, placeName = function(byte) or nil, expFraction = number }.
function Summary.view(menu, opts)
  opts = opts or {}
  local mon = menu.mon or {}
  local view = { page = menu.page }
  if Party.isEgg(mon) then
    view.egg = true
    local ok, lines = pcall(menu.romLines, menu, Party.eggLabel(mon.eggSteps))
    view.eggText = ok and table.concat(lines or {}, " ") or ""
    return view
  end
  identity(view, menu, mon)
  trainer(view, menu, mon, opts)
  numbers(view, mon, opts)
  held(view, menu, mon)
  return view
end

return Summary
