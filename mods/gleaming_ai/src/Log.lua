-- What the trainer did in the last trainer battle, decision by decision,
-- and which rule decided it: for the debug rows (src/Debug.lua) and for
-- anyone reading `exports.log()`.
--
-- The hooks sit outside every layer (Log.PRIORITY above PR 2's): each
-- reads the layers' counters (Moves.stats, which PRs 2 to 5 share) before
-- and after the call, and the counters that went up are the reasons.  A
-- decision Crystal's own scoring made shows no reason.  Nothing here
-- changes a choice.
local BASE = (...):gsub("%.Log$", "")
local Moves = require(BASE .. ".Moves")
local Wild = require(BASE .. ".Wild")

local Log = {}

Log.PRIORITY = 200
Log.MAX = 200

-- The last trainer battle: { battle (weak), entries = { ... } }.
local current = { entries = {} }
local holder = setmetatable({}, { __mode = "v" })

-- The counters as one flat table: "dismissed.immune" = 3, "finished" = 2.
function Log.flatten(t, prefix, out)
  out = out or {}
  for k, v in pairs(t or {}) do
    local key = prefix and (prefix .. "." .. tostring(k)) or tostring(k)
    if type(v) == "number" then out[key] = v
    elseif type(v) == "table" then Log.flatten(v, key, out) end
  end
  return out
end

-- The keys that went up between two flat tables, sorted.
function Log.diff(before, after)
  local up = {}
  for k, v in pairs(after) do
    if v > (before[k] or 0) then up[#up + 1] = k end
  end
  table.sort(up)
  return up
end

-- How a counter reads on the debug page.
Log.WORDS = {
  stuckSwitches = "nothing worked: switch",
  finished = "KO first",
  ["held.finish"] = "stays: KO in hand",
  ["held.boosted"] = "stays: boosted",
  ["held.budget"] = "stays: switched enough",
  ["held.stay"] = "stays: just came in",
  ["sharp.answer"] = "answers set-up",
  ["sharp.yes"] = "worth its turn",
  ["sharp.no"] = "attack better",
  ["sharp.attack"] = "best attack",
  ["sharp.sucker"] = "no Sucker Punch",
  ["sharp.raceSwitch"] = "switch: race",
  ["sharp.reasonSwitch"] = "switch: takes hits",
  ["sharp.stay"] = "stays: no good switch",
  ["sharp.threatSwitch"] = "switch: KO coming",
  ["sharp.noTouchSwitch"] = "switch: no attack touches",
  ["sharp.spikesYes"] = "Spikes: many to come",
  ["sharp.spikesNo"] = "no Spikes: few left",
  ["sharp.lowStop"] = "low HP: stops the hit",
  ["sharp.lowNo"] = "low HP: attack instead",
  ["items.last"] = "heals: last one",
  ["items.calm"] = "no heal: no danger",
  ["items.wasted"] = "no heal: KO through it",
  ["sharp.follow_heal"] = "poison: heals",
  ["sharp.follow_protect"] = "poison: protects",
  ["sharp.follow_substitute"] = "poison: Substitute",
  ["replaced.improved"] = "type pick",
  ["replaced.sharp"] = "race pick",
  ["wild.avoided"] = "keeps the catch",
}
function Log.word(key)
  local w = Log.WORDS[key]
  if w then return w end
  local group, reason = key:match("^(%w+)%.(.+)$")
  if group == "dismissed" then return "out: " .. reason end
  if group == "notNow" then return "not now: " .. reason end
  return nil -- a counter that is no reason (replaced.changed)
end

function Log.reasons(up)
  local out = {}
  for _, k in ipairs(up) do
    local w = Log.word(k)
    if w then out[#out + 1] = w end
  end
  return out
end

local function speciesOf(mon) return mon and mon.species or "?" end

-- A new entry for battle `b`; a new battle starts a new log.
function Log.add(b, entry)
  if holder.battle ~= b then
    holder.battle = b
    current.entries = {}
  end
  local list = current.entries
  if #list >= Log.MAX then table.remove(list, 1) end
  entry.turn = entry.turn or (b and b.turn) or 0
  list[#list + 1] = entry
  return entry
end

-- The entries of the last trainer battle, oldest first.
function Log.entries() return current.entries end

local function timed(fn)
  local before = Log.flatten(Moves.stats)
  local ok, out = pcall(fn)
  if not ok then error(out, 0) end
  return out, Log.reasons(Log.diff(before, Log.flatten(Moves.stats)))
end

-- A trainer battle, or a wild one played like a boss's (src/Wild.lua).
local function trainerBattle(b)
  if type(b) ~= "table" then return false end
  if b.wild then return Wild.kind(b) ~= nil end
  return b.trainer ~= nil
end

-- battle.enemy_action, outermost: the move and why.
function Log.actionHook(level)
  return function(next, battle)
    if not trainerBattle(battle) then return next(battle) end
    local chosen, why = timed(function() return next(battle) end)
    Log.add(battle, { kind = "move", species = speciesOf(battle.enemy), move = chosen, why = why,
      level = level and level(battle) })
    return chosen
  end
end

-- battle.enemy_switch_or_item, outermost: a switch or an item and why (a
-- turn with neither is left to the move's entry).
function Log.switchHook(level)
  return function(next, battle)
    if not trainerBattle(battle) then return next(battle) end
    local out, why = timed(function() return next(battle) end)
    if type(out) == "table" then
      local into = out.kind == "switch" and battle.enemyParty and battle.enemyParty[tonumber(out.index) or 0]
      Log.add(battle, { kind = out.kind, species = speciesOf(battle.enemy), item = out.item,
        into = into and into.species, why = why, level = level and level(battle) })
    end
    return out
  end
end

-- After a faint (src/Replace.lua calls it): who came in.
function Log.replaced(battle, mon, why)
  if not trainerBattle(battle) then return end
  Log.add(battle, { kind = "sent", species = speciesOf(mon), why = why or {} })
end

return Log
