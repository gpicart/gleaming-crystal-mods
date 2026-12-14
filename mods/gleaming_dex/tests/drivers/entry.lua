-- Gleaming Dex PR 2 in the real game: the entry's Info and Area pages.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_dex" \
--     tools/driver.sh mods/gleaming_dex/tests/drivers/entry.lua
--
-- Checks: A on a caught species opens Info drawn by this mod (name, kind,
-- types, sizes, the text in at most four lines); left opens Area (Crystal's
-- map under the frame, the region's pill), right again wraps to Info, right
-- opens Stats; a seen species' Info has no sizes or text; a species with no
-- nest (a starter) shows "Area unknown"; SELECT opens Kanto once the Hall of
-- Fame is entered; Gleaming Pokegear's map drawing when it is installed
-- (MAP GLEAMING), Crystal's with MAP CRYSTAL; B goes back to the list; the new entry after a catch
-- has the "New" pill and leaves on two presses; POKEDEX CRYSTAL gives
-- Crystal's entry back.  Shots in SHOT_DIR (entry-<n>-<what>.png).
local U = require("tests.drivers.util")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[entry] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[entry] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader.exports.gleaming_dex
  if not ok(exports ~= nil and exports.installed(), "the mod is in place") then return finish() end
  local world, save = game.world, game.save
  local function setDex(value)
    loader.modOptions.gleaming_dex = loader.modOptions.gleaming_dex or {}
    loader.modOptions.gleaming_dex.dex = value
  end

  save.pokedex = save.pokedex or {}
  save.pokedex.seen, save.pokedex.caught = {}, {}
  for _, s in ipairs({ "CHIKORITA", "GENGAR", "PIDGEY", "MEWTWO" }) do
    save.pokedex.seen[s], save.pokedex.caught[s] = true, true
  end
  save.pokedex.seen.BAYLEEF = true
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local n = 0
  local function shoot(name)
    n = n + 1
    U.wait(3)
    local before = exports.entryDrawn()
    U.wait(20)
    local drawn = exports.entryDrawn() - before
    U.shot(game, ("%s/entry-%d-%s.png"):format(out, n, name))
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
    U.wait(frames or 8)
  end
  local function goTo(menu, species)
    for i, r in ipairs(menu.rows) do if r.species == species then menu.index = i end end
    menu:ensureVisible()
    U.wait(4)
  end

  save.lastDexMode = "NEW"
  game:pushStartMenuItem("pokedex")
  local menu = waitTop(isDex)
  if not ok(menu ~= nil, "the Pokedex opened") then return finish() end
  U.wait(30)

  -- Chikorita: Info.
  goTo(menu, "CHIKORITA")
  tap("a", 30)
  ok(menu.view == "entry", "A opens the entry (%s)", tostring(menu.view))
  ok(shoot("info") > 0, "Info is drawn by this mod")
  local v = exports.last().view
  ok(v.page == "info" and v.name == "Chikorita" and v.kind == "Leaf" and v.types[1] == "GRASS",
    "Info: Chikorita, Leaf, Grass (%s, %s)", tostring(v.name), tostring(v.kind))
  ok(v.lines and #v.lines >= 2 and #v.lines <= 4, "the text in 2-4 lines (%d)", v.lines and #v.lines or -1)

  -- Area and back round the tabs (Stats and Bio are tests/drivers/stats.lua's).
  tap("left", 20)
  ok(menu.view == "area", "left from Info opens Area (%s)", tostring(menu.view))
  ok(shoot("area") > 0, "Area is drawn by this mod")
  v = exports.last().view
  ok(v.page == "area" and v.region == "johto" and v.nests == 0,
    "Area: Johto, no nest for a starter: Area unknown (%d)", v.nests or -1)
  ok(v.otherRegion == nil, "no SEL Kanto before the Hall of Fame")
  tap("select", 10)
  ok(menu.areaRegion == nil or menu.areaRegion == "johto", "SELECT does nothing before the Hall of Fame")
  tap("right", 20)
  ok(menu.view == "entry", "right on the last tab wraps to Info (%s)", tostring(menu.view))
  tap("right", 20)
  ok(menu.view == "gleaming_stats", "right from Info goes to Stats (%s)", tostring(menu.view))
  tap("left", 20)
  tap("left", 20)
  tap("b", 20)
  ok(menu.view == "list", "B on Area goes back to the list (%s)", tostring(menu.view))

  -- Gengar: the longest text.
  goTo(menu, "GENGAR")
  tap("a", 30)
  shoot("gengar")
  v = exports.last().view
  -- Crystal's Gengar text is its longest (four lines); Gold and Silver's
  -- texts are their own, so there it only has to fit.
  local crystal = (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") == "crystal"
  local nLines = v.lines and #v.lines or -1
  ok(crystal and nLines == 4 or (not crystal and nLines >= 1 and nLines <= 4),
    crystal and "Gengar's text in four lines (%d)" or "Gengar's text in four lines at most (%d)", nLines)
  tap("b", 20)

  -- Bayleef: only seen.
  goTo(menu, "BAYLEEF")
  tap("a", 30)
  shoot("seen")
  v = exports.last().view
  ok(v.seen and not v.caught and v.height == nil and v.lines == nil and v.kind == "Leaf",
    "Bayleef seen: kind, no sizes, no text")
  tap("b", 20)

  -- Pidgey: its nests in Johto.
  goTo(menu, "PIDGEY")
  tap("a", 30)
  tap("left", 20)
  shoot("area-pidgey")
  v = exports.last().view
  ok(v.page == "area" and v.nests > 0, "Pidgey in Johto: %d nests", v.nests or -1)
  local gear = loader.mods.gleaming_pokegear
  local withGear = gear ~= nil and gear.state == "loaded"
  ok(exports.artDrawn() == withGear, "Gleaming Pokegear's map %s (%s)", withGear and "drawn" or "absent: Crystal's",
    tostring(exports.artDrawn()))
  if withGear then
    loader.modOptions.gleaming_pokegear = loader.modOptions.gleaming_pokegear or {}
    loader.modOptions.gleaming_pokegear.map = "crystal"
    shoot("area-crystal-map")
    ok(exports.artDrawn() == false, "MAP CRYSTAL: Crystal's map on Area")
    loader.modOptions.gleaming_pokegear.map = "gleaming"
  end
  -- Kanto once the Hall of Fame is entered.
  save.hallOfFame = save.hallOfFame or {}
  save.hallOfFame.entered = true
  U.wait(5)
  tap("select", 20)
  ok(menu.areaRegion == "kanto", "SELECT opens Kanto (%s)", tostring(menu.areaRegion))
  shoot("kanto")
  v = exports.last().view
  ok(v.region == "kanto" and v.otherRegion == "johto" and v.nests > 0, "Kanto: Pidgey's nests, SEL Johto (%d)",
    v.nests or -1)
  save.hallOfFame.entered = nil
  tap("b", 20)

  -- CRYSTAL.
  setDex("crystal")
  goTo(menu, "CHIKORITA")
  tap("a", 30)
  ok(shoot("crystal") == 0, "CRYSTAL: Crystal's entry")
  ok(menu.view == "entry", "CRYSTAL: the engine's keys (%s)", tostring(menu.view))
  tap("b", 20)
  setDex("gleaming")
  tap("b", 30)
  for _ = 1, 10 do
    if not isDex(top()) then break end
    tap("b", 20)
  end

  -- The new entry after a catch.
  save.pokedex.caught.PIDGEY = true
  Screens.push(game, "Gen2PokedexMenu", { entrySpecies = "PIDGEY", newEntry = true, onClose = function() end })
  local fresh = waitTop(isDex)
  U.wait(20)
  shoot("new")
  v = exports.last().view
  ok(fresh and fresh.newEntry and v.newEntry and v.name == "Pidgey", "the new entry: New pill, Pidgey")
  tap("a", 20)
  ok(fresh.page == 2, "the new entry keeps Crystal's keys: A turns the page (%s)", tostring(fresh.page))
  tap("a", 60)
  ok(fresh.closeFadeDone == true, "and A again leaves")
  finish()
end
