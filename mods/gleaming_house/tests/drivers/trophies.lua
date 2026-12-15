-- Gleaming House PR 11 (docs/dev/house-plan.md) in the real game: the trophy
-- case.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_house gleaming_records" \
--     tools/driver.sh mods/gleaming_house/tests/drivers/trophies.lua
--
-- The case stands on the room's wall in a new house; A on it opens the
-- trophies; the table's TROPHIES too.  With Gleaming Records' counters and
-- marks set, the tiers' colours follow.  Shots in SHOT_DIR (trophies-*.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[trophies] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[trophies] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(what) U.still(game, ("%s/trophies-%s.png"):format(out, what)) end

  U.wait(60)
  if not game.save then U.newGame(game) U.wait(60) end
  local loader = game.mods
  local all = loader and loader.exports or {}
  local ex = all.gleaming_house
  if not ok(ex and ex.trophies and ex.Trophies, "the mod is loaded") then return finish() end
  local world, save = game.world, game.save
  local Room, Town = ex.Room, ex.Town
  ex.setOwned(true)

  -- Progress: five badges, 120 species, the records' counters and marks.
  save.player.badges = save.player.badges or {}
  local n = 0
  for k in pairs(save.player.badges) do
    if n < 5 then save.player.badges[k] = true n = n + 1 end
  end
  if n < 5 then for i = 1, 5 do save.player.badges[i] = true end end
  save.pokedex = save.pokedex or {}
  save.pokedex.caught = save.pokedex.caught or {}
  local k = 0
  for id, def in pairs(game.data.pokemon) do
    if type(id) == "string" and type(def) == "table" and def.baseStats and k < 120
        and id ~= "LUGIA" and id ~= "HO_OH" then
      save.pokedex.caught[id] = true
      k = k + 1
    end
  end
  local records = all.gleaming_records
  if records then
    loader.modSave.gleaming_records = loader.modSave.gleaming_records or {}
    local store = { get = function(_, key) return loader.modSave.gleaming_records[key] end,
      set = function(_, key, v) loader.modSave.gleaming_records[key] = v end }
    records.Counters.set(store, "trainerWins", 137)
    records.Counters.set(store, "wildKOs", 260)
    records.Counters.set(store, "caught", 64)
    records.Counters.set(store, "hatched", 3)
    records.Counters.set(store, "steps", 52000)
    records.Counters.set(store, "shiniesMet", 1)
    store:set(records.Counters.RED_KEY, true)
    -- Their prizes paid already: no box on the map.
    store:set(records.Achievements.KEY, { trainerWins = 5, wildKOs = 5, caught = 5, hatched = 5, steps = 5 })
  end

  local states = ex.trophies.states()
  ok(#states >= 3, "%d trophies", #states)
  local byKey = {}
  for _, s in ipairs(states) do byKey[s.trophy.key] = s end
  ok(byKey.badges and byKey.badges.won == false and byKey.badges.value == 5, "5 badges: Badges not yet won")
  ok(byKey.dex and byKey.dex.colour == "silver", "120 species: the Pokedex is silver (%s)",
    tostring(byKey.dex and byKey.dex.colour))
  if records then
    ok(byKey.trainerWins and byKey.trainerWins.colour == "gold", "137 trainers: gold (%s)",
      tostring(byKey.trainerWins and byKey.trainerWins.colour))
    ok(byKey.red and byKey.red.won, "Red: won")
    ok(byKey.lugia and not byKey.lugia.won, "Lugia: not yet")
  end

  -- The room: the case on the wall, in a new house's layout.
  world:warpToMapId(Town.MAP, Town.OUTSIDE.x, Town.OUTSIDE.y, "up") U.wait(60)
  U.hold(game, "up", 20) U.wait(150)
  ok(world.map.id == Room.ID, "in the room")
  local reg = ex.decor.registry()
  local caseBlock = reg and reg.pieces["house:case"] and reg.pieces["house:case"].block
  ok(caseBlock ~= nil, "the case's block is made (%s)", tostring(caseBlock))
  ok(world.map.def.blocks[3] == caseBlock, "it stands on the wall at block (2, 0) (%s)",
    tostring(world.map.def.blocks[3]))
  world:warpToMapId(Room.ID, 4, 2, "up") U.wait(60)
  shot("1-room")
  U.tap(game, "a") U.wait(60)
  local top = game.stack:top()
  ok(top and top.screenId == "GleamingHouseTrophies", "A on the case opens the trophies (%s)",
    tostring(top and top.screenId))
  U.wait(20)
  shot("2-case")
  for _ = 1, 4 do U.tap(game, "right") U.wait(6) end
  U.tap(game, "down") U.wait(10)
  shot("3-page2")
  U.tap(game, "b") U.wait(40)
  -- Every figure lit (a picture of them all, not a state of the game).
  local lit = {}
  local colours = { "bronze", "silver", "gold", "platinum", "crystal" }
  for i, s in ipairs(states) do
    local c = s.trophy.kind == "mark" and "gold" or colours[(i % 5) + 1]
    lit[i] = { trophy = s.trophy, won = true, colour = c, value = s.value, nextAt = s.nextAt, prevAt = s.prevAt }
  end
  local TrophyCase = require("mods.gleaming_house.src.TrophyCase")
  local kit = all.gleaming_ui
  local view = TrophyCase.new(game, { kit = kit, states = lit })
  game.stack:push(view) U.wait(20)
  view.index = 6
  shot("4-lit-1")
  view.page, view.index = 2, 4
  U.wait(10)
  shot("5-lit-2")
  view:close() U.wait(30)
  ok(game.stack:top() == game.overworld or (game.stack:top() and game.stack:top().screenId ~= "GleamingHouseTrophies"),
    "B closes it")
  U.wait(30)

  -- The table's TROPHIES.
  world:warpToMapId(Room.ID, 4, 6, "up") U.wait(60)
  U.tap(game, "a") U.wait(40)
  local list = game.stack:top()
  ok(list and list.labels and list.labels[3] == "TROPHIES", "the table offers TROPHIES")
  if list and list.labels then
    U.tap(game, "down") U.wait(6)
    U.tap(game, "down") U.wait(6)
    U.tap(game, "a") U.wait(60)
    top = game.stack:top()
    ok(top and top.screenId == "GleamingHouseTrophies", "the table's TROPHIES opens the case")
    U.tap(game, "a") U.wait(40)
  end

  -- The Champion Photo: offered after the Hall of Fame, on the wall; A on
  -- it shows the Hall of Fame's teams, B back to the room.
  for _ = 1, 20 do
    if game.stack:top() == game.overworld then break end
    U.tap(game, "b") U.wait(10)
  end
  local okH, HallOfFame = pcall(require, "src.core.gen2.HallOfFame")
  local hadHof = okH and HallOfFame.hasEntered(game.save)
  ok(ex.decor.owns("house:photo") == (hadHof and true or false), "the photo is yours only after the Hall of Fame")
  if okH and not hadHof then
    local Mon = require("src.battle.gen2.Mon")
    local champ = Mon.new(game.data, "TYPHLOSION", 50, {})
    Mon.stampOT(game.save, champ)
    HallOfFame.induct(game.save, { champ }, {})
  end
  ok(ex.decor.owns("house:photo"), "after it, it is")
  local photoBlock = reg and reg.pieces["house:photo"] and reg.pieces["house:photo"].block
  ok(photoBlock ~= nil, "the photo's block is made (%s)", tostring(photoBlock))
  local layout = ex.decor.load()
  table.insert(layout.pieces, { key = "house:photo", x = 0, y = 0 })
  ex.decor.save(layout)
  ex.refresh()
  world:warpToMapId(Room.ID, 1, 1, "up") U.wait(90)
  ok(world.map.def.blocks[1] == photoBlock, "it hangs on the wall at block (0, 0) (%s)",
    tostring(world.map.def.blocks[1]))
  shot("6-photo")
  U.tap(game, "a") U.wait(90)
  top = game.stack:top()
  ok(top and top.screenId == "Gen2HallOfFame", "A on the photo shows the Hall of Fame (%s)",
    tostring(top and top.screenId))
  shot("7-photo-hof")
  for _ = 1, 30 do
    if game.stack:top() == game.overworld and not world:scriptRunning() then break end
    U.tap(game, "b") U.wait(20)
  end
  ok(game.stack:top() == game.overworld and not world:scriptRunning(), "B back to the room")
  finish()
end
