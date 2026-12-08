-- Gleaming Moveset in the real game (plan, PR 1): Crystal from the player's
-- own ROM, both mods loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/moveset.lua
--
-- Checks: Wave Crash is in the game with a script index above 251, borrows
-- Waterfall's animation and is physical for the split; MOVESETS GLEAMING
-- teaches it to Feraligatr at 54 and CRYSTAL takes it away, with no
-- restart; a wild battle where it hits, with a quarter back, and its
-- animation plays; a save carrying it reads back the same.  Then the same
-- save without the mod (the game's data with no Wave Crash, which is what
-- a boot without it has): the save still loads, the summary and the battle
-- open, and the move cannot be used.  Screenshots in SHOT_DIR.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Save = require("src.core.gen2.Save")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[moveset] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[moveset] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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
  local exports = loader and loader.exports and loader.exports.gleaming_moveset
  local split = loader and loader.exports and loader.exports.gleaming_split
  if not (exports and split) then return finish() end

  local data, world = game.data, game.world
  local wave = data.moves.WAVE_CRASH
  ok(wave and wave.index > 251, "Wave Crash is a move of the game, index %s", tostring(wave and wave.index))
  ok(wave and wave.type == "WATER" and wave.power == 120 and wave.effect == "EFFECT_RECOIL_HIT",
    "Water, 120, recoil")
  local anims = data.gen2BattleAnims and data.gen2BattleAnims.moves
  ok(anims and anims.WAVE_CRASH ~= nil and anims.WAVE_CRASH == anims.WATERFALL,
    "it plays Waterfall's animation (%s)", tostring(anims and anims.WAVE_CRASH))
  ok(split.categoryOf("WAVE_CRASH", "WATER", data.type_chart.types) == "physical", "the split has it physical")

  -- MOVESETS.
  local function learnsAt(species, moveId)
    for _, row in ipairs(data.pokemon[species].levelMoves) do
      if row.move == moveId then return row.level end
    end
  end
  ok(exports.mode() == "GLEAMING", "MOVESETS is GLEAMING")
  ok(learnsAt("FERALIGATR", "WAVE_CRASH") == 54, "Feraligatr learns Wave Crash at 54")
  local fresh = Mon.new(data, "FERALIGATR", 60)
  local knows = false
  for _, m in ipairs(fresh.moves) do knows = knows or m.id == "WAVE_CRASH" end
  ok(knows, "a level 60 Feraligatr made by the game knows it")
  local function setMovesets(value)
    loader.modOptions.gleaming_moveset = loader.modOptions.gleaming_moveset or {}
    loader.modOptions.gleaming_moveset.movesets = value
    loader.events:emit("mod.options_changed", { mod = "gleaming_moveset", key = "movesets", value = value })
  end
  loader.modOptions = loader.modOptions or {}
  setMovesets("CRYSTAL")
  ok(learnsAt("FERALIGATR", "WAVE_CRASH") == nil and learnsAt("FERALIGATR", "HYDRO_PUMP") == 58,
    "CRYSTAL: Crystal's own list, no restart")
  setMovesets("GLEAMING")
  ok(learnsAt("FERALIGATR", "WAVE_CRASH") == 54, "GLEAMING again")

  -- A battle.
  local lead = Mon.new(data, "FERALIGATR", 54)
  lead.moves = {
    { id = "WAVE_CRASH", pp = 10, maxPp = 10 },
    { id = "HYDRO_PUMP", pp = 5, maxPp = 5 },
    { id = "SLASH", pp = 20, maxPp = 20 },
    { id = "SCREECH", pp = 40, maxPp = 40 },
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
  ok(screen.phase == "menu", "the battle menu")

  U.tap(game, "a")
  waitFor(60, function() return screen.phase == "moves" end)
  U.wait(20)
  ok(screen.phase == "moves" and screen.moveIndex == 1, "the move list, cursor on Wave Crash")
  ok(U.shot(game, out .. "/1-move-box.png"), "shot 1-move-box.png")
  U.tap(game, "b")
  U.wait(20)

  ok(screen:animForMove("WAVE_CRASH", "player", 0), "the animation starts")
  local runner, frames = screen.anim, 0
  while runner and screen.anim == runner and frames < 1500 do
    U.wait(1)
    frames = frames + 1
    if frames == 24 then U.still(game, out .. "/2-animation.png") end
  end
  screen.pendingAfterAnim = nil
  waitFor(600, function() return screen.anim == nil end)
  ok(frames > 10 and frames < 1500, "and plays to its end (%d frames)", frames)

  local user, target = screen.battle.player, screen.battle.enemy
  local dealt, taken = 0, 0
  for _ = 1, 3 do -- Crystal's 100% still misses 1 in 256
    local userHp, foeHp = user.hp, target.hp
    screen:submit({ kind = "move", move = "WAVE_CRASH", index = 1 })
    for frame = 1, 3000 do
      if screen.phase == "menu" or screen.battle.over then break end
      if frame % 6 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    dealt, taken = foeHp - target.hp, userHp - user.hp
    if dealt > 0 or screen.battle.over then break end
  end
  print(("[moveset] the turn: the foe lost %d HP, the user %d"):format(dealt, taken))
  ok(dealt > 0, "Wave Crash hits")
  ok(taken == math.max(1, math.floor(dealt / 4)), "the user takes a quarter back (%d of %d)", taken, dealt)
  ok(lead.moves[1].pp < 10, "and spends PP (%d left)", lead.moves[1].pp)
  -- Leave the battle.
  screen.battle.over, screen.battle.outcome = true, "run"
  for _ = 1, 600 do
    local top = game.stack:top()
    if not (top and top.battle) then break end
    U.tap(game, "b")
    U.wait(2)
  end

  -- The summary's move screen, with the description.
  local summary = Screens.push(game, "Gen2SummaryMenu", { mon = lead, moveScreen = true })
  U.wait(30)
  ok(summary ~= nil, "the summary's move screen opens")
  ok(U.shot(game, out .. "/3-summary.png"), "shot 3-summary.png")
  game.stack:pop()
  U.wait(10)

  -- The save, with the mod.
  local saved, err = Save.save(game.save)
  ok(saved, "the game saves (%s)", tostring(err))
  local back = Save.load(game.save.version, data)
  ok(back and back.party[1].moves[1].id == "WAVE_CRASH", "and loads back with Wave Crash (%s)",
    tostring(back and back.party[1].moves[1].id))

  -- The same save without the mod: the game's data has no Wave Crash.
  data.moves.WAVE_CRASH = nil
  anims.WAVE_CRASH = nil
  local plain = Save.load(game.save.version, data)
  ok(plain and plain.party[1].moves[1].id == "WAVE_CRASH",
    "without the mod the save still loads, the move id untouched")
  if not plain then return finish() end
  game.save.party = plain.party
  local mon = plain.party[1]
  local s2 = Screens.push(game, "Gen2SummaryMenu", { mon = mon, moveScreen = true })
  U.wait(30)
  ok(s2 ~= nil, "without the mod the summary's move screen opens")
  ok(U.shot(game, out .. "/4-summary-without-mod.png"), "shot 4-summary-without-mod.png")
  game.stack:pop()
  U.wait(10)

  local foe2 = Mon.new(data, "SNORLAX", 60, { wild = true })
  foe2.moves = { { id = "SPLASH", pp = 40, maxPp = 40 } }
  ok(world:startBattle({ wild = foe2 }), "without the mod a battle starts")
  screen = nil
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
  ok(screen.phase == "moves", "without the mod the move list opens")
  ok(U.shot(game, out .. "/5-move-box-without-mod.png"), "shot 5-move-box-without-mod.png")
  local foeHp = screen.battle.enemy.hp
  local said = {}
  local emit = screen.battle.emit
  screen.battle.emit = function(b, ev)
    if ev and ev.text then said[#said + 1] = tostring(ev.text) end
    return emit(b, ev)
  end
  screen.battle:useMove(screen.battle.player, screen.battle.enemy, "WAVE_CRASH")
  screen.battle.emit = emit
  ok(screen.battle.enemy.hp == foeHp, "without the mod the move does nothing (%s)", table.concat(said, " | "))
  finish()
end
