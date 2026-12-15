-- The replacement after a faint (src/Replace.lua), Gleaming Split's
-- categories read through its exports (src/Category.lua), the decision log
-- (src/Log.lua) and the debug rows (src/Debug.lua): PR 5, on gen1recomp's
-- real Crystal battle engine with the mod loaded through the real loader.
-- No ROM: the moves, species and types are typed here.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Record = require("mods.gleaming_ai.src.Record")
local Replace = require("mods.gleaming_ai.src.Replace")
local Category = require("mods.gleaming_ai.src.Category")
local Log = require("mods.gleaming_ai.src.Log")
local Debug = require("mods.gleaming_ai.src.Debug")

local MOD = "mods/gleaming_ai"

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalMoves = {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end

local function species(id, types, speed)
  return { id = id, index = 1, name = id, baseStats = {
    hp = 100, attack = 100, defense = 100, speed = speed or 100,
    specialAttack = 100, specialDefense = 100 }, types = types,
    catchRate = 45, baseExp = 100, growthRate = "GROWTH_MEDIUM_FAST",
    genderRatio = 127, levelMoves = {}, evolutions = {} }
end

local function gameData()
  local data = T.fixtures.fresh()
  data.moves = { generation = 2, source = "ROM:Moves" }
  local function move(id, type_, power, effect, accuracy)
    data.moves[id] = { id = id, index = crystalMoves[id] or 251, name = id, type = type_,
      power = power, accuracy = accuracy or 100, accuracyRaw = 255, pp = 20,
      effect = effect, effectChance = 0, effectChanceRaw = 0 }
  end
  move("TACKLE", "NORMAL", 35, "EFFECT_NORMAL_HIT")
  move("EMBER", "FIRE", 40, "EFFECT_BURN_HIT")
  move("EARTHQUAKE", "GROUND", 100, "EFFECT_EARTHQUAKE")
  move("LICK", "GHOST", 20, "EFFECT_PARALYZE_HIT")
  move("NIGHT_SHADE", "GHOST", 1, "EFFECT_LEVEL_DAMAGE")
  move("THUNDER_WAVE", "ELECTRIC", 0, "EFFECT_PARALYZE")
  move("POISONPOWDER", "POISON", 0, "EFFECT_POISON")
  move("SING", "NORMAL", 0, "EFFECT_SLEEP")
  move("SUPERSONIC", "NORMAL", 0, "EFFECT_CONFUSE")
  move("GROWL", "NORMAL", 0, "EFFECT_ATTACK_DOWN")
  move("HARDEN", "NORMAL", 0, "EFFECT_DEFENSE_UP")
  move("TELEPORT", "PSYCHIC_TYPE", 0, "EFFECT_TELEPORT")
  move("DISABLE", "NORMAL", 0, "EFFECT_DISABLE")
  move("SPITE", "GHOST", 0, "EFFECT_SPITE")
  move("FORESIGHT", "NORMAL", 0, "EFFECT_FORESIGHT")
  move("PSYCH_UP", "NORMAL", 0, "EFFECT_PSYCH_UP")
  move("FOCUS_ENERGY", "NORMAL", 0, "EFFECT_FOCUS_ENERGY")
  move("SNORE", "NORMAL", 40, "EFFECT_SNORE")
  move("SLEEP_TALK", "NORMAL", 0, "EFFECT_SLEEP_TALK")
  move("REFLECT", "PSYCHIC_TYPE", 0, "EFFECT_REFLECT")
  move("SAFEGUARD", "NORMAL", 0, "EFFECT_SAFEGUARD")
  move("BELLY_DRUM", "NORMAL", 0, "EFFECT_BELLY_DRUM")
  move("RECOVER", "NORMAL", 0, "EFFECT_HEAL")
  move("COUNTER", "FIGHTING", 1, "EFFECT_COUNTER")
  move("MIRROR_COAT", "PSYCHIC_TYPE", 1, "EFFECT_MIRROR_COAT")
  move("SPLASH", "NORMAL", 0, "EFFECT_SPLASH")
  move("LEECH_SEED", "GRASS", 0, "EFFECT_LEECH_SEED")
  move("SANDSTORM", "ROCK", 0, "EFFECT_SANDSTORM")
  move("DREAM_EATER", "PSYCHIC_TYPE", 100, "EFFECT_DREAM_EATER")
  move("DOUBLE_TEAM", "NORMAL", 0, "EFFECT_EVASION_UP")
  move("TOXIC", "POISON", 0, "EFFECT_TOXIC", 85)
  move("REST", "PSYCHIC_TYPE", 0, "EFFECT_HEAL")
  move("EXPLOSION", "NORMAL", 250, "EFFECT_SELFDESTRUCT")
  move("DESTINY_BOND", "GHOST", 0, "EFFECT_DESTINY_BOND")
  move("QUICK_ATTACK", "NORMAL", 40, "EFFECT_PRIORITY_HIT")
  move("TAKE_DOWN", "NORMAL", 90, "EFFECT_RECOIL_HIT", 85)
  move("HYPER_BEAM", "NORMAL", 150, "EFFECT_HYPER_BEAM", 90)
  move("DIG", "GROUND", 60, "EFFECT_FLY")
  move("DRAGON_RAGE", "DRAGON", 40, "EFFECT_STATIC_DAMAGE")
  move("SWORDS_DANCE", "NORMAL", 0, "EFFECT_ATTACK_UP_2")
  move("HAZE", "ICE", 0, "EFFECT_RESET_STATS")
  move("ROAR", "NORMAL", 0, "EFFECT_FORCE_SWITCH")
  move("AMNESIA", "PSYCHIC_TYPE", 0, "EFFECT_SP_DEF_UP_2")
  move("SCREECH", "NORMAL", 0, "EFFECT_DEFENSE_DOWN_2", 85)
  move("PROTECT", "NORMAL", 0, "EFFECT_PROTECT")
  move("SUCKER_PUNCH", "DARK", 80, "EFFECT_SUCKER_PUNCH")
  for _, m in pairs(data.moves) do
    if type(m) == "table" then m.accuracyRaw = math.floor(m.accuracy * 255 / 100) end
  end
  data.pokemon = {
    growthRates = { GROWTH_MEDIUM_FAST = { numerator = 1, denominator = 1,
      squared = 0, linear = 0, constant = 0 } },
    PLAIN = species("PLAIN", { "NORMAL", "NORMAL" }),
    SLOW = species("SLOW", { "NORMAL", "NORMAL" }, 20),
    FAST = species("FAST", { "NORMAL", "NORMAL" }, 200),
    BIRD = species("BIRD", { "NORMAL", "FLYING" }),
    MUD = species("MUD", { "GROUND", "GROUND" }),
    SPOOK = species("SPOOK", { "GHOST", "GHOST" }),
    WEED = species("WEED", { "GRASS", "POISON" }),
    TANK = species("TANK", { "NORMAL", "NORMAL" }),
    FLAME = species("FLAME", { "FIRE", "FIRE" }),
  }
  data.items = {}
  data.text = require("tests.fixture_data.gen2_rom_text_s7_a").text(
    require("tests.fixture_data.gen2_rom_text_s7_b").text(nil, "crystal"), "crystal")
  data.type_chart = { types = {}, matchups = {
    { attacker = "GROUND", defender = "FLYING", multiplier = 0 },
    { attacker = "ELECTRIC", defender = "GROUND", multiplier = 0 },
    { attacker = "GHOST", defender = "NORMAL", multiplier = 0 },
    { attacker = "NORMAL", defender = "GHOST", multiplier = 0 },
    { attacker = "FIGHTING", defender = "GHOST", multiplier = 0 },
    { attacker = "GROUND", defender = "GHOST", multiplier = 20 },
    { attacker = "FIRE", defender = "GRASS", multiplier = 20 },
  }, battleRules = require("tests.gen2_battle_rules_fixture")() }
  for name, index in pairs(manifest.constants.types) do
    data.type_chart.types[name] = { index = index, name = name,
      category = index >= 20 and "special" or "physical" }
  end
  return data
end

local run = T.sdk.loadMods({ MOD }, { data = gameData(), generation = 2 })
local loaded = run.loader.mods.gleaming_ai
T.eq(loaded and loaded.state, "loaded", "the mod loads: "
  .. tostring(loaded and (loaded.failure or loaded.skipReason)))
T.eq(#run.errors, 0, "with no load error: " .. table.concat(run.errors, "; "))
local data = run.data

local function setLevel(level)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_ai = run.loader.modOptions.gleaming_ai or {}
  run.loader.modOptions.gleaming_ai.trainerAi = level
end

local function newMon(id, moves, level)
  local mon = Mon.new(data, id, level or 50, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  mon.moves = {}
  for _, m in ipairs(moves) do mon.moves[#mon.moves + 1] = { id = m, pp = 20, maxPp = 20 } end
  return mon
end

-- A trainer battle: `enemies` and `players` are { species, { moves } } rows.
-- `flags` is the class's AI word (0: Crystal picks at random).
local counter = 0
local function battle(enemies, players, flags, rolls)
  local party, foes = {}, {}
  for i, row in ipairs(players) do party[i] = newMon(row[1], row[2], row[3]) end
  for i, row in ipairs(enemies) do foes[i] = newMon(row[1], row[2], row[3]) end
  local queue = rolls or {}
  return Battle.new({ data = data, party = party,
    trainer = { class = 1, classId = "TEST", name = "TEST", party = foes, items = {},
      attributes = { 0, 0, 0, (flags or 0) % 256, math.floor((flags or 0) / 256), 0, 0, 0 } },
    random = function(n)
      local value = table.remove(queue, 1)
      if value == nil then counter = counter + 1 value = counter end
      return value % n
    end })
end



-- The engine's own replacement: the party's first able Pokemon.
local function faint(b)
  b.enemy.hp = 0
  return b:forcedReplacement("enemy", Battle.firstHealthy(b.enemyParty))
end

-- ------------------------------------------------------------ IMPROVED
do
  local function make()
    return battle({ { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" } }, { "FLAME", { "EMBER" } } },
      { { "WEED", { "TACKLE" } } })
  end
  setLevel("crystal")
  local b = make()
  faint(b)
  T.eq(b.enemyIndex, 2, "CRYSTAL: the first able Pokemon")
  setLevel("improved")
  b = make()
  faint(b)
  T.eq(b.enemyIndex, 3, "IMPROVED: the one whose attack hits the player's type hardest")
  b = make()
  b.enemy.hp = 0
  b:forcedReplacement("enemy", 2, true)
  T.eq(b.enemyIndex, 2, "both fainted together: the engine's pick, the player's is not read")
  -- A bench Pokemon with no attack that works is not sent while another has one.
  b = battle({ { "PLAIN", { "TACKLE" } }, { "PLAIN", { "SPLASH" } }, { "PLAIN", { "TACKLE" } } },
    { { "PLAIN", { "TACKLE" } } })
  faint(b)
  T.eq(b.enemyIndex, 3, "IMPROVED: not one that only knows Splash")
  b = make()
  b.linkBattle = true
  T.eq(Replace.pick(b, true), nil, "a link battle keeps the engine's pick")
  -- Through a real turn: the player's Tackle knocks the trainer's out.
  b = make()
  b.enemy.hp = 1
  b.player.stats.speed = 999
  b:takeTurn({ kind = "move", move = "TACKLE" })
  T.eq(b.enemyIndex, 3, "IMPROVED: the replacement of a real faint")
  local sent = Log.entries()[#Log.entries()]
  T.eq(sent and sent.kind, "sent", "the log has the replacement")
  T.eq(sent and sent.why[1], "type pick", "and why")
end

-- ------------------------------------------------------------ SHARP
do
  local function make()
    return battle({ { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" }, 40 }, { "PLAIN", { "EARTHQUAKE" } } },
      { { "PLAIN", { "TACKLE", "GROWL", "SING", "SPLASH" } } })
  end
  local function shown(b)
    Record.of(b).shown[b.player] = { TACKLE = true, GROWL = true, SING = true, SPLASH = true }
  end
  setLevel("improved")
  local b = make()
  shown(b)
  faint(b)
  T.eq(b.enemyIndex, 2, "IMPROVED: a tie by type keeps the party's order")
  setLevel("sharp")
  b = make()
  shown(b)
  faint(b)
  T.eq(b.enemyIndex, 3, "SHARP: the one that wins the race")
  -- None wins and none gets to act (each falls to one hit, moving
  -- second): the least of them, the stronger one is kept for later.
  b = battle({ { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" }, 20 }, { "TANK", { "TACKLE" }, 30 } },
    { { "PLAIN", { "EARTHQUAKE", "GROWL", "SING", "SPLASH" }, 80 } })
  Record.of(b).shown[b.player] = { EARTHQUAKE = true, GROWL = true, SING = true, SPLASH = true }
  local before = b.enemyParty[2].hp
  b.enemyParty[2].hp = math.max(1, math.floor(before / 4))
  faint(b)
  T.eq(b.enemyIndex, 2, "SHARP: losing anyway and none gets to act, the least of them")
  -- Nothing on the trainer's side changed while it read the bench.
  T.eq(b.enemyParty[3].volatile, nil, "no volatile on a bench Pokemon it read")
  -- None gets to act (each falls to one hit, moving second): not the ace
  -- (the bulky one weak to the player's type, a Meganium into an
  -- Arcanine), but the least of them.
  b = battle({ { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" }, 20 }, { "WEED", { "TACKLE" }, 30 } },
    { { "FLAME", { "EMBER", "GROWL", "SING", "SPLASH" }, 90 } })
  Record.of(b).shown[b.player] = { EMBER = true, GROWL = true, SING = true, SPLASH = true }
  b.player.stats.speed = 999
  faint(b)
  T.eq(b.enemyIndex, 2, "SHARP: none gets to act, the ace is kept for last")
  -- Both live through a hit: the one closest to winning the race, not the
  -- one with the most HP to lose.
  b = battle({ { "PLAIN", { "TACKLE" } }, { "TANK", { "TACKLE" }, 50 }, { "PLAIN", { "EARTHQUAKE" }, 50 } },
    { { "PLAIN", { "TACKLE", "GROWL", "SING", "SPLASH" }, 50 } })
  Record.of(b).shown[b.player] = { TACKLE = true, GROWL = true, SING = true, SPLASH = true }
  b.enemyParty[3].hp = math.max(1, math.floor(b.enemyParty[3].hp * 0.6))
  b.player.hp = b.player.stats.hp
  faint(b)
  T.eq(b.enemyIndex, 3, "SHARP: losing anyway, the one closest to winning")
end

-- ------------------------------------------------------------ the log
do
  setLevel("improved")
  local b = battle({ { "PLAIN", { "TACKLE", "TELEPORT" } } }, { { "PLAIN", { "TACKLE" } } }, 0x0001)
  local id = b:enemyMove()
  local e = Log.entries()[#Log.entries()]
  T.eq(#Log.entries(), 1, "a new battle starts a new log")
  T.eq(e.kind .. ":" .. tostring(e.move), "move:" .. tostring(id), "the move is logged")
  local set = false
  for _, w in ipairs(e.why) do if w == "out: trainer" then set = true end end
  T.check(set, "with why: Teleport against a trainer was set aside (" .. table.concat(e.why, ", ") .. ")")
  T.eq(Log.word("dismissed.immune"), "out: immune", "a reason's words")
  T.eq(Log.word("replaced.changed"), nil, "a counter that is no reason")
  local up = Log.diff({ a = 1, b = 2 }, { a = 1, b = 3, c = 1 })
  T.eq(table.concat(up, ","), "b,c", "the counters that went up")
end

-- ------------------------------------------------------------ the split
do
  local b = battle({ { "PLAIN", { "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  local ember = b:moveDef("EMBER")
  T.eq(Category.physical(b, "EMBER", ember), false, "no split: Fire is special by its type")
  local on = true
  Category.find = function(id)
    if id ~= "gleaming_split" then return nil end
    return { exports = { enabled = function() return on end,
      categoryOf = function(moveId) return moveId == "EMBER" and "physical" or nil end } }
  end
  T.eq(Category.physical(b, "EMBER", ember), true, "with the split: the move's own category")
  on = false
  T.eq(Category.physical(b, "EMBER", ember), false, "the split's option off: the type's")
  T.eq(Category.physical(b, nil, ember), false, "an assumed move: its type")
  Category.find = nil
end

-- ------------------------------------------------------------ debug rows
do
  local d = { pokemon = { PIDGEY = { name = "PIDGEY" }, RATTATA = { name = "RATTATA" } },
    moves = { GUST = { name = "GUST" } }, items = { POTION = { name = "POTION" } },
    trainers = { classes = {
      FALKNER = { index = 1, trainers = { { id = "FALKNER1", name = "FALKNER", party = { { species = "PIDGEY" } } } } },
      RIVAL1 = { index = 9, trainers = {
        { id = "RIVAL1_1", name = "?", party = { { species = "RATTATA" } } },
        { id = "RIVAL1_2", name = "?", party = { { species = "RATTATA" } } } } },
      YOUNGSTER = { index = 22, trainers = { { id = "JOEY1", name = "JOEY", party = { { species = "RATTATA" } } } } },
    } } }
  T.eq(Debug.entryRow(d, { turn = 3, kind = "move", species = "PIDGEY", move = "GUST", why = { "KO first" } }).label,
    "T3 Pidgey: Gust", "a move's row")
  T.eq(Debug.entryRow(d, { turn = 3, kind = "move", species = "PIDGEY", move = "GUST", why = {} }).value,
    "Crystal", "a choice no rule made")
  T.eq(Debug.entryRow(d, { turn = 4, kind = "switch", species = "PIDGEY", into = "RATTATA", why = { "x" } }).label,
    "T4 Pidgey: switch to Rattata", "a switch's row")
  T.eq(Debug.entryRow(d, { turn = 5, kind = "item", species = "PIDGEY", item = "POTION", why = {} }).label,
    "T5 Pidgey: Potion", "an item's row")
  local rows = Debug.countRows({ ["dismissed.immune"] = 2, ["notNow.low"] = 1, ["dismissed.has"] = 0 }, 1, Log.word)
  T.eq(#rows, 1, "a tab shows its own counters above zero")
  T.eq(rows[1].label .. "=" .. rows[1].value, "out: immune=2", "in words")
  local bosses = Debug.bosses(d)
  T.eq(#bosses, 2, "Falkner and the rival; a Youngster is no boss")
  T.eq(bosses[1].label, "Falkner", "in the game's order")
  T.eq(bosses[2].label .. " " .. #bosses[2].members, "Rival 1 2", "the rival's battles")
  -- The page, against a fake of gleaming_debug's API.
  local page, opened, fought = nil, {}, nil
  local api = {
    addPage = function(p) page = p return p end,
    list = function(opts) opened[#opened + 1] = opts return opts end,
    battle = function(opts) fought = opts return true end,
  }
  Debug.register(api, { Log = Log, stats = { dismissed = { immune = 4 }, finished = 2 } })
  T.eq(page and page.id, "gleaming_ai", "the AI tab")
  local top = page.rows({})
  T.eq(#top, 3, "three rows")
  T.eq(top[1].label .. "/" .. top[2].label .. "/" .. top[3].label, "Last battle/What it did/Fight a boss", "named")
  local ctx = { game = { data = d }, say = function() end }
  top[2].action(ctx)
  local counts = opened[#opened].rows(2)
  T.eq(counts[1] and counts[1].label, "KO first", "the Not now tab")
  top[3].action(ctx)
  local bossRows = opened[#opened].rows()
  bossRows[1].action(ctx)
  T.eq(fought and fought.trainer.class .. ":" .. fought.trainer.member, "FALKNER:1", "Fight a boss fights it")
  top[1].action(ctx)
  T.check(#opened[#opened].rows() >= 1, "Last battle lists the log")
end

run.release()
T.finish("gleaming_ai replace")
