-- Gleaming Moveset PR 2 in the real game: Gleaming Crystal's own sixteen
-- data-only moves, on Crystal from the player's own ROM, both mods loaded by
-- gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/moves_pr2.lua
--
-- Checks, against the imported data: every move is in the game above 251,
-- stands on an effect the registry knows and borrows a Crystal animation;
-- no Crystal move uses EFFECT_SP_ATK_DOWN_HIT (why src/Rules.lua registers
-- it); Leaf Blade and Psycho Cut are in Crystal's high critical table.
-- Then a wild battle where each of the sixteen is chosen from the menu,
-- plays its animation and hits; Phantom Force says its own line, is gone a
-- turn and strikes the next; Struggle Bug and Snarl lower Sp. Atk.
-- Screenshots in SHOT_DIR: the move box, the summary's move screen, and a
-- frame of each borrowed animation.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")

local IDS = {
  "LIQUIDATION", "LAVA_PLUME", "MUD_SHOT", "POISON_FANG", "DISCHARGE",
  "LEAF_BLADE", "SHADOW_SNEAK", "DUAL_CHOP", "STRUGGLE_BUG", "SIGNAL_BEAM",
  "SNARL", "MIRROR_SHOT", "PSYCHO_CUT", "VACUUM_WAVE", "TRIPLE_AXEL",
  "PHANTOM_FORCE",
}

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[pr2] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[pr2] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.failure and (": " .. tostring(entry.failure)) or "")
  local split = loader and loader.exports and loader.exports.gleaming_split
  local exports = loader and loader.exports and loader.exports.gleaming_moveset
  if not (split and exports) then return finish() end

  local data, world = game.data, game.world
  local anims = data.gen2BattleAnims and data.gen2BattleAnims.moves or {}
  local Moves = exports.Moves
  for _, id in ipairs(IDS) do
    local m, src = data.moves[id], Moves.LIST[id]
    ok(m and m.index > 251 and m.power == src.power and m.effect == src.effect,
      "%s is in the game (index %s, %s, %s)", id, tostring(m and m.index), tostring(m and m.power),
      tostring(m and m.effect))
    ok(loader.content.move_effects:get(src.effect) ~= nil, "%s: the registry knows %s", id, src.effect)
    ok(anims[id] ~= nil and anims[id] == anims[src.borrowAnim], "%s plays %s's animation", id, src.borrowAnim)
    ok(split.categoryOf(id, m and m.type, data.type_chart.types) == src.category, "%s is %s for the split",
      id, src.category)
  end
  local users = {}
  for id, m in pairs(data.moves) do
    if type(m) == "table" and m.effect == "EFFECT_SP_ATK_DOWN_HIT" and not Moves.LIST[id] then
      users[#users + 1] = id
    end
  end
  ok(#users == 0, "no Crystal move uses EFFECT_SP_ATK_DOWN_HIT (%s)", table.concat(users, ","))
  local rules = data.type_chart.battleRules
  ok(rules.moveScripts.EFFECT_SP_ATK_DOWN_HIT ~= nil, "Crystal has a script for it (%d commands)",
    #(rules.moveScripts.EFFECT_SP_ATK_DOWN_HIT or {}))
  ok(rules.highCriticalMoves.LEAF_BLADE and rules.highCriticalMoves.PSYCHO_CUT
    and rules.highCriticalMoves.SLASH, "Leaf Blade and Psycho Cut are high critical, as Slash")
  ok(not rules.highCriticalMoves.LIQUIDATION, "Liquidation is not")

  -- A battle: Mew against a Mew that only splashes.
  local lead = Mon.new(data, "MEW", 60)
  local function teach(a, b, c, d)
    lead.moves = {}
    for i, id in ipairs({ a, b, c, d }) do
      lead.moves[i] = { id = id, pp = data.moves[id].pp, maxPp = data.moves[id].pp }
    end
  end
  teach("LEAF_BLADE", "PSYCHO_CUT", "PHANTOM_FORCE", "SNARL")
  lead.item = nil
  game.save.party = { lead }
  local foe = Mon.new(data, "MEW", 70, { wild = true })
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
  ok(screen.phase == "menu", "the battle menu")
  U.tap(game, "a")
  waitFor(60, function() return screen.phase == "moves" end)
  U.wait(20)
  ok(screen.phase == "moves", "the move list")
  ok(U.shot(game, out .. "/1-move-box.png"), "shot 1-move-box.png")
  U.tap(game, "b")
  U.wait(20)

  local said = {}
  local battle = screen.battle
  local emit = battle.emit
  battle.emit = function(b, ev)
    if type(ev) == "table" and ev.text then said[#said + 1] = tostring(ev.text) end
    return emit(b, ev)
  end
  local user, target = battle.player, battle.enemy
  local sawVanished = false
  local function turn(id)
    screen:submit({ kind = "move", move = id, index = 1 })
    for frame = 1, 4000 do
      sawVanished = sawVanished or battle:volatile(user).vanished == true
      if screen.phase == "menu" or battle.over then break end
      if frame % 6 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
  end

  for n, id in ipairs(IDS) do
    teach(id, "LEAF_BLADE", "PSYCHO_CUT", "SNARL")
    user.moves = lead.moves
    -- One frame of the borrowed animation.
    if screen:animForMove(id, "player", 0) then
      local runner, frames = screen.anim, 0
      while runner and screen.anim == runner and frames < 1500 do
        U.wait(1)
        frames = frames + 1
        if frames == 24 then U.still(game, ("%s/anim-%02d-%s.png"):format(out, n, id:lower())) end
      end
      screen.pendingAfterAnim = nil
      waitFor(600, function() return screen.anim == nil end)
      ok(frames > 4 and frames < 1500, "%s: the animation plays to its end (%d frames)", id, frames)
    else
      ok(false, "%s: the animation starts", id)
    end
    target.hp = target.maxHp
    battle.stages[battle:sideOf(target)].specialAttack = 0
    said = {}
    local dealt = 0
    for _ = 1, 4 do -- the accuracy roll can miss (Mirror Shot is 85)
      local before = target.hp
      turn(id)
      if id == "PHANTOM_FORCE" then
        -- The second turn runs by itself, with no menu between.
        local line = table.concat(said, " | ")
        ok(line:find("vanished at once!", 1, true) ~= nil and not line:find("flew", 1, true),
          "Phantom Force: its own line on turn one (%s)", (line:gsub("\n", " ")))
        ok(sawVanished, "Phantom Force: the user is gone between the turns")
        ok(battle:volatile(user).vanished == nil, "and back after the strike")
      end
      dealt = before - target.hp
      if dealt > 0 or battle.over then break end
    end
    ok(dealt > 0, "%s hits from the menu (%d HP)", id, dealt)
    if id == "STRUGGLE_BUG" or id == "SNARL" then
      ok(battle.stages[battle:sideOf(target)].specialAttack == -1, "%s lowers Sp. Atk (%s)", id,
        tostring(battle.stages[battle:sideOf(target)].specialAttack))
    end
    if battle.over then break end
  end
  battle.emit = emit
  battle.over, battle.outcome = true, "run"
  for _ = 1, 600 do
    local top = game.stack:top()
    if not (top and top.battle) then break end
    U.tap(game, "b")
    U.wait(2)
  end

  -- The summary's move screen, with descriptions.
  teach("PHANTOM_FORCE", "STRUGGLE_BUG", "LEAF_BLADE", "MIRROR_SHOT")
  local summary = Screens.push(game, "Gen2SummaryMenu", { mon = lead, moveScreen = true })
  U.wait(30)
  ok(summary ~= nil, "the summary's move screen opens")
  ok(U.shot(game, out .. "/2-summary.png"), "shot 2-summary.png")
  game.stack:pop()
  U.wait(10)
  finish()
end
