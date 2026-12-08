-- Gleaming Moveset, PR 6 (docs/dev/moveset-plan.md, "Mechanics I"): U-turn,
-- Volt Switch, Knock Off, Trick, Bug Bite and Sucker Punch, on
-- gen1recomp's real Gen 2 battle with the mod loaded by the engine's own
-- loader (its registries, hooks and events live while the battles run).
--
-- No ROM: the species, moves and items below are made up for the test, in
-- the shape gen1recomp's import writes them.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Ai = require("src.battle.gen2.Ai")
local MechanicsI = require("mods.gleaming_moveset.src.MechanicsI")

local MOD = "mods/gleaming_moveset"
local SPLIT = "mods/gleaming_moveset/tests/fixtures/gleaming_split"

-- ------------------------------------------------------------------ data

local function species(id, types, speed)
  return { id = id, index = 1, name = id, types = types, baseStats = {
    hp = 100, attack = 100, defense = 100, speed = speed or 100,
    specialAttack = 100, specialDefense = 100 },
    catchRate = 45, baseExp = 100, growthRate = "GROWTH_MEDIUM_FAST",
    genderRatio = 127, levelMoves = {}, evolutions = {} }
end

local function testData()
  local data = T.fixtures.fresh()
  data.moves = { generation = 2, source = "ROM:Moves" }
  local function move(id, type_, power, effect)
    data.moves[id] = { id = id, name = id, type = type_, power = power, accuracy = 100,
      accuracyRaw = 255, pp = 20, effect = effect, effectChance = 0, effectChanceRaw = 0 }
  end
  move("TACKLE", "NORMAL", 35, "EFFECT_NORMAL_HIT")
  move("QUICK_ATTACK", "NORMAL", 40, "EFFECT_PRIORITY_HIT")
  move("SPLASH", "NORMAL", 0, "EFFECT_SPLASH")
  move("TAKE_DOWN", "NORMAL", 90, "EFFECT_RECOIL_HIT")
  -- One Crystal move per Crystal effect the other new moves stand on, as
  -- the game has them all (Nasty Plot's unused EFFECT_SP_ATK_UP_2 is the
  -- mod's own marker).
  do
    local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
    local manifest = require("src.link.Json").decode(f:read("*a"))
    f:close()
    local crystalEffects, used = {}, {}
    for _, id in ipairs(manifest.constants.moveEffectOrder) do crystalEffects[id] = true end
    for _, m in pairs(data.moves) do if type(m) == "table" then used[m.effect] = true end end
    for _, record in pairs(require("mods.gleaming_moveset.src.Moves").LIST) do
      local effect = record.effect
      if crystalEffects[effect] and not used[effect] and effect ~= "EFFECT_SP_ATK_UP_2" then
        used[effect] = true
        move("STAND_IN_" .. effect, "NORMAL", 0, effect)
      end
    end
  end
  data.pokemon = {
    growthRates = { GROWTH_MEDIUM_FAST = { numerator = 1, denominator = 1,
      squared = 0, linear = 0, constant = 0 } },
    PLAIN = species("PLAIN", { "NORMAL", "NORMAL" }),
    FAST = species("FAST", { "NORMAL", "NORMAL" }, 200),
    SLOW = species("SLOW", { "NORMAL", "NORMAL" }, 20),
    ROCKY = species("ROCKY", { "ROCK", "ROCK" }),
    MUDDY = species("MUDDY", { "GROUND", "GROUND" }),
  }
  data.items = {
    LEFTOVERS = { id = "LEFTOVERS", name = "LEFTOVERS", heldEffect = "HELD_LEFTOVERS", heldParameter = 10 },
    BERRY = { id = "BERRY", name = "BERRY", heldEffect = "HELD_BERRY", heldParameter = 10 },
    BERRY_JUICE = { id = "BERRY_JUICE", name = "BERRY JUICE", heldEffect = "HELD_BERRY", heldParameter = 20 },
    PSNCUREBERRY = { id = "PSNCUREBERRY", name = "PSNCUREBERRY", heldEffect = "HELD_HEAL_POISON" },
    BITTER_BERRY = { id = "BITTER_BERRY", name = "BITTER BERRY", heldEffect = "HELD_HEAL_CONFUSION" },
    MYSTERYBERRY = { id = "MYSTERYBERRY", name = "MYSTERYBERRY", heldEffect = "HELD_RESTORE_PP", heldParameter = 5 },
    FLOWER_MAIL = { id = "FLOWER_MAIL", name = "FLOWER MAIL" },
  }
  local text = require("tests.fixture_data.gen2_rom_text_s7_a").text(
    require("tests.fixture_data.gen2_rom_text_s7_b").text(nil, "crystal"), "crystal")
  for _, label in ipairs({ "AttackMissedText", "AttackMissed2Text", "DoesntAffectText",
      "ButItFailedText", "RegainedHealthText", "EnemyWithdrewText", "BattleText_EnemySentOut",
      "GoMonText", "BattleMonNicknameText" }) do
    text[label] = text[label] or (label .. "{PROMPT}")
  end
  data.text = text
  local types = {}
  local physical = { NORMAL = true, FIGHTING = true, FLYING = true, POISON = true, GROUND = true,
    ROCK = true, BUG = true, GHOST = true, STEEL = true }
  for name, index in pairs({ NORMAL = 0, FIGHTING = 1, FLYING = 2, POISON = 3, GROUND = 4, ROCK = 5,
      BUG = 7, GHOST = 8, STEEL = 9, FIRE = 20, WATER = 21, GRASS = 22, ELECTRIC = 23,
      PSYCHIC_TYPE = 24, ICE = 25, DRAGON = 26, DARK = 27 }) do
    types[name] = { index = index, name = name, category = physical[name] and "physical" or "special" }
  end
  data.type_chart = { types = types, matchups = {
    { attacker = "ELECTRIC", defender = "GROUND", multiplier = 0 },
    { attacker = "NORMAL", defender = "ROCK", multiplier = 5 },
  }, battleRules = require("tests.gen2_battle_rules_fixture")() }
  return data
end

local run = T.sdk.loadMods({ SPLIT, MOD }, { data = testData(), generation = 2 })
local data = run.data
T.eq(run.loader.mods.gleaming_moveset and run.loader.mods.gleaming_moveset.state, "loaded",
  "the mod loads: " .. table.concat(run.errors, "; "))
T.eq(#run.errors, 0, "with no load error: " .. table.concat(run.errors, "; "))

-- ------------------------------------------------------------- the records

for _, id in pairs(MechanicsI.EFFECTS) do
  local record = data.gen2MoveEffects and data.gen2MoveEffects[id]
  T.check(record and record.kind == "primary" and type(record.run) == "function",
    id .. " is a primary move_effects record")
end
for id, effect in pairs({ U_TURN = "EFFECT_SWITCH_HIT", VOLT_SWITCH = "EFFECT_SWITCH_HIT",
    KNOCK_OFF = "EFFECT_KNOCK_OFF", TRICK = "EFFECT_TRICK", BUG_BITE = "EFFECT_BUG_BITE",
    SUCKER_PUNCH = "EFFECT_SUCKER_PUNCH" }) do
  T.eq(data.moves[id] and data.moves[id].effect, effect, id .. " runs " .. effect)
end
for label, text in pairs(MechanicsI.TEXT) do
  T.eq(data.text[label], text, "the line " .. label .. " is in the game's text")
  local longest = 0
  for line in (text:gsub("{PROMPT}", "") .. "\n"):gmatch("(.-)[\n\11]") do
    local filled = line:gsub("{USER}", "Enemy ABCDEFGHIJ"):gsub("{TARGET}", "Enemy ABCDEFGHIJ")
      :gsub("{STRBUF}", "ABCDEFGHIJKL")
    longest = math.max(longest, #filled)
  end
  T.check(longest <= 18, label .. ": every line fits the box (" .. longest .. ")")
end
T.eq(run.loader.exports.gleaming_split.registered.VOLT_SWITCH, "special", "Volt Switch is special")
T.eq(run.loader.exports.gleaming_split.registered.TRICK, "status", "Trick is a status move")

-- ---------------------------------------------------------------- battles

local function mon(id, moves, opts)
  opts = opts or {}
  local m = Mon.new(data, id, opts.level or 50, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 },
    item = opts.item })
  m.moves = {}
  for i, move in ipairs(moves or { "TACKLE" }) do m.moves[i] = { id = move, pp = 20, maxPp = 20 } end
  return m
end

-- A battle where every roll lands and never crits; `trainer` gives the foe a
-- party, else it is wild.
local function newBattle(party, foes, trainer)
  local opts = { data = data, party = party, save = { player = { name = "GOLD" } },
    random = function(n) return n - 1 end }
  if trainer then
    opts.trainer = { name = "RIVAL", party = foes }
  else
    opts.wild = foes[1]
  end
  local battle = Battle.new(opts)
  battle.accuracyRoll = function() return true end
  return battle
end

local function texts(battle)
  local out = {}
  for _, event in ipairs(battle:takeEvents() or {}) do
    if event.text then out[#out + 1] = event.text end
  end
  return table.concat(out, " | ")
end

-- U-turn: the player's goes back for the first able one in party order.
do
  local a, b, c = mon("PLAIN", { "U_TURN" }), mon("PLAIN"), mon("PLAIN")
  b.hp = 0
  local e1 = mon("PLAIN")
  local battle = newBattle({ a, b, c }, { e1, mon("PLAIN") }, true)
  local hp = e1.hp
  battle:useMove(a, e1, "U_TURN")
  T.check(e1.hp < hp, "U-turn hits")
  T.check(battle.player == c, "then the player's next able Pokemon (party order, fainted skipped) comes in")
  T.eq(battle.playerIndex, 3, "slot 3")
  local said = texts(battle)
  T.check(said:find("came back!", 1, true) ~= nil, "with the came-back line: " .. said)
  T.check(battle.participants[3] == true, "the one that came in takes part")
end

-- Nobody on the bench: U-turn is a plain hit.
do
  local a = mon("PLAIN", { "U_TURN" })
  local battle = newBattle({ a }, { mon("PLAIN"), mon("PLAIN") }, true)
  battle:useMove(a, battle.enemy, "U_TURN")
  T.check(battle.player == a, "with no one to send in, the user stays")
end

-- A trainer's U-turn sends in the Pokemon that resists the player's type.
do
  local e1, e2, e3 = mon("PLAIN", { "U_TURN" }), mon("PLAIN"), mon("ROCKY")
  local battle = newBattle({ mon("PLAIN") }, { e1, e2, e3 }, true)
  battle:useMove(e1, battle.player, "U_TURN")
  T.check(battle.enemy == e3, "the trainer sends in Rocky, which resists Normal")
end

-- A wild Pokemon has nobody to switch to.
do
  local wild = mon("PLAIN", { "U_TURN" })
  local battle = newBattle({ mon("PLAIN") }, { wild })
  battle:useMove(wild, battle.player, "U_TURN")
  T.check(battle.enemy == wild, "a wild Pokemon's U-turn is a plain hit")
end

-- Volt Switch does not affect a Ground type, and nobody switches.
do
  local a, b = mon("PLAIN", { "VOLT_SWITCH" }), mon("PLAIN")
  local foe = mon("MUDDY")
  local battle = newBattle({ a, b }, { foe, mon("PLAIN") }, true)
  local hp = foe.hp
  battle:useMove(a, foe, "VOLT_SWITCH")
  T.eq(foe.hp, hp, "Volt Switch does nothing to a Ground type")
  T.check(battle.player == a, "and the user stays")
end

-- A target that faints is replaced first; the user stays.
do
  local a, b = mon("PLAIN", { "U_TURN" }), mon("PLAIN")
  local foe = mon("PLAIN")
  foe.hp = 1
  local battle = newBattle({ a, b }, { foe, mon("PLAIN") }, true)
  battle:useMove(a, foe, "U_TURN")
  T.eq(foe.hp, 0, "the hit KOs")
  T.check(battle.player == a, "and the user does not switch")
end

-- A whole turn: the faster U-turn goes first, and the foe's move hits the
-- Pokemon that came in.
do
  local a, b = mon("FAST", { "U_TURN" }), mon("PLAIN")
  local foe = mon("SLOW", { "TACKLE" })
  local battle = newBattle({ a, b }, { foe, mon("PLAIN") }, true)
  local aHp, bHp = a.hp, b.hp
  battle:takeTurn({ kind = "move", move = "U_TURN" })
  T.eq(a.hp, aHp, "the U-turn user is not hit")
  T.check(b.hp < bHp, "the foe's Tackle lands on the one that came in")
  T.check(battle.player == b, "who is now out")
end

-- Knock Off: 1.5 times as hard while the target holds an item, which goes.
do
  local function knock(item, substitute)
    local a = mon("PLAIN", { "KNOCK_OFF" })
    local foe = mon("PLAIN", nil, { item = item })
    local battle = newBattle({ a }, { foe, mon("PLAIN") }, true)
    foe.maxHp, foe.hp = 999, 999
    if substitute then battle:volatile(foe).substitute = 500 end
    battle:useMove(a, foe, "KNOCK_OFF")
    return 999 - foe.hp, foe.item, texts(battle), battle
  end
  local plain = knock(nil)
  local boosted, left, said = knock("LEFTOVERS")
  T.check(plain > 0, "Knock Off hits")
  T.check(boosted > plain and math.abs(boosted - plain * 1.5) <= 2,
    ("1.5 times as hard against a held item (%d vs %d)"):format(boosted, plain))
  T.eq(left, nil, "the item is knocked away")
  T.check(said:find("LEFTOVERS", 1, true) and said:find("was knocked off!", 1, true),
    "with its line: " .. said)
  local mail, kept = knock("FLOWER_MAIL")
  T.eq(kept, "FLOWER_MAIL", "Mail stays")
  T.eq(mail, plain, "and gives no extra power")
  local _, behind = knock("LEFTOVERS", true)
  T.eq(behind, "LEFTOVERS", "a Substitute keeps the item")
end

-- The player's item comes back when the battle ends.
do
  local a = mon("PLAIN", nil, { item = "LEFTOVERS" })
  local foe = mon("PLAIN", { "KNOCK_OFF" })
  local battle = newBattle({ a }, { foe }, true)
  battle:useMove(foe, a, "KNOCK_OFF")
  T.eq(a.item, nil, "the trainer's Knock Off takes the player's Leftovers")
  battle:endBattle("win")
  T.eq(a.item, "LEFTOVERS", "and they are back after the battle")
end

-- Trick.
do
  local a = mon("PLAIN", { "TRICK" }, { item = "BERRY" })
  local foe = mon("PLAIN", nil, { item = "LEFTOVERS" })
  local battle = newBattle({ a }, { foe }, true)
  battle:useMove(a, foe, "TRICK")
  T.eq(a.item, "LEFTOVERS", "Trick takes the foe's item")
  T.eq(foe.item, "BERRY", "and hands over the user's")
  local said = texts(battle)
  T.check(said:find("switched items", 1, true) and said:find("obtained", 1, true), "with its lines: " .. said)
  battle:endBattle("win")
  T.eq(a.item, "BERRY", "after a trainer battle the player has their own item back")

  local b = mon("PLAIN", { "TRICK" })
  local empty = newBattle({ b }, { mon("PLAIN") }, true)
  empty:useMove(b, empty.enemy, "TRICK")
  T.eq(b.item, nil, "nothing to swap: Trick fails")

  local c = mon("PLAIN", { "TRICK" }, { item = "FLOWER_MAIL" })
  local mailBattle = newBattle({ c }, { mon("PLAIN", nil, { item = "LEFTOVERS" }) }, true)
  mailBattle:useMove(c, mailBattle.enemy, "TRICK")
  T.eq(c.item, "FLOWER_MAIL", "Mail cannot be tricked away")

  local d = mon("PLAIN", { "TRICK" }, { item = "BERRY" })
  local wild = mon("PLAIN", nil, { item = "LEFTOVERS" })
  local wildBattle = newBattle({ d }, { wild })
  wildBattle:useMove(d, wild, "TRICK")
  wildBattle:endBattle("run")
  T.eq(d.item, "LEFTOVERS", "the player's own Trick on a wild Pokemon is a trade that stays")
end

-- Bug Bite.
do
  local function bite(item, setup)
    local a = mon("PLAIN", { "BUG_BITE" })
    local foe = mon("PLAIN", nil, { item = item })
    local battle = newBattle({ a }, { foe }, true)
    foe.maxHp, foe.hp = 999, 999
    if setup then setup(a, battle) end
    battle:useMove(a, foe, "BUG_BITE")
    return a, foe, texts(battle)
  end
  local a, foe, said = bite("BERRY", function(user) user.hp = user.hp - 30 end)
  T.eq(foe.item, nil, "Bug Bite eats the target's Berry")
  T.eq(a.hp, a.maxHp - 20, "and the user gets its 10 HP")
  T.check(said:find("stole and ate", 1, true) ~= nil, "with its line: " .. said)
  a = bite("PSNCUREBERRY", function(user) user.status = "poison" end)
  T.eq(a.status, nil, "a PSNCUREBERRY cures the user's poison")
  a = bite("BITTER_BERRY", function(user, battle) battle:volatile(user).confuseCount = 3 end)
  T.eq(a.volatile.confuseCount, nil, "a BITTER BERRY its confusion")
  a = bite("MYSTERYBERRY", function(user)
    user.moves[2] = { id = "TACKLE", pp = 0, maxPp = 20 }
  end)
  T.eq(a.moves[2].pp, 5, "a MYSTERYBERRY gives 5 PP back")
  foe = select(2, bite("BERRY_JUICE"))
  T.eq(foe.item, "BERRY_JUICE", "Berry Juice is not a Berry")
  foe = select(2, bite("LEFTOVERS"))
  T.eq(foe.item, "LEFTOVERS", "nor are Leftovers")
end

-- Sucker Punch: first against an attack, nothing against a status move.
do
  local function punch(foeMove)
    local a = mon("SLOW", { "SUCKER_PUNCH" })
    local foe = mon("FAST", { foeMove })
    local battle = newBattle({ a }, { foe }, true)
    foe.maxHp, foe.hp = 999, 999
    local aHp = a.hp
    battle:takeTurn({ kind = "move", move = "SUCKER_PUNCH" })
    return 999 - foe.hp, aHp - a.hp, battle
  end
  local dealt, _, battle = punch("TACKLE")
  T.check(dealt > 0, "Sucker Punch hits a foe that attacks")
  T.eq(battle.firstMover, "player", "and the slower user moves first")
  dealt = punch("SPLASH")
  T.eq(dealt, 0, "it fails against a status move")
  dealt, _, battle = punch("QUICK_ATTACK")
  T.eq(battle.firstMover, "enemy", "at equal priority the faster Quick Attack goes first")
  T.eq(dealt, 0, "and Sucker Punch fails, the foe having moved")

  -- Under Trick Room (PR 7) priority still comes first.
  local function roomPunch(foeMove)
    local a = mon("FAST", { "SUCKER_PUNCH" })
    local foe = mon("SLOW", { foeMove })
    local room = newBattle({ a }, { foe }, true)
    foe.maxHp, foe.hp = 999, 999
    room:useMove(a, foe, "TRICK_ROOM")
    room:takeEvents()
    room:takeTurn({ kind = "move", move = "SUCKER_PUNCH" })
    return 999 - foe.hp, room
  end
  dealt, battle = roomPunch("TACKLE")
  T.check(dealt > 0 and battle.firstMover == "player",
    "under Trick Room the faster Sucker Punch still beats a Tackle (+1 over 0)")
  dealt, battle = roomPunch("QUICK_ATTACK")
  T.eq(battle.firstMover, "enemy", "and at equal priority Trick Room lets the slower Quick Attack go first")
  T.eq(dealt, 0, "so Sucker Punch fails")
end

-- ------------------------------------------------------------------- AI

do
  local battle = newBattle({ mon("PLAIN") }, { mon("PLAIN", { "TRICK", "TACKLE" }) }, true)
  local function score(moveId, context)
    local view = { context = context or {}, damage = 0 }
    return MechanicsI.aiScore(view, data.moves[moveId], 20)
  end
  T.check(MechanicsI.current() == battle, "the AI layer reads the battle being fought")
  T.check(score("TRICK") >= 30, "Trick with nothing to swap is off the table")
  battle.player.item = "LEFTOVERS"
  T.eq(score("TRICK"), 19, "Trick that takes Leftovers for nothing is good")
  T.eq(score("KNOCK_OFF"), 19, "Knock Off against a held item is encouraged")
  battle.player.item = nil
  T.eq(score("KNOCK_OFF"), 20, "and neutral against none")
  T.eq(score("SUCKER_PUNCH", { playerLastPower = 0 }), 22, "Sucker Punch after a status move is discouraged")
  T.eq(score("SUCKER_PUNCH", { playerLastPower = 40 }), 19, "and after an attack encouraged")
  T.eq(score("TACKLE"), 20, "other moves are not touched")

  -- Through Ai.choose with the merged layers: a trainer never picks a Trick
  -- that would fail.
  local picks = {}
  for roll = 0, 3 do
    local chosen = Ai.choose({
      moves = { { id = "TRICK", pp = 10 }, { id = "TACKLE", pp = 20 } },
      moveDef = function(id) return data.moves[id] end,
      attacker = { level = 50, types = { "NORMAL" } },
      defender = { hp = 100, types = { "NORMAL" } },
      typeChart = data.type_chart, data = data, flags = Ai.FLAGS.BASIC or 1,
      random = function(n) return roll % n end,
    })
    picks[chosen] = true
  end
  T.check(picks.TACKLE and not picks.TRICK, "Ai.choose never picks a Trick that would fail")
end

run.release()
T.finish("gleaming_moveset mechanics I")
