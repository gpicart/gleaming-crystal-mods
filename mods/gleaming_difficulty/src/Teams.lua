-- The hand-written boss teams of Hard and Ultra (docs/dev/
-- ai-scaling-difficulty-plan.md, gleaming_difficulty PRs 3 and 4).
--
-- One data file a wave in src/teams/, keyed by Crystal's member id
-- (WILL1, LANCE, EXECUTIVEM_3...), one row a slot:
--   { species = "XATU", moves = { ... }, item = "TWISTEDSPOON",
--     evs = { specialAttack = 252, speed = 252, hp = 6 } }
-- A row replaces the slot's species, moves and item and gives the spread
-- Difficulty.trainTeam scales by the share.  The level stays the one that
-- arrives (Crystal's, or gleaming_scaling's), and so do the DVs (PR 1's
-- rule).  When gleaming_scaling already evolved the slot into a later
-- stage of the row's species, the evolution stays.
local Teams = {}

Teams.WAVES = { "league" }

local function load(prefix)
  local all = {}
  for _, wave in ipairs(Teams.WAVES) do
    local ok, rows = pcall(require, prefix .. "teams." .. wave)
    if ok and type(rows) == "table" then
      for member, team in pairs(rows) do all[member] = team end
    end
  end
  return all
end

function Teams.init(prefix)
  Teams.ALL = load(prefix)
  return Teams.ALL
end

function Teams.of(memberId)
  return Teams.ALL and Teams.ALL[memberId] or nil
end

-- Replaces the party's slots by the member's rows (in place).
--   env.data            the game's data
--   env.Mon             the engine's Mon (Mon.new)
--   env.line(species)   the species and every stage before it
-- Returns how many slots were replaced.
function Teams.apply(memberId, party, env)
  local rows = Teams.of(memberId)
  if type(rows) ~= "table" or type(party) ~= "table" then return 0 end
  local n = 0
  for i, row in ipairs(rows) do
    local old = party[i]
    if type(old) == "table" and not old.isEgg then
      local species = row.species
      for _, s in ipairs(env.line(old.species) or {}) do
        if s == row.species then species = old.species break end
      end
      local moves = {}
      for _, id in ipairs(row.moves or {}) do
        local def = env.data.moves[id]
        moves[#moves + 1] = { id = id, pp = def and def.pp or 0, maxPp = def and def.pp or 0 }
      end
      local dvs = {}
      for k, v in pairs(old.dvs or {}) do dvs[k] = v end
      local mon = env.Mon.new(env.data, species, old.level, { moves = moves, item = row.item, dvs = dvs })
      if mon then
        mon.teamEvs = row.evs
        party[i] = mon
        n = n + 1
      end
    end
  end
  return n
end

return Teams
