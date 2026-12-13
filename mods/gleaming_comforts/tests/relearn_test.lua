-- Gleaming Comforts' RELEARN: which moves, where the row goes, the list's
-- cursor.  The real game (the move screen, LearnMove) is the driver's
-- (tests/drivers/relearn.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Relearn = require("mods.gleaming_comforts.src.Relearn")
local RelearnScreen = require("mods.gleaming_comforts.src.RelearnScreen")

-- ---------------------------------------------------------- which moves

do
  -- A made-up list in the shape of data.pokemon[...].levelMoves.
  local def = { levelMoves = {
    { level = 1, move = "TACKLE" }, { level = 1, move = "LEER" }, { level = 6, move = "SMOKESCREEN" },
    { level = 12, move = "EMBER" }, { level = 21, move = "QUICK_ATTACK" }, { level = 21, move = "EMBER" },
    { level = 31, move = "FLAME_WHEEL" }, { level = 42, move = "SWIFT" },
  } }
  local function list(level, known) return table.concat(Relearn.forgotten(def, level, known), " ") end
  T.eq(list(30, { { id = "TACKLE" }, { id = "LEER" } }), "SMOKESCREEN EMBER QUICK_ATTACK",
    "at or below the level, minus the known ones, each once, in the list's order")
  T.eq(list(31, { "TACKLE", "EMBER" }), "LEER SMOKESCREEN QUICK_ATTACK FLAME_WHEEL",
    "a row at exactly the level counts; known moves as plain ids too")
  T.eq(list(5, { { id = "TACKLE" }, { id = "LEER" } }), "", "nothing left: an empty list")
  T.eq(#Relearn.forgotten(nil, 50, {}), 0, "no record: nothing")

  local data = { pokemon = { QUILAVA = def } }
  T.eq(table.concat(Relearn.movesFor(data, { species = "QUILAVA", level = 12, moves = {} }), " "),
    "TACKLE LEER SMOKESCREEN EMBER", "a party Pokemon: its species' list in the game's data")
  T.eq(#Relearn.movesFor(data, { species = "QUILAVA", level = 50, isEgg = true, moves = {} }), 0,
    "an Egg: nothing")
  -- Gleaming Moveset switches data.pokemon[...].levelMoves in place: the
  -- list follows it at once.
  def.levelMoves = { { level = 1, move = "FLAMETHROWER" }, { level = 13, move = "FLAME_CHARGE" } }
  T.eq(table.concat(Relearn.movesFor(data, { species = "QUILAVA", level = 12, moves = {} }), " "),
    "FLAMETHROWER", "another list in the data: that list")
  -- Gleaming Moveset's lineMoves, when installed: its full list instead.
  local function lineMoves(species)
    if species ~= "QUILAVA" then return nil end
    return { { level = 1, move = "FLAMETHROWER" }, { level = 6, move = "SMOKESCREEN" },
      { level = 13, move = "FLAME_CHARGE" } }
  end
  T.eq(table.concat(Relearn.movesFor(data, { species = "QUILAVA", level = 12, moves = {} }, lineMoves), " "),
    "FLAMETHROWER SMOKESCREEN", "lineMoves given: the line's full list")
  T.eq(table.concat(Relearn.movesFor(data, { species = "QUILAVA", level = 12, moves = {} },
    function() return nil end), " "), "FLAMETHROWER", "lineMoves with no answer: the species' list")
end

-- ---------------------------------------------------------- where the row goes

do
  local function rows(list)
    local out = {}
    for i, row in ipairs(list) do out[i] = row.id end
    return table.concat(out, " ")
  end
  local function menu(...)
    local out = {}
    for i, id in ipairs({ ... }) do out[i] = { id = id, label = id } end
    return out
  end
  local mon = { species = "QUILAVA", moves = {} }
  local base = menu("STATS", "SWITCH", "MOVE", "ITEM", "CANCEL")
  local got = Relearn.submenu(base, mon, function() end)
  T.eq(rows(got), "STATS SWITCH MOVE RELEARN ITEM CANCEL", "RELEARN right after MOVE")
  T.eq(rows(base), "STATS SWITCH MOVE ITEM CANCEL", "the engine's list is not changed in place")
  T.eq(got[4].label, "RELEARN", "labelled RELEARN (Gleaming Party writes it Relearn)")
  T.eq(type(got[4].onSelect), "function", "with its own onSelect")
  T.eq(rows(Relearn.submenu(got, mon)), rows(got), "never twice")
  local three = menu("CUT", "FLASH", "SURF", "STATS", "SWITCH", "MOVE", "ITEM", "CANCEL")
  T.eq(rows(Relearn.submenu(three, mon)), "CUT FLASH SURF STATS SWITCH MOVE RELEARN ITEM",
    "eight rows: CANCEL gives way, as in Crystal")
  local four = menu("CUT", "FLASH", "SURF", "STRENGTH", "STATS", "SWITCH", "MOVE", "ITEM")
  T.eq(rows(Relearn.submenu(four, mon)), rows(four), "no room: no RELEARN")
  local egg = menu("STATS", "SWITCH", "CANCEL")
  T.eq(rows(Relearn.submenu(egg, { isEgg = true })), "STATS SWITCH CANCEL", "an Egg: nothing")
  T.eq(rows(Relearn.submenu(menu("SWITCH", "STATS", "CANCEL"), mon)), "SWITCH STATS CANCEL",
    "the battle's menu (no MOVE): nothing")
  T.eq(Relearn.noMovesText("PIDGEY"), "PIDGEY has no\nmoves to relearn.", "the line with nothing to offer")
end

-- ---------------------------------------------------------- the list's cursor

do
  local function at(i, o, n, rows, key) return table.concat({ RelearnScreen.step(i, o, n, rows, key) }, ",") end
  T.eq(at(1, 0, 7, 4, "up"), "1,0", "up on the first row: stays, no wrap")
  T.eq(at(4, 0, 7, 4, "down"), "5,1", "down past the fourth row scrolls one")
  T.eq(at(7, 3, 7, 4, "down"), "7,3", "down on the last: stays")
  T.eq(at(5, 1, 7, 4, "up"), "4,1", "up inside the view: no scroll")
  T.eq(at(4, 1, 7, 4, "up"), "3,1", "up")
  T.eq(at(2, 1, 7, 4, "up"), "1,0", "up past the top row scrolls back")
  T.eq(at(1, 0, 7, 4, "right"), "5,3", "right: a page down, the view clamped to the end")
  T.eq(at(7, 3, 7, 4, "left"), "3,0", "left: a page up")
  T.eq(at(2, 0, 3, 4, "right"), "3,0", "a short list never scrolls")
  T.eq(at(6, 2, 9, 5, "down"), "7,2", "five rows in view (another look): its own window")
  T.eq(at(1, 0, 0, 4, "down"), "1,0", "an empty list")
end

T.finish("gleaming_comforts relearn")
