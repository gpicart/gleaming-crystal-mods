-- Gleaming Moveset, PR 3 (docs/dev/moveset-plan.md): the modern moves
-- Gleaming's lists take for granted, data only, loaded by gen1recomp's own
-- loader as if Crystal were running (tests/modkit).
--
-- No ROM: the Crystal records the loader checks against are typed below in
-- the import's shape.  The real game is the driver's
-- (tests/drivers/modern.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Moves = require("mods.gleaming_moveset.src.Moves")

local MOD = "mods/gleaming_moveset"
local SPLIT = "mods/gleaming_moveset/tests/fixtures/gleaming_split"

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalMoves = {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end

-- The moves of this PR (Nasty Plot went to PR 5; Phantom Force is PR 2's).
local PR3 = {
  "AERIAL_ACE", "AIR_SLASH", "AQUA_JET", "AQUA_TAIL", "ASTONISH", "AURA_SPHERE",
  "BRAVE_BIRD", "BUG_BUZZ", "BULLDOZE", "BULLET_PUNCH", "DARK_PULSE", "DRAGON_CLAW",
  "DRAGON_PULSE", "DRAIN_PUNCH", "EARTH_POWER", "ENERGY_BALL", "EXTRASENSORY",
  "FLASH_CANNON", "FOCUS_BLAST", "GIGA_IMPACT", "GUNK_SHOT", "HYPER_VOICE", "ICE_SHARD",
  "ICICLE_CRASH", "ICICLE_SPEAR", "IRON_HEAD", "NIGHT_SLASH", "POISON_JAB",
  "POWER_GEM", "POWER_WHIP", "ROCK_BLAST", "ROOST", "SCALD", "SEED_BOMB", "SHADOW_CLAW",
  "STONE_EDGE", "WATER_PULSE", "WILD_CHARGE", "X_SCISSOR", "ZEN_HEADBUTT",
}

-- The engine models only the effects Crystal's own moves use (its effect
-- registry is seeded from the moves the import wrote), so every move here
-- stands on one of those: the effect, and the Crystal move that uses it.
local EFFECT_USED_BY = {
  EFFECT_NORMAL_HIT = "TACKLE", EFFECT_RECOIL_HIT = "TAKE_DOWN", EFFECT_ALWAYS_HIT = "SWIFT",
  EFFECT_FLINCH_HIT = "BITE", EFFECT_PRIORITY_HIT = "QUICK_ATTACK",
  EFFECT_SP_DEF_DOWN_HIT = "PSYCHIC_M", EFFECT_SPEED_DOWN_HIT = "ICY_WIND",
  EFFECT_LEECH_HIT = "GIGA_DRAIN", EFFECT_HYPER_BEAM = "HYPER_BEAM", EFFECT_POISON_HIT = "SLUDGE",
  EFFECT_MULTI_HIT = "SPIKE_CANNON", EFFECT_HEAL = "RECOVER", EFFECT_BURN_HIT = "EMBER",
  EFFECT_CONFUSE_HIT = "PSYBEAM",
}

-- One Crystal move for every effect of Crystal's list any move of the mod
-- stands on, so the whole table loads.  The effects the mod registers itself
-- (its own, and the ones of Crystal's list no Crystal move uses) are left to
-- the mod.
local crystalEffects = {}
for _, id in ipairs(manifest.constants.moveEffectOrder) do crystalEffects[id] = true end
local MOD_REGISTERS = { EFFECT_SP_ATK_UP_2 = true, EFFECT_SP_ATK_DOWN_HIT = true }
local function crystalData()
  local data = T.fixtures.fresh()
  data.moves.generation, data.moves.source = 2, "ROM:Moves"
  local effects = {}
  for _, id in ipairs(Moves.ORDER) do
    local effect = Moves.LIST[id].effect
    if crystalEffects[effect] and not MOD_REGISTERS[effect] then effects[effect] = true end
  end
  local n = 0
  for effect in pairs(effects) do
    n = n + 1
    local id = "CRYSTAL_" .. effect
    data.moves[id] = { id = id, index = 200 + n, name = id, type = "NORMAL", power = 40,
      accuracy = 100, accuracyRaw = 255, pp = 15, effect = effect, effectChance = 0, effectChanceRaw = 0 }
  end
  data.type_chart.types = data.type_chart.types or {}
  for id in pairs(manifest.constants.types) do
    data.type_chart.types[id] = data.type_chart.types[id] or { name = id }
  end
  data.type_chart.battleRules = { highCriticalMoves = { SLASH = true, KARATE_CHOP = true } }
  data.gen2BattleAnims = { moves = {}, scripts = {} }
  for _, id in ipairs(Moves.ORDER) do
    local anim = Moves.LIST[id].borrowAnim
    data.gen2BattleAnims.moves[anim] = "pool:" .. anim:lower()
  end
  return data
end

-- ---------------------------------------------------------- the move table

local inOrder = {}
for i, id in ipairs(Moves.ORDER) do inOrder[id] = i end
for _, id in ipairs(PR3) do
  local m = Moves.LIST[id]
  T.check(inOrder[id] ~= nil and m ~= nil, "in ORDER with a record: " .. id)
  if m then
    T.check(crystalMoves[id] == nil, id .. " is not one of Crystal's moves")
    T.check(EFFECT_USED_BY[m.effect] ~= nil, id .. ": an effect one of Crystal's own moves uses: "
      .. tostring(m.effect))
    T.check(m.highCrit == nil or m.highCrit == true, id .. ": highCrit is true or absent")
    T.check(m.effectChance == 0 or (m.effect:find("_HIT$") and m.effect ~= "EFFECT_NORMAL_HIT"
      and m.effect ~= "EFFECT_PRIORITY_HIT" and m.effect ~= "EFFECT_RECOIL_HIT"),
      id .. ": a chance only on an effect that rolls one")
  end
end

-- ------------------------------------------------------------- the loader

do
  local run = T.sdk.loadMods({ SPLIT, MOD }, { data = crystalData(), generation = 2 })
  T.eq(#run.errors, 0, "the mod loads with no error: " .. table.concat(run.errors, "; "))
  local data = run.data
  local split = run.loader.exports.gleaming_split
  local seenIndex = {}
  for _, id in ipairs(PR3) do
    local m, got = Moves.LIST[id], data.moves[id]
    T.check(got ~= nil, id .. " is in the game's moves")
    if got then
      T.check(type(got.index) == "number" and got.index > 251 and not seenIndex[got.index],
        id .. ": an index of its own above 251: " .. tostring(got.index))
      seenIndex[got.index] = true
      T.check(got.type == m.type and got.power == m.power and got.accuracy == m.accuracy
        and got.pp == m.pp and got.effect == m.effect and got.name == m.name,
        id .. ": the record as written")
    end
    T.eq(split.registered[id], m.category, id .. ": the split is told it is " .. m.category)
    T.eq(data.gen2BattleAnims.moves[id], "pool:" .. m.borrowAnim:lower(),
      id .. " plays " .. m.borrowAnim .. "'s animation")
  end
  -- The cart keeps accuracy and chances out of 256, as the import writes them.
  local airSlash = data.moves.AIR_SLASH.effectChanceRaw
  T.check(airSlash == 76 or airSlash == 77, "Air Slash's 30% flinch is 76 or 77 of 256: " .. tostring(airSlash))
  T.eq(data.moves.STONE_EDGE.accuracyRaw, 204, "Stone Edge's 80% is 204 of 256")
  T.eq(data.moves.BULLDOZE.effectChanceRaw, 255, "Bulldoze always lowers Speed (255)")
  T.eq(data.moves.ROOST.power, 0, "Roost is a status move")
  T.eq(data.moves.ROOST.effect, "EFFECT_HEAL", "and heals half as Recover does")

  -- High critical-hit moves join the table the battle reads, when the game
  -- is ready (PR 2's Rules.highCritical).
  local crit = data.type_chart.battleRules.highCriticalMoves
  T.eq(crit.NIGHT_SLASH, nil, "no high critical hit before the game is ready")
  run.loader.events:emit("game.ready", { game = { data = data } })
  for _, id in ipairs({ "NIGHT_SLASH", "SHADOW_CLAW", "STONE_EDGE" }) do
    T.eq(crit[id], true, id .. " has a high critical-hit ratio")
  end
  T.eq(crit.SLASH, true, "Crystal's own stay (Slash)")
  T.eq(crit.AERIAL_ACE, nil, "a move without it does not get it")
  run.release()
end

T.finish("gleaming_moveset modern")
