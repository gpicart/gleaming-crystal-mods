-- Gleaming Dex PR 4 in the real game: the entry's Moves tab, the option
-- screen, the search and the Unown dex.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_dex" \
--     tools/driver.sh mods/gleaming_dex/tests/drivers/moves.lua
--
-- Checks: Moves after Bio on a caught species (Bulbasaur's level-up moves
-- from the game's data, eleven a page, A the next page; SELECT the TMs and
-- HMs with their numbers); SELECT on the list opens the option screen drawn
-- by this mod and its keys still work (a mode change); START opens the
-- search drawn by this mod, a search with no match shows the line and one
-- with matches gives the results; the Unown dex once unlocked, left and
-- right through the letters caught; POKEDEX CRYSTAL gives Crystal's
-- screens back.  Shots in SHOT_DIR (moves-<n>-<what>.png).
local U = require("tests.drivers.util")
local Unown = require("src.core.gen2.Unown")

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
  -- Gleaming Unlocks, installed beside it on the three games, keeps
  -- the level-up list past the party's level (the MOVE CHIP) back until its key: INFO ALL opens it.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_unlocks = loader.modOptions.gleaming_unlocks or {}
  loader.modOptions.gleaming_unlocks.info = "all"
  local exports = loader.exports.gleaming_dex
  if not ok(exports ~= nil and exports.installed(), "the mod is in place") then return finish() end
  local world, save = game.world, game.save

  save.pokedex = save.pokedex or {}
  save.pokedex.seen, save.pokedex.caught = {}, {}
  for _, s in ipairs({ "BULBASAUR", "PIKACHU", "CHARMANDER", "SQUIRTLE", "GENGAR", "UNOWN" }) do
    save.pokedex.seen[s], save.pokedex.caught[s] = true, true
  end
  save.engineFlags = save.engineFlags or {}
  save.engineFlags[Unown.ENGINE_UNOWN_DEX] = true
  save.unownDex = { "A", "N", "G", "R", "Y" }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local n = 0
  local function shoot(name, count)
    n = n + 1
    U.wait(3)
    local before = count()
    U.wait(20)
    local drawn = count() - before
    U.shot(game, ("%s/moves-%d-%s.png"):format(out, n, name))
    return drawn
  end
  local function entry() return exports.entryDrawn() end
  local function other() return exports.menuDrawn() end
  local function top() return game.stack:top() end
  local function waitTop(pred)
    for _ = 1, 300 do
      if pred(top()) then return top() end
      U.wait(1)
    end
    return nil
  end
  local function isDex(s) return s and s.rows and s.drawList and s.dex end
  local function tap(btn, frames)
    U.tap(game, btn)
    U.wait(frames or 8)
  end
  local function goTo(menu, species)
    for i, r in ipairs(menu.rows) do if r.species == species then menu.index = i end end
    menu:ensureVisible()
    U.wait(4)
  end
  local function view() return exports.last().view end

  save.lastDexMode = "OLD"
  game:pushStartMenuItem("pokedex")
  local menu = waitTop(isDex)
  if not ok(menu ~= nil, "the Pokedex opened") then return finish() end
  U.wait(30)
  local data = game.data
  local bulba = data.pokemon.BULBASAUR

  -- Moves.
  goTo(menu, "BULBASAUR")
  tap("a", 30)
  for _ = 1, 3 do tap("right", 15) end
  ok(menu.view == "gleaming_moves", "Moves after Bio (%s)", tostring(menu.view))
  ok(shoot("bulbasaur-level", entry) > 0, "Moves is drawn by this mod")
  local v = view()
  ok(v.moveList == "level" and v.moveCount == #bulba.levelMoves, "the level-up list from the game (%d of %d)",
    v.moveCount or -1, #bulba.levelMoves)
  ok(v.moves[1] and v.moves[1].move == bulba.levelMoves[1].move, "first: %s", tostring(v.moves[1] and v.moves[1].name))
  if v.movePages > 1 then
    tap("a", 10)
    shoot("bulbasaur-level-2", entry)
    ok(view().movePage == 1 and view().moveFirst == 12, "A: the next eleven")
  end
  tap("select", 10)
  shoot("bulbasaur-tm", entry)
  v = view()
  ok(v.moveList == "tm" and v.moveCount > 0, "SELECT: the TMs (%d)", v.moveCount or -1)
  ok(v.moves[1].label:match("^TM%d+$") ~= nil, "a TM number (%s %s)", tostring(v.moves[1].label),
    tostring(v.moves[1].name))
  local hm = false
  tap("select", 10)
  ok(view().moveList == "level", "SELECT again: the level-up list")
  tap("b", 20)
  goTo(menu, "GENGAR")
  tap("a", 30)
  for _ = 1, 3 do tap("right", 15) end
  shoot("gengar-level", entry)
  tap("select", 10)
  shoot("gengar-tm", entry)
  for _ = 1, 12 do
    if view().movePage + 1 >= view().movePages then break end
    tap("a", 10)
  end
  shoot("gengar-tm-last", entry)
  for _, m in ipairs(view().moves) do if m.label:match("^HM%d+$") then hm = true end end
  ok(hm, "an HM on the last page of Gengar's TMs")
  tap("b", 20)

  -- The option screen.
  tap("select", 20)
  ok(menu.view == "option", "SELECT: the option screen (%s)", tostring(menu.view))
  ok(shoot("option", other) > 0, "the option screen is drawn by this mod")
  v = view()
  ok(#v.rows == 4 and v.rows[4].key == "UNOWN" and v.rows[2].current, "four rows, Unown last, National in use")
  tap("down", 8)
  ok(menu.optionIndex == 3, "down: A to Z (%s)", tostring(menu.optionIndex))
  tap("down", 8)
  shoot("option-unown", other)
  tap("a", 20)
  ok(menu.view == "unown", "A on Unown words: the Unown dex (%s)", tostring(menu.view))
  shoot("unown", other)
  v = view()
  ok(v.letter == "A" and v.count == 5 and v.word == "Angry", "Unown: A, Angry, 5 caught (%s)", tostring(v.word))
  tap("right", 8)
  tap("right", 8)
  shoot("unown-g", other)
  ok(view().letter == "G", "right twice: G (%s)", tostring(view().letter))
  tap("b", 20)
  ok(menu.view == "option", "B: back to the option screen")
  tap("down", 8)
  ok(menu.optionIndex == 1, "down on the last row wraps to Johto order")
  tap("a", 20)
  ok(menu.view == "list" and menu:mode() == "NEW", "A on Johto order: the list in Johto order (%s)", menu:mode())

  -- The search.
  tap("start", 20)
  ok(menu.view == "search", "START: the search (%s)", tostring(menu.view))
  ok(shoot("search", other) > 0, "the search is drawn by this mod")
  local types = menu.SEARCH_TYPES
  local function typeIndex(t) for i, x in ipairs(types) do if x == t then return i end end end
  menu.searchType[1] = typeIndex("ICE")
  menu.searchIndex = 3
  U.wait(5)
  tap("a", 20)
  ok(menu.view == "search" and view().message, "no Ice one seen: the line, still the search")
  shoot("search-none", other)
  menu.searchType[1] = typeIndex("GHOST")
  menu.searchIndex = 1
  shoot("search-ghost", other)
  menu.searchIndex = 3
  tap("a", 20)
  ok(menu.view == "list" and #menu.rows == 1 and menu.rows[1].species == "GENGAR", "Ghost: Gengar")

  -- CRYSTAL.
  loader.modOptions.gleaming_dex = loader.modOptions.gleaming_dex or {}
  loader.modOptions.gleaming_dex.dex = "crystal"
  tap("select", 20)
  ok(menu.view == "option" and shoot("option-crystal", other) == 0, "CRYSTAL: Crystal's option screen")
  loader.modOptions.gleaming_dex.dex = "gleaming"
  finish()
end
