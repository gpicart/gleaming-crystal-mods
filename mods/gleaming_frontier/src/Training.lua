-- The training items (docs/dev/frontier-plan.md, pull request 2): seven new
-- held items, sold for Battle Points in the Frontier's shop.
--
--   MACHO BRACE   a defeated Pokemon gives its holder twice the training:
--                 twice Crystal's stat experience, or twice its EVs with
--                 Gleaming EVs installed.
--   POWER WEIGHT, BRACER, BELT, LENS, BAND, ANKLET
--                 with Gleaming EVs installed, a defeated Pokemon gives its
--                 holder 8 more EVs of one stat (HP, Attack, Defense,
--                 Special Attack, Special Defense, Speed), on top of its
--                 yield.  Pokerus doubles the 8 as it doubles the yield.
--                 Without Gleaming EVs they do nothing (the shop only shows
--                 them with that mod).
--
-- All seven halve their holder's Speed in battle, as in the modern games
-- (the Power items only when they train, that is with Gleaming EVs).
--
-- None of it has a public hook, so three engine functions are wrapped
-- (permission engine_internals):
--
--   * `Mon.gainStatExp`, which Crystal's experience pass calls for every
--     Pokemon it pays.  The wrap runs the engine's (or Gleaming EVs', which
--     loads first: optional_dependencies) and then adds the bonus.  On
--     Crystal's stat experience the brace adds what was just gained again,
--     up to 65535.  On EVs the bonus goes through the same 252 a stat and
--     510 in all, once per defeated Pokemon like Gleaming EVs' own pay.
--   * `Battle:awardExperience`, to know which defeated Pokemon is being paid
--     (Crystal pays an Exp. Share holder that also fought twice; EVs pay it
--     once).
--   * `Battle:effectiveSpeed`, the Speed that orders the turn and the run.
local Training = {}

Training.BONUS = 8          -- a Power item's EVs a defeated Pokemon
Training.TEMPLATE = "EXP_SHARE"  -- the held item the new ones copy (pocket, menus)
Training.PRICE = 3000

Training.BRACE = "MACHO_BRACE"

-- id, name (12 letters at most), the stat a Power item trains, words (two
-- lines of 18).
Training.LIST = {
  { id = "MACHO_BRACE", name = "MACHO BRACE", description = "Doubles training,<NEXT>but halves SPEED." },
  { id = "POWER_WEIGHT", name = "POWER WEIGHT", stat = "hp", description = "Trains HP,<NEXT>but halves SPEED." },
  { id = "POWER_BRACER", name = "POWER BRACER", stat = "attack",
    description = "Trains ATTACK,<NEXT>but halves SPEED." },
  { id = "POWER_BELT", name = "POWER BELT", stat = "defense",
    description = "Trains DEFENSE,<NEXT>but halves SPEED." },
  { id = "POWER_LENS", name = "POWER LENS", stat = "specialAttack",
    description = "Trains SPCL.ATK,<NEXT>but halves SPEED." },
  { id = "POWER_BAND", name = "POWER BAND", stat = "specialDefense",
    description = "Trains SPCL.DEF,<NEXT>but halves SPEED." },
  { id = "POWER_ANKLET", name = "POWER ANKLET", stat = "speed",
    description = "Trains SPEED,<NEXT>but halves SPEED." },
}

Training.BY_ID = {}
Training.IDS = {}
Training.NEEDS_EVS = {}
for i, entry in ipairs(Training.LIST) do
  Training.BY_ID[entry.id] = entry
  Training.IDS[i] = entry.id
  if entry.stat then Training.NEEDS_EVS[entry.id] = true end
end

local EV_ORDER = { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }
local MAX_STAT_EXP = 65535

-- Gleaming EVs' exports, or nil when that mod is not installed.  main.lua
-- sets it; a test puts its own.
Training.evs = function() return nil end

-- The item's record: the template's attributes (pocket, menus), its own id,
-- name, words and price, and no held effect of Crystal's.
function Training.item(template, entry)
  local out = {}
  for k, v in pairs(template or {}) do
    if k ~= "index" and k ~= "source" then out[k] = v end
  end
  out.id, out.name, out.description = entry.id, entry.name, entry.description
  out.price = Training.PRICE
  out.heldEffect, out.heldParameter = "HELD_NONE", 0
  -- Only held: Gleaming Menus shows it in the bag's Held items pocket
  -- (no held effect of Crystal's would put it in Items).
  out.bagPocket = "HELD"
  out.pocket = out.pocket or "ITEM"
  out.fieldMenu = out.fieldMenu or "ITEMMENU_NOUSE"
  out.battleMenu = out.battleMenu or "ITEMMENU_NOUSE"
  if out.canToss == nil then out.canToss = true end
  if out.canSelect == nil then out.canSelect = false end
  return out
end

-- Whether an item halves its holder's Speed now.
function Training.slows(itemId, evsOn)
  local entry = itemId and Training.BY_ID[itemId]
  if not entry then return false end
  if entry.stat then return evsOn and true or false end
  return true
end

-- Adds `gains` (stat -> EVs) `times` over to an EV table, stopped at `max`
-- a stat and `total` in all, in Gleaming EVs' order.  Returns what it added.
function Training.addEvs(evs, gains, times, max, total)
  local sum = 0
  for _, key in ipairs(EV_ORDER) do sum = sum + math.max(0, math.floor(tonumber(evs[key]) or 0)) end
  local left = total - sum
  local added = {}
  for _, key in ipairs(EV_ORDER) do
    local want = math.max(0, math.floor(tonumber(gains and gains[key]) or 0)) * times
    local cur = math.max(0, math.floor(tonumber(evs[key]) or 0))
    local give = math.max(0, math.min(want, max - cur, left))
    if give > 0 then
      evs[key] = cur + give
      left = left - give
    end
    added[key] = give
  end
  return added
end

-- The bonus on EVs, after Gleaming EVs paid `before` -> `statExp`.
-- `doubled` is Pokerus.  Returns what was added.
function Training.evBonus(itemId, statExp, before, doubled, max, total)
  local entry = Training.BY_ID[itemId]
  if not entry then return {} end
  if entry.stat then
    return Training.addEvs(statExp, { [entry.stat] = Training.BONUS }, doubled and 2 or 1, max, total)
  end
  -- The brace: what was just gained, once more.
  local gained = {}
  for _, key in ipairs(EV_ORDER) do
    gained[key] = math.max(0, (tonumber(statExp[key]) or 0) - (tonumber(before[key]) or 0))
  end
  return Training.addEvs(statExp, gained, 1, max, total)
end

-- The brace on Crystal's stat experience: `gains` (what the engine returned)
-- once more, up to 65535.
function Training.statExpBonus(itemId, statExp, gains)
  if itemId ~= Training.BRACE or type(statExp) ~= "table" or type(gains) ~= "table" then return end
  for key, gain in pairs(gains) do
    local v = tonumber(statExp[key])
    if v and tonumber(gain) and gain > 0 then statExp[key] = math.min(MAX_STAT_EXP, v + gain) end
  end
end

local function copy(t)
  local out = {}
  for k, v in pairs(t or {}) do out[k] = v end
  return out
end

local current = nil  -- { paid = {mon = true} } for the defeated Pokemon being paid

function Training.wrap(Patch, Mon, Battle)
  Patch.wrap(Battle, "awardExperience", "gleaming_frontier.awardExperience", function(original, self, loser, ...)
    local outer = current
    current = { paid = {} }
    local ok, a, b, c = pcall(original, self, loser, ...)
    current = outer
    if not ok then error(a, 0) end
    return a, b, c
  end)

  Patch.wrap(Mon, "gainStatExp", "gleaming_frontier.gainStatExp", function(original, mon, ...)
    local item = type(mon) == "table" and mon.item or nil
    if not (item and Training.BY_ID[item]) then return original(mon, ...) end
    local doubled = select(3, ...)
    local evs = Training.evs()
    -- With Gleaming EVs, a Pokemon still on Crystal's words is converted
    -- first, so what is gained is read on EVs.
    local before = (evs and evs.get) and evs.get(mon) or copy(mon.statExp)
    local gains = original(mon, ...)
    if evs and evs.isEvs and evs.isEvs(mon.statExp) then
      -- Once per defeated Pokemon, like Gleaming EVs' own pay.
      if current then
        if current.paid[mon] then return gains end
        current.paid[mon] = true
      end
      Training.evBonus(item, mon.statExp, before, doubled, evs.MAX or 252, evs.TOTAL or 510)
    else
      Training.statExpBonus(item, mon.statExp, gains)
    end
    return gains
  end)

  Patch.wrap(Battle, "effectiveSpeed", "gleaming_frontier.speed", function(original, self, mon)
    local speed = original(self, mon)
    if type(mon) == "table" and Training.slows(mon.item, Training.evs() ~= nil) then
      speed = math.max(1, math.floor(speed / 2))
    end
    return speed
  end)
end

-- Registers the seven items and wraps the engine.  `findEvs` gives Gleaming
-- EVs' exports or nil.
function Training.install(mod, Patch, findEvs)
  if findEvs then Training.evs = findEvs end
  local template = mod.content.items:get(Training.TEMPLATE)
  for _, entry in ipairs(Training.LIST) do
    mod.content.items:register(entry.id, Training.item(template, entry))
  end
  Training.wrap(Patch, require("src.battle.gen2.Mon"), require("src.battle.gen2.Battle"))
end

return Training
