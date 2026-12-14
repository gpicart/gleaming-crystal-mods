-- Trial Isle's bosses (docs/dev/frontier-plan.md, pull request 5): which
-- one a floor has and the rows of their team, from src/BossTeams.lua and
-- the game's own trainers.  Plain table work: main.lua builds the Pokemon
-- and starts the battle, src/Run.lua plays the room.
local MODULE = ...
local ROOT = (MODULE or "src.Bosses"):match("^(.-)[^%.]+$")
local B = require(ROOT .. "BossTeams")

local Bosses = { B = B }

-- Gleaming Rivals' bosses on floor 10.
Bosses.RIVALS = { KRIS = true, CAP = true, LASER = true }

-- The floor's bosses: the sixteen leaders on 5; on 10 the Elite Four,
-- Lance, Red, Silver, and with gleaming_rivals installed Kris (`hasKris`)
-- and Cap and Laser (`looks`: { CAP = { sprite, palette, who }, ... }).
-- Each { key, class, member, sprite, leader, palette, who }.
function Bosses.list(floor, hasKris, looks)
  local out = {}
  if floor < 10 then
    for _, row in ipairs(B.LEADERS) do
      out[#out + 1] = { key = row[1], class = row[1], sprite = row[2], leader = true }
    end
    return out
  end
  for _, row in ipairs(B.FINALS) do
    local key = row[1]
    local look = (looks or {})[key]
    if key == "KRIS" and hasKris then
      out[#out + 1] = { key = key, class = row[2], sprite = row[4] }
    elseif look then
      out[#out + 1] = { key = key, class = row[2], sprite = look.sprite or row[4], palette = look.palette,
        who = look.who }
    elseif not Bosses.RIVALS[key] then
      out[#out + 1] = { key = key, class = row[2], member = row[3], sprite = row[4] }
    end
  end
  return out
end

-- Their lines: walking in and beaten.
function Bosses.lines(key)
  local l = B.LINES[key] or {}
  return l[1], l[2]
end

-- The abilities' table for `boss` (the rivals' come from gleaming_rivals).
function Bosses.abilities(boss)
  if boss.leader then return B.ABILITIES.leaders end
  if Bosses.RIVALS[boss.key] then return nil end
  return B.ABILITIES.league
end

-- Silver's member (Crystal's RIVAL2_2_<his starter>), from the player's
-- starter (nil: Cyndaquil's, as Crystal's own fallback does nothing better).
function Bosses.silverMember(playerStarter)
  local his = B.SILVER_STARTER[playerStarter or ""] or B.SILVER_STARTER.CYNDAQUIL
  return "RIVAL2_2_" .. his, his
end

local function copyRow(r, level)
  local moves
  if r.moves then
    moves = {}
    for i, id in ipairs(r.moves) do moves[i] = id end
  end
  return { species = r.species, level = level or r.level, moves = moves, item = r.item, evs = r.evs }
end

-- The rows of `boss`'s team: { species, level, moves?, item?, evs? }.
-- `ctx`: hard (HARD teams), rom(classId, member) (the game's party rows
-- of a member, by id or number), playerStarter, kris() ({ classId,
-- member } of gleaming_rivals' meeting 8), rival(key) (the same for Cap's
-- or Laser's last story battle).  Nil when the game has no team.  Answers
-- the rows, the class and the member.
function Bosses.rows(boss, ctx)
  ctx = ctx or {}
  if boss.leader then
    local team = B.LEADER_TEAMS[boss.class]
    team = team and (ctx.hard and team.hard or team.normal)
    if not team then return nil end
    local out = {}
    for i, r in ipairs(team) do out[i] = copyRow(r) end
    return out
  end
  local member, hardRows = boss.member, nil
  local classId = boss.class
  if boss.key == "SILVER" then
    local his
    member, his = Bosses.silverMember(ctx.playerStarter)
    hardRows = B.SILVER_HARD[his]
  elseif boss.key == "KRIS" then
    local k = ctx.kris and ctx.kris()
    if not k then return nil end
    classId, member = k.classId, k.member
  elseif Bosses.RIVALS[boss.key] then
    local k = ctx.rival and ctx.rival(boss.key:lower())
    if not k then return nil end
    classId, member = k.classId, k.member
  else
    hardRows = B.LEAGUE_HARD[member]
  end
  local rom = ctx.rom and ctx.rom(classId, member)
  if type(rom) ~= "table" or #rom == 0 then return nil end
  local out = {}
  for i, r in ipairs(rom) do
    local hard = ctx.hard and hardRows and hardRows[i]
    out[i] = hard and copyRow(hard, r.level) or copyRow(r)
  end
  return out, classId, member
end

return Bosses
