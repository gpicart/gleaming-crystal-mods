-- Gleaming House PR 8 (docs/dev/house-plan.md) in the real game: the
-- basement, its record player, its clerk and its dummy.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_house \
--     tools/driver.sh mods/gleaming_house/tests/drivers/basement.lua
--
-- Owned, nothing bought: the room's stairs lead down and back up; the
-- basement is bare (the TV, the dolls, no one).
-- Then RECORD PLAYER, CATALOGUE, BOUTIQUE and DUMMY bought with eight
-- badges: the room's radio asks RADIO or RECORD PLAYER, a song chosen plays
-- in the house; the
-- clerk's rows, the catalogue's mart at the ROM's prices, the BOUTIQUE's
-- at the mod's; the dummy's list, a battle where it never acts, never
-- falls and RUN leaves, and the party as it was after it.
--
-- Shots in SHOT_DIR (basement-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[basement] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[basement] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.still(game, ("%s/basement-%d-%s.png"):format(out, shots, what))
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
  local function at(map, x, y, facing)
    world:warpToMapId(map, x, y, facing)
    U.wait(90)
  end
  local function objectsOf(def)
    local n = 0
    for _, o in ipairs(def.objects or {}) do
      if o.gleamingHouse and o.gleamingHouse ~= "gleaming_house:doll" then n = n + 1 end
    end
    return n
  end

  U.wait(60)
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_house
  if not ok(ex and ex.Basement and ex.basement, "the mod is loaded with its basement") then return finish() end
  local Room, Basement = ex.Room, ex.Basement
  if not game.save then U.newGame(game) U.wait(60) end
  world = game.world
  local data = game.data
  ok(world:mapIdByGroupMap(Basement.GROUP, Basement.MAP) == Basement.ID, "found by its group and number")
  local Mon = require("src.battle.gen2.Mon")
  local lead = Mon.new(data, "CYNDAQUIL", 30, {})
  Mon.stampOT(game.save, lead)
  game.save.party = { lead }
  game.save.pokedex = game.save.pokedex or { seen = {}, caught = {} }
  game.save.pokedex.seen = game.save.pokedex.seen or {}
  game.save.pokedex.seen.GEODUDE = true
  game.save.pokedex.seen.PIDGEY = true
  ex.setOwned(true)

  -- Down the stairs, nothing bought.
  at(Room.ID, Room.STAIRS.x, Room.STAIRS.y + 1, "up")
  U.hold(game, "up", 20)
  U.wait(150)
  ok(world.map.id == Basement.ID, "the room's stairs lead down (%s)", world.map.id)
  local def = data.gen2Maps[Basement.ID]
  ok(objectsOf(def) == 0, "no one in the basement yet")
  local dolls = {}
  for _, o in ipairs(def.objects or {}) do if o.doll then dolls[#dolls + 1] = o.doll end end
  ok(table.concat(dolls, ",") == "MACHOP,VOLTORB,GEODUDE,ODDISH", "Gleaming's dolls (%s)", table.concat(dolls, ","))
  -- Gleaming's posters and plant (src/BasementDecor.lua).
  local deco = data.gen2Tilesets[def.tileset].gleamingHouseBasement
  ok(deco and def.blocks[2] == deco.pikachu and def.blocks[5] == deco.clefairy and def.blocks[24] == deco.plant,
    "two posters and a plant")
  shot("bare")
  -- And up again.
  at(Basement.ID, Basement.STAIRS.x, Basement.STAIRS.y + 1, "up")
  U.hold(game, "up", 20)
  U.wait(150)
  ok(world.map.id == Room.ID, "the basement's stairs lead up (%s)", world.map.id)

  -- Bought, with eight badges.
  game.save.player = game.save.player or {}
  game.save.player.badges = {}
  for i = 1, 8 do game.save.player.badges[i] = true end
  for _, k in ipairs({ "record", "shop", "boutique", "dummy" }) do ex.markUpgrade(k, true) end
  at(Basement.ID, Basement.STAIRS.x, Basement.STAIRS.y + 1, "down")
  ok(objectsOf(def) == 2, "the clerk and the dummy (%d)", objectsOf(def))
  shot("bought")

  -- The record player: the room's radio asks RADIO or RECORD PLAYER.
  at(Room.ID, Room.RADIO.x, Room.RADIO.y + 1, "up")
  U.tap(game, "a") U.wait(40)
  ok(tapUntil(function() return top() and top().labels ~= nil end, 30), "the radio asks first")
  local labels = top() and top().labels or {}
  ok(labels[1] == "RADIO" and labels[2] == "RECORD PLAYER", "RADIO or RECORD PLAYER (%s)", table.concat(labels, ", "))
  shot("radio-menu")
  -- RADIO: the bedroom's radio.
  U.tap(game, "a") U.wait(60)
  local radioTop = topId()
  ok(not idle() and top() and top().labels == nil, "RADIO plays the radio (%s)", tostring(radioTop))
  shot("radio")
  tapUntil(idle, 120, "b")
  ok(idle(), "and closes")
  -- RECORD PLAYER: the list, a song.
  at(Room.ID, Room.RADIO.x, Room.RADIO.y + 1, "up")
  U.tap(game, "a") U.wait(40)
  tapUntil(function() return top() and top().labels ~= nil end, 30)
  U.tap(game, "down") U.wait(6)
  U.tap(game, "a") U.wait(40)
  ok(tapUntil(function() return top() and top().labels ~= nil and top().labels[1] == "HOUSE" end, 30),
    "the record player lists songs")
  shot("record-list")
  labels = top() and top().labels or {}
  ok(#labels > 90, "HOUSE then Crystal's songs (%d rows)", #labels)
  U.tap(game, "down") U.wait(6)
  U.tap(game, "down") U.wait(6)
  U.tap(game, "a") U.wait(60)
  shot("record-playing")
  tapUntil(idle, 60)
  local chosen = ex.services.state.record
  ok(chosen == 3, "the third row chosen (%s)", tostring(chosen))
  local label = data.audio.mapSongs[Basement.ID]
  ok(label ~= nil and label == data.audio.mapSongs[Room.ID], "the room and the basement play it (%s)", tostring(label))

  -- The clerk: face to face.
  at(Basement.ID, Basement.PEOPLE.shop.x, Basement.PEOPLE.shop.y + 1, "up")
  U.tap(game, "a") U.wait(40)
  ok(tapUntil(function() return top() and top().labels ~= nil end, 30), "the clerk talks")
  labels = top() and top().labels or {}
  ok(labels[1] == "RECOVERY" and labels[#labels] == "HELD ITEMS", "his rows (%s)", table.concat(labels, ", "))
  shot("clerk-rows")
  U.tap(game, "a") U.wait(40)
  ok(topId() == "Gen2MartMenu", "RECOVERY opens his mart (%s)", tostring(topId()))
  local mart = top()
  local potion
  for _, e in ipairs(mart.entries or {}) do if e.id == "POTION" then potion = e end end
  ok(potion and potion.price == data.items.POTION.price, "a POTION at the ROM's price (%s)",
    tostring(potion and potion.price))
  U.tap(game, "a") U.wait(20)
  shot("clerk-mart")
  tapUntil(function() return top() and top().labels ~= nil end, 40, "b")
  -- HELD ITEMS, the last row.
  for _ = 1, #labels do U.tap(game, "down") U.wait(4) end
  U.tap(game, "a") U.wait(40)
  mart = top()
  local claw
  for _, e in ipairs(mart.entries or {}) do if e.id == "QUICK_CLAW" then claw = e end end
  ok(claw and claw.price == 10000, "a QUICK CLAW at the BOUTIQUE's price (%s)", tostring(claw and claw.price))
  U.tap(game, "a") U.wait(20)
  shot("clerk-held")
  tapUntil(idle, 120, "b")
  ok(idle(), "the clerk says goodbye")

  -- The dummy.  The lead keeps one move that hits.
  for _, m in ipairs(lead.moves or {}) do
    local mdef = data.moves and data.moves[m.id]
    if mdef and (mdef.power or 0) > 0 then lead.moves = { m } break end
  end
  local before = { hp = lead.hp, pp = lead.moves and lead.moves[1] and lead.moves[1].pp }
  at(Basement.ID, Basement.PEOPLE.dummy.x, Basement.PEOPLE.dummy.y + 1, "up")
  U.tap(game, "a") U.wait(40)
  shot("dummy-hello")
  ok(tapUntil(function() return top() and top().labels ~= nil and top().labels[1] ~= "YES" end, 30),
    "YES: the dummy lists what you've seen")
  labels = top() and top().labels or {}
  ok(#labels == 2 and labels[1] == data.pokemon.PIDGEY.name, "in the Pokedex's order (%s)", table.concat(labels, ", "))
  shot("dummy-list")
  U.tap(game, "down") U.wait(6)
  U.tap(game, "a") U.wait(20)
  ok(tapUntil(function() return topId() == "Gen2BattleState" end, 200), "a battle against the dummy")
  local st = top()
  local b = st and st.battle
  ok(b and b.enemy and b.enemy.species == "GEODUDE" and b.enemy.level == 30, "Geodude at the party's level (%s %s)",
    tostring(b and b.enemy and b.enemy.species), tostring(b and b.enemy and b.enemy.level))
  ok(b and b.enemy.dvs.attack == 15 and b.enemy.dvs.special == 15, "DVs 15")
  -- Three turns of the first move.
  local Dummy = ex.Dummy
  local hits0, stills0 = Dummy.state.hits, Dummy.state.stills
  local turns0 = b and b.turn or 0
  local shotHit, shotStill = false, false
  local function says(word)
    local m = st.message
    if type(m) == "table" then m = table.concat(m, " ") end
    return type(m) == "string" and m:find(word, 1, true) ~= nil
  end
  for _ = 1, 600 do
    if not b or b.over or (b.turn or 0) >= turns0 + 3 then break end
    for _ = 1, 6 do
      U.wait(1)
      if not shotHit and says("damage") then shotHit = true U.wait(100) shot("dummy-hit") end
      if not shotStill and says("stands") then shotStill = true U.wait(100) shot("dummy-still") end
    end
    U.tap(game, "a")
  end
  U.wait(120)
  shot("dummy-battle")
  ok(b and (b.turn or 0) >= turns0 + 3 and not b.over, "three turns, the battle goes on")
  ok(b and b.enemy.hp == b.enemy.maxHp, "its HP filled again (%s/%s)", tostring(b and b.enemy.hp),
    tostring(b and b.enemy.maxHp))
  ok(Dummy.state.stills - stills0 >= 3, "it stood still each turn (%d)", Dummy.state.stills - stills0)
  ok(Dummy.state.hits - hits0 >= 1, "a damage line after a hit (%d, last %s)", Dummy.state.hits - hits0,
    tostring(Dummy.state.last))
  -- One hit that would knock it out.
  b.enemy.hp = 1
  local turns1 = b.turn or 0
  for _ = 1, 300 do
    if not b or b.over or (b.turn or 0) >= turns1 + 1 then break end
    U.tap(game, "a") U.wait(6)
  end
  U.wait(120)
  ok(b and not b.over and b.enemy.hp > 0, "a knock-out hit leaves it standing (turn %s, over %s, HP %s)",
    tostring(b and b.turn), tostring(b and b.over), tostring(b and b.enemy.hp))
  -- RUN: down, right, A from the battle menu.
  for _ = 1, 200 do
    if not b or b.over then break end
    if st.phase == "menu" then
      U.tap(game, "down") U.wait(6)
      U.tap(game, "right") U.wait(6)
      U.tap(game, "a") U.wait(30)
    else
      U.tap(game, "b") U.wait(6)
    end
  end
  tapUntil(idle, 200)
  ok(world.map.id == Basement.ID and idle(), "RUN leaves, back by the dummy")
  local now = game.save.party[1]
  ok(now.hp == before.hp and (not before.pp or now.moves[1].pp == before.pp), "the party as it was (PP %s -> %s)",
    tostring(before.pp), tostring(now.moves and now.moves[1] and now.moves[1].pp))
  finish()
end
