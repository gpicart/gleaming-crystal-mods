-- Gleaming Items PR 1 in the real game, with every mod of the repository
-- installed (Gleaming Split, Moveset and Abilities on the same engine
-- functions included).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_items/tests/drivers/items.lua
--
-- Checks: the twelve items are in the game's data with indexes no other
-- item has; a wild battle where a Life Orb Machop's Karate Chop costs it a
-- tenth of its HP, with the line, through the real battle menu; then, on
-- the same battle, Muscle Band, Choice Band and Expert Belt on the damage,
-- Wise Glasses not on a physical move, the Choice Scarf on the Speed.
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
  me.item = "LIFE_ORB"
  finish()
end
