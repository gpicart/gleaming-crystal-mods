-- Gleaming Party PR 4 in the real game: the move screens.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_party/tests/drivers/moves.lua
--
-- A Quilava with four moves learns Flamethrower on the field: the forget
-- list is this mod's (mode learn, the new move as a fifth row) and A there
-- forgets the picked move; the Move Deleter's list (mode deleter); an
-- Ether's move pick (mode pp); a Cyndaquil that grows in battle learns
-- Ember over the battle's own forget list; another mod's reminder list
-- through exports.drawMoveList; SUMMARY CRYSTAL gives Crystal's box back.
-- Shots in SHOT_DIR (moves-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[moves] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[moves] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader.exports.gleaming_party
  if not ok(exports ~= nil and exports.installed(), "the mod is in place") then return finish() end
  local world, data, save = game.world, game.data, game.save
  local function setSummary(value)
    loader.modOptions.gleaming_party = loader.modOptions.gleaming_party or {}
    loader.modOptions.gleaming_party.summary = value
  end
  local function mk(sp, lv, moves)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    if moves then
      m.moves = {}
      for i, id in ipairs(moves) do
        m.moves[i] = { id = id, pp = data.moves[id].pp, maxPp = data.moves[id].pp }
      end
    end
    return m
  end
  local lead = mk("QUILAVA", 20, { "TACKLE", "LEER", "SMOKESCREEN", "QUICK_ATTACK" })
  save.party = { lead, mk("PIKACHU", 15) }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local n = 0
  local function shoot(name)
    n = n + 1
    U.wait(3)
    local before = exports.movesDrawn()
    U.wait(20)
    local drawn = exports.movesDrawn() - before
    U.shot(game, ("%s/moves-%d-%s.png"):format(out, n, name))
    return drawn
  end
  local function topIsList()
    local top = game.stack:top()
    return top and top.list ~= nil and top.row ~= nil and top
  end
  -- Taps A until a move list is on top (the questions before it say YES).
  local function untilList(limit)
    for _ = 1, limit or 40 do
      local top = topIsList()
      if top then return top end
      U.tap(game, "a")
      U.wait(20)
    end
    return topIsList()
  end

  -- The field: Flamethrower over four moves.
  local learned
  game:learnMoveOn(lead, "FLAMETHROWER", function(done) learned = done end)
  local list = untilList()
  if ok(list and list.gleamingMode == "learn", "learning: the forget list (%s)",
      tostring(list and list.gleamingMode)) then
    U.tap(game, "down")
    U.wait(10)
    ok(shoot("learn") > 0, "learning: drawn by this mod")
    local view = exports.movesLast()
    ok(view.newMove and view.newMove.id == "FLAMETHROWER", "the new move as a fifth row")
    ok(view.cursor == 2 and view.moves[2].id == "LEER", "the cursor on the second move")
    U.tap(game, "a")
    for _ = 1, 30 do
      if learned ~= nil then break end
      U.tap(game, "a")
      U.wait(20)
    end
    ok(learned == true and lead.moves[2].id == "FLAMETHROWER", "A: Leer forgotten, Flamethrower learned")
  end
  U.wait(30)

  -- The Move Deleter's list.
  local chosen = false
  world:chooseMoveToDelete(lead, function(index) chosen = index end)
  U.wait(20)
  list = topIsList()
  ok(list and list.gleamingMode == "deleter", "the Move Deleter's list")
  ok(shoot("deleter") > 0, "the Move Deleter: drawn by this mod")
  U.tap(game, "b")
  U.wait(20)
  ok(chosen == nil, "B: nothing deleted")

  -- An Ether's pick.
  local picked
  Screens.push(game, "Gen2MoveDeleter", { mon = lead, moves = data.moves,
    onChoose = function(i) picked = i game.stack:pop() end, onCancel = function() game.stack:pop() end })
  U.wait(20)
  list = topIsList()
  ok(list and list.gleamingMode == "pp", "an Ether's list")
  ok(shoot("pp") > 0, "the Ether's list: drawn by this mod")
  U.tap(game, "a")
  U.wait(20)
  ok(picked == 1, "A: the first move")

  -- Another mod's reminder list.
  local before = exports.movesDrawn()
  local spec = { mode = "reminder", mon = lead, moves = { "EMBER", "LEER", "TACKLE", "SMOKESCREEN", "QUICK_ATTACK",
    "FLAME_WHEEL", "SWIFT" }, cursor = 3, offset = 1 }
  local reminder = { isOpaque = true, update = function() end, draw = function() exports.drawMoveList(spec) end }
  game.stack:push(reminder)
  U.wait(20)
  ok(exports.movesDrawn() > before and exports.movesLast().mode == "reminder", "a reminder list drawn for another mod")
  shoot("reminder")
  game.stack:pop()
  U.wait(10)

  -- SUMMARY CRYSTAL: Crystal's box.
  setSummary("crystal")
  Screens.push(game, "Gen2MoveDeleter", { mon = lead, moves = data.moves,
    onChoose = function() game.stack:pop() end, onCancel = function() game.stack:pop() end })
  U.wait(10)
  ok(shoot("crystal") == 0, "CRYSTAL: Crystal's box")
  U.tap(game, "b")
  U.wait(10)
  setSummary("gleaming")

  -- In battle: a Cyndaquil one point short of its next new move's level
  -- (Crystal's Ember at 12, or Gleaming Moveset's list) learns it.
  local known = { "TACKLE", "LEER", "SMOKESCREEN", "QUICK_ATTACK" }
  local isKnown = {}
  for _, id in ipairs(known) do isKnown[id] = true end
  local at = 12
  for _, entry in ipairs(data.pokemon.CYNDAQUIL.levelMoves or {}) do
    if entry.level > 5 and not isKnown[entry.move] then at = entry.level break end
  end
  local cynda = mk("CYNDAQUIL", at - 1, known)
  local growth = Mon.growthFor(data, data.pokemon.CYNDAQUIL.growthRate)
  cynda.experience = Mon.experienceForLevel(growth, at) - 1
  save.party = { cynda }
  local foe = Mon.new(data, "RATTATA", 5, { wild = true })
  foe.hp = 1
  ok(world:startBattle({ wild = foe }), "a wild battle starts")
  local screen
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then screen = top break end
  end
  if ok(screen ~= nil, "the battle opened") then
    for _ = 1, 600 do
      if screen.phase == "menu" then break end
      U.tap(game, "a")
      U.wait(2)
    end
    screen:submit({ kind = "move", move = "TACKLE", index = 1 })
    local seen = false
    for frame = 1, 8000 do
      if game.stack:top() ~= screen then break end
      if screen.phase == "choose-forget" then
        seen = true
        U.wait(20)
        ok(shoot("battle") > 0 and exports.movesLast().newMove ~= nil, "in battle: the forget list by this mod")
        U.tap(game, "a")
        U.wait(10)
        break
      end
      if frame % 8 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    ok(seen, "in battle: the forget list came up")
    for _ = 1, 3000 do
      if game.stack:top() ~= screen then break end
      U.tap(game, "a")
      U.wait(4)
    end
  end
  finish()
end
