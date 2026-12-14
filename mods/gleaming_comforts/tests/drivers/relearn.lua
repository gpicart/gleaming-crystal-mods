-- Gleaming Comforts' RELEARN in the real game, from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/relearn.lua
--
-- Checks:
--   * a Pokemon's menu reads STATS, SWITCH, MOVE, RELEARN, ITEM, CANCEL;
--     an Egg's has no RELEARN; with the row OFF, Crystal's menu;
--   * RELEARN opens Crystal's move screen with the moves the game's own list
--     (data.pokemon[...].levelMoves, Gleaming Moveset's when installed)
--     gives at or below the level, minus the ones it knows;
--   * down scrolls past the fourth row, A teaches the move (three moves
--     known: learned outright) and the party list is back;
--   * with nothing to relearn: Crystal's wrong sound and a line, no screen;
--   * B on the list goes back to the party list.
-- Screenshots in SHOT_DIR (relearn-1-menu.png ... relearn-5-none.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[relearn] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[relearn] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  -- Gleaming Unlocks, installed beside it on the three games, keeps
  -- RELEARN (the MOVE JOURNAL) back until its key: INFO ALL opens it.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_unlocks = loader.modOptions.gleaming_unlocks or {}
  loader.modOptions.gleaming_unlocks.info = "all"
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_comforts
  local Relearn = exports.Relearn
  local function setOption(key, value)
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end
  local party = os.getenv("RELEARN_PARTY")
  if party then
    loader.modOptions.gleaming_party = loader.modOptions.gleaming_party or {}
    loader.modOptions.gleaming_party.party = party
  end

  local dvs = { attack = 15, defense = 15, speed = 15, special = 15 }
  local function mk(species, level)
    local m = Mon.new(data, species, level, { dvs = dvs })
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  -- A Typhlosion 60 that knows only three of its moves, a Pidgey 2 that knows
  -- all it has, and an Egg.
  local quilava = mk("TYPHLOSION", 60)
  quilava.moves = { { id = "TACKLE", pp = 35 }, { id = "LEER", pp = 30 }, { id = "SMOKESCREEN", pp = 20 } }
  for _, m in ipairs(quilava.moves) do m.pp = Mon.maxPpOf(m, data) end
  local pidgey = mk("PIDGEY", 2)
  local egg = mk("TOGEPI", 5)
  egg.isEgg = true
  save.party = { quilava, pidgey, egg }
  local want = Relearn.movesFor(data, quilava)
  ok(#want > 4, "Typhlosion 60 has %d moves to relearn (%s)", #want, table.concat(want, ", "))
  ok(#Relearn.movesFor(data, pidgey) == 0, "Pidgey 2 has none")
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local function close()
    for _ = 1, 6 do
      if game.stack:top() == game.overworld then return end
      U.tap(game, "b")
      U.wait(30)
    end
  end
  local function openParty()
    U.tap(game, "start")
    U.wait(30)
    U.tap(game, "a")
    U.wait(60)
    return game.stack:top()
  end
  local function ids(items)
    local out_ = {}
    for i, row in ipairs(items or {}) do out_[i] = tostring(row.id) end
    return table.concat(out_, " ")
  end
  local function openMenu(list, slot)
    list.index = slot
    U.tap(game, "a")
    U.wait(20)
    return list.submenu
  end
  local function pick(list, id)
    for i, row in ipairs(list.submenu.items) do
      if row.id == id then list.submenu.index = i end
    end
    U.tap(game, "a")
    U.wait(30)
  end

  local list = openParty()
  if not ok(list and list.party ~= nil, "START > POKEMON opens the party list") then return finish() end
  local sub = openMenu(list, 1)
  ok(sub and ids(sub.items) == "STATS SWITCH MOVE RELEARN ITEM CANCEL", "Typhlosion's menu: %s",
    sub and ids(sub.items) or "none")
  U.wait(10)
  U.still(game, out .. "/relearn-1-menu.png")
  pick(list, "RELEARN")
  local screen = game.stack:top()
  if not ok(screen and screen.screenId == "GleamingComfortsRelearn", "RELEARN opens the list (%s)",
      tostring(screen and screen.screenId)) then return finish() end
  local rows = screen:moveList()
  ok(#rows == 4 and rows[1].id == want[1] and rows[4].id == want[4], "the first four rows: %s %s %s %s",
    tostring(rows[1] and rows[1].id), tostring(rows[2] and rows[2].id), tostring(rows[3] and rows[3].id),
    tostring(rows[4] and rows[4].id))
  ok(rows[1].pp == Mon.maxPpOf({ id = want[1] }, data), "each at its full PP (%d)", rows[1].pp or -1)
  U.wait(10)
  U.still(game, out .. "/relearn-2-list.png")
  -- Rows in view: Crystal's four, or Gleaming Party's five with SUMMARY
  -- GLEAMING.
  local gp = game.mods and game.mods.exports and game.mods.exports.gleaming_party
  local shown = 4
  if gp and gp.movesScreenOn and gp.movesScreenOn() then
    shown = type(gp.movesRows) == "function" and gp.movesRows() or gp.movesRows or 4
  end
  for _ = 1, shown do U.tap(game, "down") U.wait(8) end
  ok(screen.cursor == shown + 1 and screen.offset == 1, "down past row %d scrolls (cursor %d, offset %d)",
    shown, screen.cursor, screen.offset)
  U.wait(10)
  U.still(game, out .. "/relearn-3-scrolled.png")
  local chosen = want[shown + 1]
  U.tap(game, "a")
  U.wait(30)
  for _ = 1, 20 do
    if game.stack:top() == list then break end
    U.tap(game, "a")
    U.wait(20)
  end
  local knows = false
  for _, m in ipairs(quilava.moves) do if m.id == chosen then knows = true end end
  ok(knows and #quilava.moves == 4, "A taught %s (now %d moves)", tostring(chosen), #quilava.moves)
  ok(game.stack:top() == list, "back on the party list")
  U.still(game, out .. "/relearn-4-learned.png")

  -- B on the list goes back to the party list.
  openMenu(list, 1)
  pick(list, "RELEARN")
  ok(game.stack:top().screenId == "GleamingComfortsRelearn", "the list again, %d moves left",
    #Relearn.movesFor(data, quilava))
  U.tap(game, "b")
  U.wait(20)
  ok(game.stack:top() == list, "B goes back to the party list")

  -- Nothing to relearn.
  openMenu(list, 2)
  pick(list, "RELEARN")
  U.wait(30)
  local top = game.stack:top()
  ok(top ~= list and top.screenId ~= "GleamingComfortsRelearn", "Pidgey: a line, no list (%s)",
    tostring(top and (top.screenId or "text")))
  U.still(game, out .. "/relearn-5-none.png")
  for _ = 1, 6 do
    if game.stack:top() == list then break end
    U.tap(game, "a")
    U.wait(20)
  end

  -- The Egg, and the row OFF.
  sub = openMenu(list, 3)
  ok(sub and not ids(sub.items):find("RELEARN"), "the Egg's menu: %s", sub and ids(sub.items) or "none")
  U.tap(game, "b")
  U.wait(20)
  setOption("relearn", false)
  sub = openMenu(list, 1)
  ok(sub and ids(sub.items) == "STATS SWITCH MOVE ITEM CANCEL", "RELEARN off: %s", sub and ids(sub.items) or "none")
  setOption("relearn", true)
  close()
  finish()
end
