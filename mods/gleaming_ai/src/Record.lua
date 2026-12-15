-- What a trainer battle remembers for PR 3's rules, filled from the
-- engine's public events (battle.move_used, battle.status_inflicted):
--
--   slept[mon]   the player's Pokemon the trainer put to sleep (the sleep
--                clause: one at a time, and once per Pokemon)
--   shown[mon]   the moves each Pokemon of the player's has used, the only
--                ones the AI reads as the player's threat
--   fails[mon]   each enemy Pokemon's run of status moves that failed in a
--                row: { id, n }
--   lastSwitch   the trainer's last voluntary switch: { turn, from, to }
--   switches     voluntary switches against the player's Pokemon out:
--                { foe, n }
--   baited[mon]  the player's Pokemon that made the trainer's Sucker Punch
--                fail (SHARP, PR 4)
--
-- Kept beside the battle in a weak table: nothing is written to the battle
-- or to a Pokemon (the party tables are the save's own).
local Wild = require((...):gsub("%.Record$", "") .. ".Wild")

local Record = {}

-- Trainer battles, and the wild ones src/Wild.lua plays like a boss's.
local function kept(b) return b and (not b.wild or Wild.kind(b) ~= nil) end

local weak = { __mode = "k" }
local records = setmetatable({}, weak)

function Record.of(b)
  local r = records[b]
  if not r then
    r = { slept = setmetatable({}, weak), shown = setmetatable({}, weak),
      fails = setmetatable({}, weak), baited = setmetatable({}, weak) }
    records[b] = r
  end
  return r
end

-- The enemy's last move, read once it has resolved: a status move that
-- missed or failed lengthens its run, anything else ends it.
function Record.settle(r)
  local p = r.pending
  if not p then return end
  r.pending = nil
  if p.def and p.def.effect == "EFFECT_SUCKER_PUNCH" and p.event and p.event.missed and p.foe then
    r.baited[p.foe] = true
  end
  local damaging = (p.def and (p.def.power or 0) > 0)
  if damaging or not (p.event and p.event.missed) then
    r.fails[p.mon] = nil
    return
  end
  local run = r.fails[p.mon]
  if run and run.id == p.id then run.n = run.n + 1
  else r.fails[p.mon] = { id = p.id, n = 1 } end
end

-- battle.move_used: before the move resolves.  A move Metronome, Mirror
-- Move or Sleep Talk called is not the trainer's choice and is left out.
function Record.moveUsed(payload)
  local b = type(payload) == "table" and payload.battle
  if not kept(b) or payload.isCalled then return end
  local r = Record.of(b)
  if payload.side == "player" then
    local user = payload.user
    if user then
      local seen = r.shown[user] or {}
      seen[payload.moveId] = true
      r.shown[user] = seen
    end
  elseif payload.side == "enemy" then
    Record.settle(r)
    r.pending = { mon = payload.user, id = payload.moveId, def = payload.move,
      event = b.moveEvent, foe = b.player }
  end
end

-- battle.status_inflicted: only the trainer puts the player's Pokemon to
-- sleep (Rest's own sleep is on the trainer's side).
function Record.statusInflicted(payload)
  local b = type(payload) == "table" and payload.battle
  if not kept(b) then return end
  if payload.side == "player" and payload.status == "sleep" and payload.target then
    Record.of(b).slept[payload.target] = true
  end
end

-- Is another Pokemon of the player's asleep from the trainer's move?
function Record.clauseHolds(b, r)
  for mon in pairs(r.slept) do
    if mon ~= b.player and (mon.hp or 0) > 0 and mon.status == "sleep" then return true end
  end
  return false
end

-- Did the trainer put the player's Pokemon out to sleep before, and is it
-- awake now?
function Record.sleptBefore(b, r)
  return r.slept[b.player] == true and b.player.status ~= "sleep"
end

-- Did the player's Pokemon out make Sucker Punch fail before?
function Record.baited(b, r)
  return r.baited[b.player] == true
end

-- The moves the player's Pokemon out has shown.
function Record.shownBy(b, r)
  return r.shown[b.player] or {}
end

function Record.noteSwitch(b, r, to)
  r.lastSwitch = { turn = b.turn or 0, from = b.enemyIndex, to = to }
  local count = r.switches
  if not count or count.foe ~= b.player then count = { foe = b.player, n = 0 } end
  count.n = count.n + 1
  r.switches = count
end

return Record
