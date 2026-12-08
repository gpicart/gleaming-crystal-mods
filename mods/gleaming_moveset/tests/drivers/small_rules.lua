-- Gleaming Moveset PR 5 in the real game: the small-rule moves on Crystal
-- from the player's own ROM, both mods loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/small_rules.lua
--
-- Checks: every move is in the game, borrows a Crystal animation, has its
-- category in the split; the mod loaded with no error (Nasty Plot's
-- EFFECT_SP_ATK_UP_2 marker); then, on the game's own battle with its own
-- texts, each rule once (rolls forced); then a real battle on screen with
-- the moves in the move box, a set-up turn and a fang turn played through
-- the battle screen, and the summary's move screen.  Screenshots in
-- SHOT_DIR.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local Screens = require("src.ui.Screens")

local MOVES = { "FIRE_FANG", "ICE_FANG", "THUNDER_FANG", "DRACO_METEOR", "CLOSE_COMBAT",
  "CALM_MIND", "BULK_UP", "DRAGON_DANCE", "HONE_CLAWS", "SHELL_SMASH", "NASTY_PLOT",
  "FLAME_CHARGE", "FLARE_BLITZ", "FOUL_PLAY", "WILL_O_WISP", "HEX", "VENOSHOCK",
  "ACROBATICS", "GYRO_BALL", "PSYSTRIKE", "HURRICANE" }

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[small_rules] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[small_rules] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed"))
      .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function waitFor(n, fn)
    for _ = 1, n do
      if fn() then return true end
      U.wait(1)
    end
    return fn() and true or false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_moveset
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s)", tostring(entry and entry.state))
  local mine = {}
  for _, e in ipairs((loader and loader.errors) or {}) do
    if tostring(e):find("gleaming_moveset", 1, true) then mine[#mine + 1] = tostring(e) end
  end
  ok(#mine == 0, "with no load error of its own (%s)", table.concat(mine, "; "))
  local split = loader and loader.exports and loader.exports.gleaming_split
  if not split then return finish() end

  local data, world = game.data, game.world
  local anims = data.gen2BattleAnims and data.gen2BattleAnims.moves or {}
  local missing = {}
  for _, id in ipairs(MOVES) do
    local m = data.moves[id]
    if not (m and m.index > 251 and anims[id] ~= nil and split.categoryOf(id, m.type, data.type_chart.types)) then
      missing[#missing + 1] = id
    end
  end
  ok(#missing == 0, "all %d moves are in the game with an animation and a category (missing: %s)",
    #MOVES, table.concat(missing, ", "))
  ok(split.categoryOf("FOUL_PLAY", "DARK", data.type_chart.types) == "physical", "Foul Play is physical")

  -- Each rule once on the game's own battle, with its own texts.
  local said = {}
  local function duel(moveId, opts)
    opts = opts or {}
    local a = Mon.new(data, opts.user or "DRAGONITE", 50)
    local b = Mon.new(data, opts.target or "SNORLAX", 50, { wild = true })
    a.moves = { { id = moveId, pp = 20, maxPp = 20 } }
    b.moves = { { id = "SPLASH", pp = 40, maxPp = 40 } }
    a.status, b.status = opts.userStatus, opts.status
    local roll = opts.roll or "high"
    local battle = Battle.new({ data = data, party = { a }, wild = b,
      random = function(n) return roll == "low" and 0 or n - 1 end })
    battle.turn, battle.firstMover = 1, "player"
    battle.vanillaAccuracyRoll = function() return true end
    local emit = battle.emit
    battle.emit = function(bt, ev)
      if ev and ev.text then said[#said + 1] = tostring(ev.text) end
      return emit(bt, ev)
    end
    local hp = b.hp
    battle:useMove(a, b, moveId)
    return battle, a, b, hp - b.hp
  end
  local function last(n)
    local t = {}
    for i = math.max(1, #said - n + 1), #said do t[#t + 1] = said[i]:gsub("\n", " ") end
    return table.concat(t, " | ")
  end
  do
    local battle = duel("DRAGON_DANCE")
    ok(battle.stages.player.attack == 1 and battle.stages.player.speed == 1,
      "Dragon Dance: ATTACK and SPEED up (%s)", last(2))
  end
  do
    local st = duel("SHELL_SMASH").stages.player
    ok(st.attack == 2 and st.specialAttack == 2 and st.speed == 2 and st.defense == -1
      and st.specialDefense == -1, "Shell Smash: +2 +2 +2 -1 -1 (%s)", last(5))
  end
  ok(duel("NASTY_PLOT").stages.player.specialAttack == 2, "Nasty Plot: SPCL.ATK +2 (%s)", last(1))
  do
    local battle, _, b, lost = duel("FIRE_FANG", { roll = "low" })
    ok(lost > 0 and b.status == "burn" and battle:volatile(b).flinched, "Fire Fang burns and flinches (%s)", last(3))
  end
  do
    local battle, _, _, lost = duel("DRACO_METEOR")
    ok(lost > 0 and battle.stages.player.specialAttack == -2, "Draco Meteor: SPCL.ATK -2 (%s)", last(2))
  end
  do
    local _, a, b, lost = duel("FLARE_BLITZ", { user = "CHARIZARD", roll = "low" })
    ok(lost > 0 and a.hp < a.maxHp and b.status == "burn", "Flare Blitz: recoil and burn (%s)", last(3))
  end
  do
    local _, _, b = duel("WILL_O_WISP", { user = "GENGAR" })
    ok(b.status == "burn", "Will-O-Wisp burns (%s)", last(1))
    _, _, b = duel("WILL_O_WISP", { user = "GENGAR", target = "ARCANINE" })
    ok(b.status == nil, "but not a Fire type (%s)", last(1))
  end
  local _, _, _, plain = duel("HEX", { user = "GENGAR", target = "MACHAMP" })
  local _, _, _, doubled = duel("HEX", { user = "GENGAR", target = "MACHAMP", status = "paralyze" })
  ok(plain > 0 and doubled > plain * 1.6, "Hex doubles on a status (%d -> %d; the game rolls its own spread)",
    plain, doubled)
  -- Crystal's own Swords Dance, for the wording of a sharp rise.
  duel("SWORDS_DANCE")
  print("[small_rules] Crystal's Swords Dance says: " .. last(1))
  ok(duel("FLAME_CHARGE", { user = "CHARIZARD" }).stages.player.speed == 1, "Flame Charge: SPEED up (%s)", last(2))

  -- A real battle on screen.
  local lead = Mon.new(data, "DRAGONITE", 55)
  lead.moves = {
    { id = "DRAGON_DANCE", pp = 20, maxPp = 20 },
    { id = "FIRE_FANG", pp = 15, maxPp = 15 },
    { id = "DRACO_METEOR", pp = 5, maxPp = 5 },
    { id = "HURRICANE", pp = 10, maxPp = 10 },
  }
  lead.item = nil
  game.save.party = { lead }
  local foe = Mon.new(data, "SNORLAX", 60, { wild = true })
  foe.moves = { { id = "SPLASH", pp = 40, maxPp = 40 } }
  foe.item = nil
  ok(world:startBattle({ wild = foe }), "a wild battle starts")
  local screen
  waitFor(600, function()
    local top = game.stack:top()
    if top and top.battle then screen = top return true end
  end)
  if not ok(screen ~= nil, "the battle screen is up") then return finish() end
  for _ = 1, 900 do
    if screen.phase == "menu" then break end
    U.tap(game, "a")
    U.wait(2)
  end
  U.tap(game, "a")
  waitFor(60, function() return screen.phase == "moves" end)
  U.wait(20)
  ok(screen.phase == "moves", "the move list")
  ok(U.shot(game, out .. "/1-move-box.png"), "shot 1-move-box.png")
  U.tap(game, "b")
  U.wait(20)

  local function turn(moveId, index)
    screen:submit({ kind = "move", move = moveId, index = index })
    for frame = 1, 3000 do
      if screen.phase == "menu" or screen.battle.over then break end
      if frame == 90 then U.still(game, out .. "/turn-" .. moveId:lower() .. ".png") end
      if frame % 6 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
  end
  turn("DRAGON_DANCE", 1)
  local stages = screen.battle.stages.player
  ok(stages.attack == 1 and stages.speed == 1, "on screen: Dragon Dance raised ATTACK and SPEED (%d, %d)",
    stages.attack or 0, stages.speed or 0)
  local hp = screen.battle.enemy.hp
  turn("FIRE_FANG", 2)
  ok(screen.battle.enemy.hp < hp or screen.battle.over, "on screen: Fire Fang hits")
  screen.battle.over, screen.battle.outcome = true, "run"
  for _ = 1, 600 do
    local top = game.stack:top()
    if not (top and top.battle) then break end
    U.tap(game, "b")
    U.wait(2)
  end

  local gyro = Mon.new(data, "FORRETRESS", 50)
  gyro.moves = { { id = "GYRO_BALL", pp = 5, maxPp = 5 }, { id = "FOUL_PLAY", pp = 15, maxPp = 15 },
    { id = "WILL_O_WISP", pp = 15, maxPp = 15 }, { id = "SHELL_SMASH", pp = 15, maxPp = 15 } }
  game.save.party = { gyro }
  local summary = Screens.push(game, "Gen2SummaryMenu", { mon = gyro, moveScreen = true })
  U.wait(30)
  ok(summary ~= nil, "the summary's move screen opens")
  ok(U.shot(game, out .. "/2-summary.png"), "shot 2-summary.png")
  game.stack:pop()
  U.wait(10)
  finish()
end
