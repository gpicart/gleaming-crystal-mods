-- Gleaming Items in the real game, with every mod of the repository
-- installed (Gleaming Split, Moveset and Abilities on the same engine
-- functions included).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_items/tests/drivers/items.lua
--
-- Checks: the twelve items are in the game's data with indexes no other
-- item has; a wild battle where a Life Orb Machop's Karate Chop costs it a
-- tenth of its HP, with the line, through the real battle menu; then, on
-- the same battle, Muscle Band, Choice Band and Expert Belt on the damage,
-- Wise Glasses not on a physical move, the Choice Scarf on the Speed; then
-- a Choice Band turn into a Rocky Helmet (the helmet's sixth, the lock, the
-- menu's refusal with its line), the Assault Vest's refusal, a Shell Bell
-- turn and a Focus Sash that holds one hit and comes back after the battle.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[items] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[items] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader.mods.gleaming_items
  if not ok(entry and entry.state == "loaded", "the mod loaded") then return finish() end
  local exports = loader.exports.gleaming_items
  local data, save, world = game.data, game.save, game.world

  -- The items, with indexes of their own.
  local seen, clash = {}, nil
  for id, def in pairs(data.items) do
    if type(def) == "table" and def.index then
      if seen[def.index] and seen[def.index] ~= id then clash = id .. "/" .. seen[def.index] end
      seen[def.index] = id
    end
  end
  local present = 0
  for _, id in ipairs(exports.ITEMS) do
    if data.items[id] and data.items[id].index then present = present + 1 end
  end
  ok(present == 12, "the twelve items are in the game (%d)", present)
  ok(clash == nil, "no two items share an index (%s)", tostring(clash))

  local function mk(sp, lv, moves, item)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    m.item = item
    m.moves = {}
    for i, id in ipairs(moves) do m.moves[i] = { id = id, pp = 20 } end
    return m
  end
  save.party = { mk("MACHOP", 30, { "KARATE_CHOP" }, "LIFE_ORB") }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local wild = Mon.new(data, "SNORLAX", 50, { wild = true })
  wild.moves = { { id = "SPLASH", pp = 40 } }
  ok(world:startBattle({ wild = wild }), "a wild battle starts")
  local screen
  for _ = 1, 900 do
    local top = game.stack:top()
    if top and top.battle then screen = top break end
    U.wait(1)
  end
  if not ok(screen ~= nil, "the battle screen is up") then return finish() end
  for f = 1, 2000 do
    if screen.phase == "menu" then break end
    if f % 40 == 0 then U.tap(game, "a") end
    U.wait(1)
  end
  local b = screen.battle
  local me = b.player
  local hp, foeHp = me.hp, b.enemy.hp
  local said = false
  local emit = b.emit
  b.emit = function(self, e)
    if type(e) == "table" and e.text and tostring(e.text):find("lost some of its", 1, true) then said = true end
    return emit(self, e)
  end
  local turn = b.turn
  for _ = 1, 3000 do
    if b.turn ~= turn and screen.phase == "menu" then break end
    local phase = screen.phase
    U.tap(game, (phase == "menu" or phase == "moves") and "a" or "b")
    U.wait(2)
    if b.over then break end
  end
  ok(b.enemy.hp < foeHp, "Karate Chop landed (%d -> %d)", foeHp, b.enemy.hp)
  local cost = math.max(1, math.floor(me.maxHp / 10))
  ok(hp - me.hp == cost, "Life Orb took a tenth of the max HP (%d of %d)", hp - me.hp, me.maxHp)
  b.emit = emit
  ok(said, "with its line")
  U.still(game, (os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots") .. "/items-life-orb.png")

  -- Damage on the live battle, rolls fixed (no critical, top damage roll).
  local random = b.random
  b.random = function(n) return (n or 1) > 1 and n - 1 or 0 end
  -- One attacker for every hit: Mon.new rolls its DVs, nature and ability.
  local user = mk("MACHAMP", 90, { "TACKLE", "KARATE_CHOP" })
  local function hit(item, moveId)
    user.item = item
    return (b:hitOnce(user, b.enemy, b:moveDef(moveId), { moveId = moveId, calculateOnly = true }))
  end
  local plain, chop = hit(nil, "TACKLE"), hit(nil, "KARATE_CHOP")
  local function near(got, want, what)
    ok(math.abs(got - want) <= math.max(1, want * 0.03), "%s: %d, about %d", what, got, math.floor(want))
  end
  near(hit("MUSCLE_BAND", "TACKLE"), plain * 1.1, "Muscle Band on Tackle")
  near(hit("CHOICE_BAND", "TACKLE"), plain * 1.5, "Choice Band on Tackle")
  ok(hit("WISE_GLASSES", "TACKLE") == plain, "Wise Glasses does nothing for Tackle")
  near(hit("EXPERT_BELT", "KARATE_CHOP"), chop * 1.2, "Expert Belt on a super effective Karate Chop")
  ok(hit("EXPERT_BELT", "TACKLE") == plain, "Expert Belt: not on a neutral Tackle")
  b.random = random

  local speed = b:effectiveSpeed(me)
  me.item = "CHOICE_SCARF"
  ok(b:effectiveSpeed(me) == math.floor(speed * 3 / 2), "Choice Scarf: Speed x1.5 (%d -> %d)", speed,
    b:effectiveSpeed(me))

  -- One turn through the real menu with the move in `slot`.
  local function turnWith(slot)
    local start = b.turn
    for _ = 1, 3000 do
      if b.turn ~= start and screen.phase == "menu" then return true end
      if b.over then return false end
      local phase = screen.phase
      if phase == "moves" then screen.moveIndex = slot end
      U.tap(game, (phase == "menu" or phase == "moves") and "a" or "b")
      U.wait(2)
    end
    return false
  end
  local function openMoves()
    for _ = 1, 200 do
      if screen.phase == "moves" then return true end
      U.tap(game, screen.phase == "menu" and "a" or "b")
      U.wait(2)
    end
    return false
  end

  me.hp = me.maxHp
  me.item = "CHOICE_BAND"
  me.moves = { { id = "KARATE_CHOP", pp = 20 }, { id = "LEER", pp = 20 } }
  b.enemy.item = "ROCKY_HELMET"
  hp = me.hp
  ok(turnWith(1), "a Choice Band turn: Karate Chop")
  ok(hp - me.hp == math.max(1, math.floor(me.maxHp / 6)), "Rocky Helmet took a sixth of the max HP (%d of %d)",
    hp - me.hp, me.maxHp)
  b.enemy.item = nil
  ok(b:moveDisabled(me, "LEER") and not b:moveDisabled(me, "KARATE_CHOP"), "the band locks Karate Chop")
  if openMoves() then
    local turn2 = b.turn
    screen:chooseMove(2)
    ok(screen.phase == "refuse-move" and tostring(screen.message):find("allows only one", 1, true) ~= nil,
      "the menu refuses Leer with the band's line (%s)", tostring(screen.message))
    ok(b.turn == turn2, "no turn was spent")
    U.wait(60)
    U.still(game, (os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots") .. "/items-choice.png")
  else
    ok(false, "the move menu opens")
  end

  me.item = "ASSAULT_VEST"
  if openMoves() then
    screen:chooseMove(2)
    ok(screen.phase == "refuse-move" and tostring(screen.message):find("ASSAULT VEST", 1, true) ~= nil,
      "the Assault Vest refuses Leer (%s)", tostring(screen.message))
  else
    ok(false, "the move menu opens again")
  end

  me.item = "SHELL_BELL"
  me.hp = math.max(1, me.maxHp - 30)
  hp, foeHp = me.hp, b.enemy.hp
  ok(turnWith(1), "a Shell Bell turn: Karate Chop")
  local dealt = foeHp - b.enemy.hp
  ok(me.hp - hp == math.min(30, math.max(1, math.floor(dealt / 8))), "Shell Bell gave back an eighth (%d of %d)",
    me.hp - hp, dealt)

  me.item = "FOCUS_SASH"
  me.hp = me.maxHp
  b:dealDamage(b.enemy, me, me.maxHp * 3, {})
  ok(me.hp == 1 and me.item == nil, "Focus Sash: 1 HP left and the sash is used (%d, %s)", me.hp,
    tostring(me.item))
  -- A real end: the foe at 1 HP takes one more Karate Chop.
  b.enemy.hp = 1
  turnWith(1)
  for _ = 1, 3000 do
    if game.stack:top() ~= screen then break end
    U.tap(game, "a")
    U.wait(2)
  end
  ok(save.party[1].item == "FOCUS_SASH", "the sash comes back after the battle (%s)", tostring(save.party[1].item))
  finish()
end
