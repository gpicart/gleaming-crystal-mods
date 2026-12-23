-- Gleaming House PR 9 (docs/dev/house-plan.md) in the real game: the
-- basement's second part.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_ui gleaming_split gleaming_moveset gleaming_evs gleaming_ivs gleaming_house" \
--     tools/driver.sh mods/gleaming_house/tests/drivers/basement2.lua
--
-- DAY CARE: the first basement's stairs down open, the second basement's
-- lady takes a Pokemon through Crystal's own Day-Care talk, the two left
-- there walk her floor, they grow and breed on the player's steps (Route
-- 34's pair untouched), and the egg is handed over.  The TM man's mart
-- with the badges' TMs.  The Tutor Master's moves by the badges held,
-- on Gleaming's menu, and EGG MOVE (gleaming_moveset's egg-move tutor,
-- free) teaches a Cyndaquil an egg move.  The trainer's EFFORT (the editor,
-- ¥500), HYPER TRAIN (free) and NICKNAME rows.
--
-- Shots in SHOT_DIR (basement2-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[basement2] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[basement2] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.still(game, ("%s/basement2-%d-%s.png"):format(out, shots, what))
  end
  local world
  local function top() return game.stack:top() end
  local function topId() local t = top() return t and t.screenId end
  local function idle() return not world:scriptRunning() and top() == game.overworld end
  local function tapUntil(cond, n, btn)
    for _ = 1, n or 400 do
      if cond() then return true end
      U.tap(game, btn or "a")
      U.wait(6)
    end
    return cond()
  end
  local function listed() return top() and top().labels ~= nil end
  -- Taps A until `cond`; in a party menu the cursor goes to the top first.
  local seenIds = {}
  local function pickFirst(cond, n)
    for _ = 1, n or 120 do
      if cond() then return true end
      local id = topId()
      if id then seenIds[id] = true end
      if id and id:find("Party") then
        for _ = 1, 6 do U.tap(game, "up") U.wait(4) end
      end
      U.tap(game, "a")
      U.wait(6)
    end
    return cond()
  end
  local function at(map, x, y, facing)
    world:warpToMapId(map, x, y, facing)
    U.wait(90)
  end
  local function talk(map, x, y, facing)
    at(map, x, y, facing)
    U.tap(game, "a")
    U.wait(40)
  end

  U.wait(60)
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_house
  if not ok(ex and ex.DayCareMap and ex.daycareMap, "the mod is loaded with its Day-Care") then return finish() end
  local Basement, DayCareMap, DayCare = ex.Basement, ex.DayCareMap, ex.DayCare
  if not game.save then U.newGame(game) U.wait(60) end
  world = game.world
  local data = game.data
  ok(world:mapIdByGroupMap(DayCareMap.GROUP, DayCareMap.MAP) == DayCareMap.ID, "found by its group and number")
  local Mon = require("src.battle.gen2.Mon")
  local function mon(species, level)
    local m = Mon.new(data, species, level, {})
    Mon.stampOT(game.save, m)
    return m
  end
  local lead, ditto = mon("CYNDAQUIL", 30), mon("DITTO", 30)
  game.save.party = { lead, ditto, mon("PIKACHU", 20) }
  game.save.player = game.save.player or {}
  game.save.player.money = 100000
  game.save.player.badges = {}
  for i = 1, 8 do game.save.player.badges[i] = true end
  ex.setOwned(true)
  local B1 = data.gen2Maps[Basement.ID]

  -- No DAY CARE: a wall.
  at(Basement.ID, 5, 3, "down")
  ok(B1.blocks[1] == Basement.B.WALL and #B1.warps == 1, "no DAY CARE: no stairs down")

  -- DAY CARE bought: the stairs down, the lady.
  ex.markUpgrade("daycare", true)
  at(Basement.ID, 0, 1, "up")
  ok(B1.blocks[1] == Basement.B.DOWN, "the stairs down in the north-west corner")
  shot("stairs")
  U.hold(game, "up", 30)
  U.wait(150)
  ok(world.map.id == DayCareMap.ID, "they lead down (%s)", tostring(world.map.id))
  local B2 = data.gen2Maps[DayCareMap.ID]
  local people, dolls = {}, 0
  for _, o in ipairs(B2.objects) do
    if o.doll then dolls = dolls + 1 else people[#people + 1] = o end
  end
  ok(#people == 1 and people[1].sprite == "SPRITE_GRANNY", "the lady alone")
  ok(dolls == 4, "four dolls on her table (%d)", dolls)
  local deco = data.gen2Tilesets[B2.tileset].gleamingHouseBasement
  ok(deco and B2.blocks[2] == deco.jigglypuff and B2.blocks[12] == deco.crib and B2.blocks[9] == deco.rug,
    "Gleaming's posters, crib and rug")
  shot("daycare-empty")
  at(DayCareMap.ID, 0, 1, "up")
  U.hold(game, "up", 30)
  U.wait(150)
  ok(world.map.id == Basement.ID, "and back up (%s)", tostring(world.map.id))

  -- Leaving Ditto with her: her greeting, the places, Crystal's talk.
  local L = DayCareMap.LADY
  talk(DayCareMap.ID, L.x, L.y + 1, "up")
  ok(tapUntil(listed, 40), "she asks which place")
  local labels = top() and top().labels or {}
  ok(table.concat(labels, ",") == "EMPTY,EMPTY,CANCEL", "two empty places (%s)", table.concat(labels, ","))
  shot("lady-places")
  U.tap(game, "a") U.wait(30)
  ok(topId() == "Gen2DayCareMenu", "Crystal's Day-Care talk (%s)", tostring(topId()))
  shot("lady-intro")
  -- YES, then the party: Ditto, the second.
  local picked = false
  for _ = 1, 200 do
    if idle() then break end
    local t = top()
    if not picked and t and t ~= game.overworld and (t.screenId == "Gen2PartyMenu" or t.partyMenu or t.cursor) and
        topId() ~= "Gen2DayCareMenu" then
      U.tap(game, "down") U.wait(6)
      picked = true
    end
    U.tap(game, "a")
    U.wait(8)
  end
  local dc = DayCare.table(ex.store())
  local left = dc.man and dc.man.mon
  ok(left ~= nil, "a Pokemon left in the first place (%s)", tostring(left and left.species))
  ok(#game.save.party == 2, "the party one less (%d)", #game.save.party)
  ok(game.save.dayCare == nil or not (game.save.dayCare.man and game.save.dayCare.man.mon), "Route 34's untouched")
  -- The second place: put in by the engine's own deposit, as the talk does.
  local Breeding = require("src.core.gen2.Breeding")
  local other = (left and left.species == "DITTO") and 1 or 2
  local okDep = pcall(Breeding.deposit, data, DayCare.stand(game.save, ex.store()), "lady", other)
  ok(okDep and dc.lady and dc.lady.mon, "a second one in the other place")
  at(DayCareMap.ID, 5, 4, "up")
  local mons = 0
  for _, o in ipairs(B2.objects) do if o.dayCarePlace then mons = mons + 1 end end
  ok(mons == 2, "the two walk her floor (%d)", mons)
  shot("daycare-two")
  -- A Pokemon talked to: its line and how the two get along.
  local m1
  for _, o in ipairs(B2.objects) do if o.dayCarePlace == 1 then m1 = o end end
  ex.daycare.state.mon = nil
  if m1 then
    -- Stand beside it where it is now.
    local live
    for _, o in ipairs(world.objects or {}) do if o.def == m1 or o.scriptKey == m1.scriptKey then live = o end end
    local x, y = (live and live.x) or m1.x, (live and live.y) or m1.y
    talk(DayCareMap.ID, x, y + 1, "up")
    tapUntil(idle, 60)
  end
  ok(ex.daycare.state.mon == "staying", "it is staying (%s)", tostring(ex.daycare.state.mon))

  -- Steps: the two grow and an egg comes, the house's pair alone.
  local exp0 = dc.man.mon.experience or 0
  local rng = function(n) return math.random(0, (n or 256) - 1) end
  for _ = 1, 3000 do
    Breeding.step(data, game.save, game.world and game.world.rng or rng)
    if dc.hasEgg then break end
  end
  ok((dc.man.mon.experience or 0) > exp0, "it grew on the steps (%d -> %d)", exp0, dc.man.mon.experience or 0)
  ok(dc.hasEgg == true, "an egg came (compatible %s)", tostring(dc.compatible))
  -- The egg: she hands it over.
  local before = #game.save.party
  talk(DayCareMap.ID, L.x, L.y + 1, "up")
  shot("lady-egg")
  tapUntil(idle, 200)
  ok(#game.save.party == before + 1 and game.save.party[#game.save.party].isEgg, "the egg in the party")
  ok(not dc.hasEgg, "no egg waiting")

  -- The TM man.
  ex.markUpgrade("tms", true)
  local T = Basement.PEOPLE.tms
  talk(Basement.ID, T.x, T.y + 1, "up")
  ok(tapUntil(function() return topId() == "Gen2MartMenu" end, 40), "the TM man's mart (%s)", tostring(topId()))
  local mart = top()
  local ids, prices = {}, {}
  for _, e in ipairs(mart and mart.entries or {}) do
    ids[#ids + 1] = e.id
    prices[e.id] = e.price
  end
  ok(#ids > 10, "TMs on sale at 8 badges (%d)", #ids)
  ok(prices.TM_THUNDERPUNCH == data.items.TM_THUNDERPUNCH.price, "Goldenrod's at its price (%s)",
    tostring(prices.TM_THUNDERPUNCH))
  ok(prices.TM_HYPER_BEAM == nil, "Hyper Beam waits for 16 badges")
  ok(prices.TM_TOXIC == 20000, "a status TM at the second tier (%s)", tostring(prices.TM_TOXIC))
  ok(prices.TM_ICE_BEAM ~= nil, "gleaming_moveset's TMs too (Ice Beam %s)", tostring(prices.TM_ICE_BEAM))
  U.tap(game, "a") U.wait(20)
  shot("tms-mart")
  tapUntil(idle, 120, "b")

  -- The Tutor Master (Gleaming's TUTOR MOVE / EGG MOVE / QUIT): a
  -- Hitmontop with no badge hears "more with more badges"; with the eight
  -- Johto badges it gets the moves their leaders open (Vacuum Wave among
  -- them, no Kanto leader's) and learns the first.
  ex.markUpgrade("tutor", true)
  at(Basement.ID, 5, 3, "down")
  local tutor
  for _, o in ipairs(B1.objects) do if o.gleamingHouse == "tutor" then tutor = o end end
  ok(tutor and tutor.sprite == "SPRITE_GLEAMING_MOVE_TUTOR", "the Tutor Master in the tutors' sprite (%s)",
    tostring(tutor and tutor.sprite))
  local TU = Basement.PEOPLE.tutor
  local partyBefore = game.save.party
  local top8 = mon("HITMONTOP", 30)
  -- One move known, so the new one goes in without a forget prompt.
  for i = #top8.moves, 2, -1 do table.remove(top8.moves, i) end
  game.save.party = { top8 }
  local badges8 = game.save.player.badges
  game.save.player.badges = {}
  local _, why0 = ex.counters.tutorFor(top8)
  ok(why0 == "later", "no badge: more with more badges (%s)", tostring(why0))
  game.save.player.badges = badges8
  local want = ex.counters.tutorFor(top8)
  local wantSet = {}
  for _, m in ipairs(want) do wantSet[m] = true end
  ok(wantSet.VACUUM_WAVE and not wantSet.COUNTER and not wantSet.BODY_SLAM,
    "eight Johto badges: Chuck's Vacuum Wave, not Erika's Counter nor the Hall of Fame's Body Slam (%s)",
    table.concat(want, ","))
  talk(Basement.ID, TU.x, TU.y + 1, "up")
  ok(tapUntil(listed, 120), "his menu")
  labels = top() and top().labels or {}
  ok(table.concat(labels, ",") == "TUTOR MOVE,EGG MOVE,QUIT", "Gleaming's menu (%s)", table.concat(labels, ","))
  shot("tutor-menu")
  U.tap(game, "a") U.wait(30)
  ok(pickFirst(listed, 80), "TUTOR MOVE: the party, then its moves")
  labels = top() and top().labels or {}
  ok(#labels == #want and labels[1] == data.moves[want[1]].name, "its open tutor moves (%s)",
    table.concat(labels, ","))
  shot("tutor-moves")
  U.tap(game, "a") U.wait(30)
  local function knowsMove(m, move)
    for _, mv in ipairs(m.moves or {}) do if mv.id == move then return true end end
    return false
  end
  -- The tutor's list comes back after a lesson, so stop pressing A once
  -- the move is in and leave with B.
  tapUntil(function() return knowsMove(top8, want[1]) end, 200)
  ok(knowsMove(top8, want[1]), "Hitmontop learns %s", tostring(want[1]))
  tapUntil(idle, 200, "b")
  ok(idle(), "and back")
  game.save.party = partyBefore
  -- EGG MOVE: free, a Cyndaquil alone in the party learns its line's first
  -- egg move.
  local EggTutor = game.mods.exports.gleaming_moveset.EggTutor
  local saved = game.save.party
  local cynda = mon("CYNDAQUIL", 30)
  for i = #cynda.moves, 2, -1 do table.remove(cynda.moves, i) end
  game.save.party = { cynda }
  local eggMoves = EggTutor.movesFor(data, cynda)
  local money1 = game.save.player.money
  talk(Basement.ID, TU.x, TU.y + 1, "up")
  ok(tapUntil(listed, 120), "the rows again")
  U.tap(game, "down") U.wait(6)
  U.tap(game, "a") U.wait(30)
  ok(pickFirst(listed, 80), "EGG MOVE: the party, then its egg moves (%s)", table.concat(eggMoves, ","))
  labels = top() and top().labels or {}
  ok(#labels == #eggMoves and #labels > 0, "%d egg moves listed", #labels)
  shot("tutor-egg-moves")
  U.tap(game, "a") U.wait(30)
  local function knows(m, move)
    for _, mv in ipairs(m.moves or {}) do if mv.id == move then return true end end
    return false
  end
  tapUntil(function() return knows(cynda, eggMoves[1]) end, 200)
  ok(knows(cynda, eggMoves[1]), "Cyndaquil learns %s", tostring(eggMoves[1]))
  ok(game.save.player.money == money1, "for free (%d)", money1 - game.save.player.money)
  tapUntil(idle, 200, "b")
  game.save.party = saved

  -- The trainer.
  ex.markUpgrade("trainer", true)
  local TR = Basement.PEOPLE.trainer
  lead = mon("TOTODILE", 30)
  game.save.party = { lead }
  local money0 = game.save.player.money
  talk(Basement.ID, TR.x, TR.y + 1, "up")
  ok(tapUntil(listed, 40), "the trainer's rows")
  labels = top() and top().labels or {}
  local wantRows = game.mods.exports.gleaming_natures and "EFFORT,HYPER TRAIN,MINT TEA,NICKNAME"
    or "EFFORT,HYPER TRAIN,NICKNAME"
  ok(table.concat(labels, ",") == wantRows, "every row (%s)", table.concat(labels, ","))
  shot("trainer-rows")
  -- EFFORT: YES, the lead, Speed +8.
  U.tap(game, "a") U.wait(30)
  ok(pickFirst(function() return topId() == "GleamingHouseEffort" end, 60), "the EFFORT editor (%s)", tostring(topId()))
  local ed = top()
  for _ = 1, 5 do U.tap(game, "down") U.wait(4) end
  U.tap(game, "right") U.wait(4)
  U.tap(game, "right") U.wait(4)
  shot("effort")
  U.tap(game, "a") U.wait(30)
  local evs = game.mods.exports.gleaming_evs.get(lead, data)
  ok(ed and evs.speed == 8, "Speed's EVs 8 (%s)", tostring(evs.speed))
  ok(game.save.player.money == money0 - 500, "¥500 paid (%d)", money0 - game.save.player.money)
  -- HYPER TRAIN: ALL SIX on the lead.
  ok(tapUntil(listed, 60), "the rows again")
  U.tap(game, "down") U.wait(6)
  U.tap(game, "a") U.wait(30)
  ok(tapUntil(function() return listed() and top().labels[1] == "ONE STAT" end, 40), "ONE STAT or ALL SIX")
  shot("hyper")
  U.tap(game, "down") U.wait(6)
  U.tap(game, "a") U.wait(30)
  pickFirst(listed, 60)
  local ivs = game.mods.exports.gleaming_ivs.get(lead, data)
  local all = true
  for _, k in ipairs({ "hp", "attack", "defense", "specialAttack", "specialDefense", "speed" }) do
    if ivs[k] ~= 31 then all = false end
  end
  ok(all, "six IVs at 31")
  ok(game.save.player.money == money0 - 500, "HYPER TRAIN is free")
  tapUntil(idle, 120, "b")
  ok(idle(), "he says goodbye")
  local seen = {}
  for id in pairs(seenIds) do seen[#seen + 1] = id end
  print("[basement2] screens seen: " .. table.concat(seen, ", "))

  finish()
end
