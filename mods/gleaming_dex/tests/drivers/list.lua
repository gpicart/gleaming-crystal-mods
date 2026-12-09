-- Gleaming Dex PR 1 in the real game: Crystal from the player's own ROM,
-- the mods loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_dex" \
--     tools/driver.sh mods/gleaming_dex/tests/drivers/list.lua
--
-- Checks, on the Pokedex opened from START: the list is drawn by this mod
-- (seven rows, the cursor's row, the card), the counts over the whole
-- Pokedex, a caught species' card (types, kind, height, weight), a seen
-- one's ("?????"), one not seen ("-----"); the three orders (Johto,
-- National, A-Z) from the option screen; a search's results ("Search n");
-- the entry still opens on A; POKEDEX CRYSTAL gives Crystal's screen back.
-- Shots in SHOT_DIR (dex-<n>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[dex] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[dex] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_dex
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local exports = loader.exports.gleaming_dex
  if not ok(exports ~= nil, "its exports are there") then return finish() end
  ok(exports.installed() == true, "the screen is in place")
  ok(exports.on() == true, "POKEDEX is GLEAMING by default")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local function setDex(value)
    loader.modOptions.gleaming_dex = loader.modOptions.gleaming_dex or {}
    loader.modOptions.gleaming_dex.dex = value
  end

  -- A Pokedex part way through: the Johto starters' lines, Pidgey to
  -- Pidgeot, Unown, Mr. Mime and Ho-Oh; some only seen.
  save.pokedex = save.pokedex or {}
  save.pokedex.seen, save.pokedex.caught = {}, {}
  local caught = { "CHIKORITA", "BAYLEEF", "CYNDAQUIL", "TOTODILE", "PIDGEY", "PIDGEOTTO", "MR__MIME", "HO_OH",
    "BULBASAUR", "SENTRET", "HOOTHOOT", "GEODUDE" }
  local seenOnly = { "MEGANIUM", "QUILAVA", "CROCONAW", "PIDGEOT", "FURRET", "UNOWN", "ZUBAT" }
  for _, s in ipairs(caught) do save.pokedex.seen[s], save.pokedex.caught[s] = true, true end
  for _, s in ipairs(seenOnly) do save.pokedex.seen[s] = true end
  local nSeen, nOwn = #caught + #seenOnly, #caught

  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local n = 0
  local function shoot(name)
    n = n + 1
    U.wait(3)
    local before = exports.drawn()
    U.wait(20)
    local drawn = exports.drawn() - before
    U.shot(game, ("%s/dex-%d-%s.png"):format(out, n, name))
    return drawn
  end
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
    U.wait(frames or 6)
  end

  save.lastDexMode = "NEW"
  game:pushStartMenuItem("pokedex")
  local menu = waitTop(isDex)
  if not ok(menu ~= nil, "the Pokedex opened") then return finish() end
  U.wait(30)
  ok(shoot("johto") > 0, "the list is drawn by this mod")
  local last = exports.last()
  local view = last and last.view
  ok(view and #view.rows == 7, "seven rows (%d)", view and #view.rows or -1)
  ok(view and view.seen == nSeen and view.owned == nOwn, "Seen %d, Own %d (%s, %s)", nSeen, nOwn,
    tostring(view and view.seen), tostring(view and view.owned))
  ok(view and view.mode == "NEW" and view.rows[1].number == 1 and view.rows[1].name == "Chikorita",
    "Johto: 001 Chikorita first (%s %s)", tostring(view and view.rows[1].number), tostring(view and view.rows[1].name))
  local card = view and view.current
  ok(card and card.caught and card.types and card.types[1] == "GRASS" and card.kind == "Leaf"
    and card.height == "2'11\"" and card.weight == "14.0 lb",
    "Chikorita's card: Grass, Leaf, 2'11\", 14.0 lb (%s, %s, %s, %s)", tostring(card and card.types and card.types[1]),
    tostring(card and card.kind), tostring(card and card.height), tostring(card and card.weight))

  -- Meganium: seen, not caught.
  tap("down") tap("down")
  shoot("seen")
  card = exports.last().view.current
  ok(card and card.seen and not card.caught and card.name == "Meganium" and card.height == nil,
    "Meganium only seen: no sizes (%s)", tostring(card and card.height))
  ok(exports.last().view.cursor == 3, "the cursor's row is the third (%d)", exports.last().view.cursor)

  -- Down the list: scrolled, a row not seen.
  for _ = 1, 10 do tap("down") end
  shoot("scrolled")
  view = exports.last().view
  local unseen
  for _, r in ipairs(view.rows) do if not r.seen then unseen = r end end
  ok(view.offset > 0 and unseen ~= nil and unseen.name == nil, "scrolled (%d), a row not seen", view.offset)

  -- The option screen: OLD (National), then A-Z.
  local function pickMode(i)
    tap("select", 20)
    while menu.optionIndex > 1 do tap("up") end
    for _ = 2, i do tap("down") end
    tap("a", 30)
    for _ = 1, 20 do
      if menu.view == "list" then break end
      tap("b", 20)
    end
  end
  pickMode(2)
  shoot("national")
  view = exports.last().view
  ok(view.mode == "OLD" and view.rows[1].number == 1 and view.rows[1].name == "Bulbasaur",
    "National: 001 Bulbasaur (%s %s)", tostring(view.mode), tostring(view.rows[1].name))
  pickMode(3)
  shoot("a-z")
  view = exports.last().view
  ok(view.mode == "A-Z", "A-Z (%s)", tostring(view.mode))

  -- A search: Fire.
  tap("start", 20)
  menu.searchType = { 2, 0 }
  menu.searchIndex = 3
  tap("a", 30)
  shoot("search")
  view = exports.last().view
  ok(view.results == 3 and view.rows[1].name == "Cyndaquil", "Search 3 (Cyndaquil, Quilava, Ho-Oh) (%s, %s)",
    tostring(view.results),
    tostring(view.rows[1] and view.rows[1].name))

  -- A opens Crystal's entry (PR 2 redraws it).
  tap("a", 30)
  ok(menu.view == "entry", "A opens the entry (%s)", tostring(menu.view))
  shoot("entry")
  tap("b", 20)

  setDex("crystal")
  ok(shoot("crystal") == 0, "CRYSTAL: Crystal's screen")
  setDex("gleaming")
  save.lastDexMode = "NEW"
  finish()
end
