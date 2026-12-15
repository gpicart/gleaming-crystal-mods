-- Gleaming AI, ai-gaps PR 2 in the real game: wild Pokemon that think.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ai gleaming_daily" \
--     tools/driver.sh mods/gleaming_ai/tests/drivers/wild.lua
--
-- Checks:
--   * Lugia, met through Crystal's own script in the Whirl Islands (Silver
--     Wing in the bag, A on it: `loadwildmon LUGIA, 60`), is a "static"
--     and plays at SHARP when the TRAINER AI says SHARP; its moves are
--     logged turn by turn (wild-lugia.png);
--   * the same species from the grass roll (no script) stays Crystal's;
--   * an alpha built the way Gleaming Daily marks it (a Golem with
--     Explosion, Self-Destruct and Whirlwind at a quarter of its HP) on
--     IMPROVED never picks those three over eight turns, while the same
--     Golem unmarked does (wild-alpha.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  os.execute(("mkdir -p %q"):format(out))
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[ai-wild] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[ai-wild] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local ai = loader and loader.exports and loader.exports.gleaming_ai
  if not ok(ai ~= nil and ai.wildKind ~= nil, "gleaming_ai is loaded with wildKind") then return finish() end
  local world, data, save = game.world, game.data, game.save
  local function setAi(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_ai = loader.modOptions.gleaming_ai or {}
    loader.modOptions.gleaming_ai.trainerAi = value
  end
  local function lead(moves)
    local mon = Mon.new(data, "TYPHLOSION", 90, {})
    Mon.stampOT(save, mon)
    mon.moves = {}
    for _, id in ipairs(moves) do mon.moves[#mon.moves + 1] = { id = id, pp = 40, maxPp = 40 } end
    mon.hp = mon.maxHp
    return mon
  end

  -- The enemy's choices of every battle, read where the engine asks.
  local Battle = require("src.battle.gen2.Battle")
  local picked = {}
  local enemyMove = Battle.enemyMove
  Battle.enemyMove = function(self, ...)
    local id = enemyMove(self, ...)
    picked[#picked + 1] = tostring(id)
    return id
  end

  local function battleScreen()
    local top = game.stack:top()
    return top and top.battle and top or nil
  end
  -- Plays `turns` turns with the player's first move, then runs.
  local function play(screen, turns, shot)
    local done = 0
    for _ = 1, 6000 do
      local top = game.stack:top()
      if not (top and top.battle) then break end
      if top.phase == "menu" and top.submit then
        if done == 1 and shot then U.still(game, shot) end
        if done >= turns or top.battle.over then
          pcall(top.submit, top, { kind = "run" })
        else
          done = done + 1
          pcall(top.submit, top, { kind = "move", move = top.battle.player.moves[1].id })
        end
      end
      U.tap(game, "a")
      U.wait(2)
    end
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.tap(game, "b")
      U.wait(2)
    end
    U.wait(30)
    return done
  end
  local function count(list, set)
    local n = 0
    for _, id in ipairs(list) do if set[id] then n = n + 1 end end
    return n
  end

  -- ------------------------------------------------------------ Lugia
  setAi("sharp")
  save.party = { lead({ "LEER", "SMOKESCREEN" }) }
  save.inventory = save.inventory or {}
  save.inventory.SILVER_WING = 1
  pcall(world.addItem, world, "SILVER_WING", 1)
  world:warpToMapId("WHIRL_ISLAND_LUGIA_CHAMBER", 9, 7, "up")
  U.wait(120)
  local lugia
  for _, n in ipairs(world.npcs or {}) do
    if n.def and tostring(n.def.sprite or ""):find("LUGIA") then lugia = n end
    if n.def and n.def.scriptKey and not lugia then lugia = n end
  end
  ok(lugia ~= nil, "Lugia stands in its chamber (%s)", lugia and (lugia.cellX .. "," .. lugia.cellY) or "missing")
  local screen
  for _ = 1, 8 do
    if lugia and world.player then
      local pl = world.player
      pl.cellX, pl.cellY = lugia.cellX, lugia.cellY + 1
      pl.px, pl.py, pl.facing = pl.cellX * 16, pl.cellY * 16, "up"
    end
    U.tap(game, "a")
    U.wait(30)
    for _ = 1, 600 do
      screen = battleScreen()
      if screen then break end
      U.tap(game, "a")
      U.wait(3)
    end
    if screen then break end
  end
  if ok(screen ~= nil, "A on Lugia starts Crystal's battle") then
    local b = screen.battle
    ok(b.wild and b.enemy and b.enemy.species == "LUGIA", "a wild LUGIA Lv%s", tostring(b.enemy and b.enemy.level))
    ok(ai.wildKind(b) == "static", "it is a static (%s)", tostring(ai.wildKind(b)))
    ok(ai.level(b) == "sharp", "played at SHARP (%s)", tostring(ai.level(b)))
    local known = {}
    for _, m in ipairs(b.enemy.moves or {}) do known[#known + 1] = m.id end
    picked = {}
    local turns = play(screen, 6, out .. "/wild-lugia.png")
    print(("[ai-wild] Lugia knows %s; picked over %d turns: %s"):format(table.concat(known, " "), turns,
      table.concat(picked, " ")))
    ok(#picked >= 3, "it chose %d moves", #picked)
  end

  -- ------------------------------------------------------------ grass Lugia
  local plain = Mon.new(data, "LUGIA", 60, { wild = true })
  world:startBattle({ wild = plain })
  U.wait(30)
  local s2
  for _ = 1, 300 do s2 = battleScreen() if s2 then break end U.wait(2) end
  if ok(s2 ~= nil, "a Lugia from no script starts a battle") then
    ok(ai.wildKind(s2.battle) == nil and ai.level(s2.battle) == "crystal", "and stays Crystal's (%s, %s)",
      tostring(ai.wildKind(s2.battle)), tostring(ai.level(s2.battle)))
    play(s2, 0)
  end

  -- ------------------------------------------------------------ the alpha
  local LOUD = { EXPLOSION = true, SELFDESTRUCT = true, WHIRLWIND = true }
  local function golem(alpha)
    local mon = Mon.new(data, "GOLEM", 40, { wild = true })
    mon.moves = {}
    for _, id in ipairs({ "EXPLOSION", "SELFDESTRUCT", "WHIRLWIND", "ROCK_THROW" }) do
      mon.moves[#mon.moves + 1] = { id = id, pp = 30, maxPp = 30 }
    end
    mon.hp = math.max(1, math.floor(mon.maxHp / 4))
    if alpha then mon.gleamingDailyAlpha = true end
    return mon
  end
  setAi("improved")
  save.party = { lead({ "LEER" }), lead({ "LEER" }) }
  world:warpToMapId("ROUTE_29", 10, 8, "down")
  U.wait(120)
  local totals = { alpha = { n = 0, loud = 0 }, plain = { n = 0, loud = 0 } }
  for round = 1, 4 do
    for _, kind in ipairs({ "alpha", "plain" }) do
      for _, m in ipairs(save.party) do m.hp = m.maxHp end
      world:startBattle({ wild = golem(kind == "alpha") })
      local s
      for _ = 1, 300 do s = battleScreen() if s then break end U.wait(2) end
      if s then
        if kind == "alpha" and round == 1 then
          ok(ai.wildKind(s.battle) == "alpha" and ai.level(s.battle) == "improved",
            "the marked Golem is the alpha at IMPROVED (%s, %s)", tostring(ai.wildKind(s.battle)),
            tostring(ai.level(s.battle)))
        end
        picked = {}
        play(s, 8, (kind == "alpha" and round == 1) and (out .. "/wild-alpha.png") or nil)
        totals[kind].n = totals[kind].n + #picked
        totals[kind].loud = totals[kind].loud + count(picked, LOUD)
        print(("[ai-wild] %s Golem round %d: %s"):format(kind, round, table.concat(picked, " ")))
      end
    end
  end
  ok(totals.alpha.n >= 8 and totals.alpha.loud == 0, "the alpha never used Explosion, Self-Destruct or Whirlwind (%d of %d)",
    totals.alpha.loud, totals.alpha.n)
  ok(totals.plain.loud > 0, "the plain Golem did (%d of %d)", totals.plain.loud, totals.plain.n)
  finish()
end
