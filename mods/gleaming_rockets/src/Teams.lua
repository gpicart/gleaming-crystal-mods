-- The squads' teams, written by hand with Crystal's 251 (docs/dev/
-- events-plan.md, decisions 10 and 11).
--
-- Each line is the Pokemon Team Rocket uses in Crystal and its kin, with a
-- set per stage: four moves the Pokemon can have in Crystal (its level-up
-- moves and TMs) and a held item, as a trained team carries them on HARD.
-- The stage is the last one whose `from` the level reaches.
--
--   * a grunt: 2 Pokemon (3 from twelve badges) at the party's highest
--     level minus 2;
--   * the executive: 4 Pokemon (5 from twelve badges, 6 from sixteen) at
--     the party's highest level, the last one its ace;
--   * which lines: drawn by the period's hash, no line twice in a team.
--
-- The rows are Crystal's own trainer rows ({ species, level, moves, item }),
-- so the battle builds them as it builds any trainer, and every other mod
-- that changes trainers' teams (Gleaming Scaling, Gleaming Difficulty's
-- HARD and ULTRA, Gleaming Abilities) changes these too: the executives
-- are bosses there, the grunts ordinary trainers.
local Teams = {}

Teams.LINES = {
  { id = "rattata", stages = {
    { species = "RATTATA", from = 1, moves = { "HYPER_FANG", "QUICK_ATTACK", "FOCUS_ENERGY", "TAIL_WHIP" },
      item = "PINK_BOW" },
    { species = "RATICATE", from = 20, moves = { "HYPER_FANG", "SUPER_FANG", "PURSUIT", "DIG" }, item = "PINK_BOW" },
  } },
  { id = "zubat", stages = {
    { species = "ZUBAT", from = 1, moves = { "LEECH_LIFE", "SUPERSONIC", "BITE", "WING_ATTACK" }, item = "SHARP_BEAK" },
    { species = "GOLBAT", from = 22, moves = { "WING_ATTACK", "CONFUSE_RAY", "BITE", "SLUDGE_BOMB" },
      item = "SHARP_BEAK" },
    { species = "CROBAT", from = 42, moves = { "WING_ATTACK", "CONFUSE_RAY", "SLUDGE_BOMB", "STEEL_WING" },
      item = "SHARP_BEAK" },
  } },
  { id = "koffing", stages = {
    { species = "KOFFING", from = 1, moves = { "SLUDGE", "SMOKESCREEN", "SMOG", "SELFDESTRUCT" },
      item = "POISON_BARB" },
    { species = "WEEZING", from = 35, moves = { "SLUDGE_BOMB", "FLAMETHROWER", "THUNDERBOLT", "EXPLOSION" },
      item = "POISON_BARB" },
  } },
  { id = "ekans", stages = {
    { species = "EKANS", from = 1, moves = { "POISON_STING", "BITE", "GLARE", "ACID" }, item = "POISON_BARB" },
    { species = "ARBOK", from = 22, moves = { "GLARE", "SLUDGE_BOMB", "EARTHQUAKE", "BITE" }, item = "POISON_BARB" },
  } },
  { id = "grimer", stages = {
    { species = "GRIMER", from = 1, moves = { "SLUDGE", "POISON_GAS", "POUND", "MINIMIZE" }, item = "POISON_BARB" },
    { species = "MUK", from = 38, moves = { "SLUDGE_BOMB", "FIRE_PUNCH", "THUNDERPUNCH", "EXPLOSION" },
      item = "LEFTOVERS" },
  } },
  { id = "houndour", stages = {
    { species = "HOUNDOUR", from = 1, moves = { "EMBER", "BITE", "ROAR", "SMOG" }, item = "CHARCOAL" },
    { species = "HOUNDOOM", from = 24, moves = { "FLAMETHROWER", "CRUNCH", "FAINT_ATTACK", "SLUDGE_BOMB" },
      item = "CHARCOAL" },
  } },
  { id = "murkrow", stages = {
    { species = "MURKROW", from = 1, moves = { "FAINT_ATTACK", "PURSUIT", "NIGHT_SHADE", "DRILL_PECK" },
      item = "BLACKGLASSES" },
  } },
  { id = "drowzee", stages = {
    { species = "DROWZEE", from = 1, moves = { "HYPNOSIS", "CONFUSION", "HEADBUTT", "DISABLE" },
      item = "TWISTEDSPOON" },
    { species = "HYPNO", from = 26, moves = { "HYPNOSIS", "PSYCHIC_M", "THUNDERPUNCH", "ICE_PUNCH" },
      item = "TWISTEDSPOON" },
  } },
  { id = "gastly", stages = {
    { species = "GASTLY", from = 1, moves = { "LICK", "HYPNOSIS", "NIGHT_SHADE", "CONFUSE_RAY" }, item = "SPELL_TAG" },
    { species = "HAUNTER", from = 25, moves = { "HYPNOSIS", "NIGHT_SHADE", "SHADOW_BALL", "DREAM_EATER" },
      item = "SPELL_TAG" },
  } },
  { id = "sneasel", stages = {
    { species = "SNEASEL", from = 1, moves = { "FAINT_ATTACK", "ICE_PUNCH", "QUICK_ATTACK", "SLASH" },
      item = "NEVERMELTICE" },
  } },
}

-- The executive's ace, last in its team: one of these lines.
Teams.ACES = { "houndour", "koffing", "grimer", "zubat" }

Teams.BY_ID = {}
for _, line in ipairs(Teams.LINES) do Teams.BY_ID[line.id] = line end

function Teams.gruntSize(badges) return (badges or 0) >= 12 and 3 or 2 end
function Teams.execSize(badges)
  badges = badges or 0
  if badges >= 16 then return 6 end
  if badges >= 12 then return 5 end
  return 4
end

-- The stage a line takes at `level`.
function Teams.stage(line, level)
  local pick = line.stages[1]
  for _, s in ipairs(line.stages) do if level >= s.from then pick = s end end
  return pick
end

local function clampLevel(level) return math.max(5, math.min(100, math.floor(level))) end

-- A member's rows.  `hash(...)` is Rotation.hash; `seed` the member's;
-- `executive`; `top` the party's highest level; `badges`; `signature`
-- (optional) the line of the executive's ace, the named executive's own
-- (src/Executives.lua SIGNATURE), else one of ACES by the hash.
function Teams.rows(hash, seed, executive, top, badges, signature)
  local size = executive and Teams.execSize(badges) or Teams.gruntSize(badges)
  local level = clampLevel(executive and top or (top - 2))
  local used, ids = {}, {}
  local ace
  if executive then
    ace = (signature and Teams.BY_ID[signature] and signature) or Teams.ACES[hash(seed, 1) % #Teams.ACES + 1]
    used[ace] = true
  end
  local k = 2
  while #ids < size - (ace and 1 or 0) do
    local line = Teams.LINES[hash(seed, k) % #Teams.LINES + 1]
    k = k + 1
    if not used[line.id] then
      used[line.id] = true
      ids[#ids + 1] = line.id
    end
  end
  if ace then ids[#ids + 1] = ace end
  local rows = {}
  for i, id in ipairs(ids) do
    -- The ace one level over the rest of the executive's team.
    local lv = (ace and i == #ids) and clampLevel(level + 1) or level
    if ace and i < #ids then lv = clampLevel(level - 1) end
    local s = Teams.stage(Teams.BY_ID[id], lv)
    local moves = {}
    for m, move in ipairs(s.moves) do moves[m] = move end
    rows[i] = { species = s.species, level = lv, moves = moves, item = s.item }
  end
  return rows
end

return Teams
