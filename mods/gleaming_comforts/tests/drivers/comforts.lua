-- Gleaming Comforts PR 1 in the real game: Crystal from the player's own
-- ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/comforts.lua
--
-- Checks, with the buttons:
--   * REPEL AGAIN: a Repel wears off on a real step; the question names the
--     kind used last, YES uses one (the steps, the bag), NO and the row OFF
--     use none, an empty bag asks nothing.
--   * QUICK HEAL: Cherrygrove's nurse, talked to across the counter: ON
--     heals with one line and no question; OFF is Crystal's nurse (the
--     greeting, YES/NO, the goodbye).
--   * RIDE MUSIC: the bike's and the water's songs ON, the map's song OFF.
-- Screenshots in SHOT_DIR (comforts-1-repel.png, comforts-2-nurse.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")
local Music = require("src.core.Music")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[comforts] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[comforts] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  -- Every text box the game opens, in order.
  local texts = {}
  local newBox = TextBox.new
  TextBox.new = function(g, text, ...)
    texts[#texts + 1] = tostring(text)
    return newBox(g, text, ...)
  end
  local function since(n)
    local t = {}
    for i = n + 1, #texts do t[#t + 1] = texts[i]:gsub("\n", " ") end
    return t
  end
  local function has(list, pattern)
    for _, s in ipairs(list) do
      if s:find(pattern) then return true end
    end
    return false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_comforts
  local function setOption(key, value)
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end

  local mon = Mon.new(data, "TYPHLOSION", 30)
  Mon.stampOT(save, mon)
  save.party = { mon }

  -- Press A until no box and no script is left.
  local function settle(limit)
    for _ = 1, limit or 60 do
      if not (world.vm and world.vm:running()) and game.stack:top() == game.overworld then break end
      U.tap(game, "a")
      U.wait(12)
    end
    U.wait(20)
  end

  -- ------------------------------------------------------------ REPEL AGAIN
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  save.inventory = save.inventory or {}
  save.inventory.REPEL, save.inventory.SUPER_REPEL = 3, 2
  save.repelSteps = 0
  ok(world:useRepel("SUPER_REPEL") == "repel_used" and save.repelSteps == 200, "a SUPER REPEL used from the bag")

  -- One step left, then a real step to the left.
  local function wearOff()
    save.repelSteps = 1
    local n = #texts
    U.hold(game, "left", 20)
    U.wait(40)
    return n
  end

  local n = wearOff()
  local question
  for _ = 1, 20 do
    question = since(n)[2]
    if question then break end
    U.tap(game, "a")
    U.wait(20)
  end
  ok(since(n)[1] and since(n)[1]:find("wore off") ~= nil, "the step wears it off: %s", tostring(since(n)[1]))
  ok(question == "Use another SUPER REPEL?", "the question names the kind used last: %s", tostring(question))
  U.wait(150)
  U.shot(game, out .. "/comforts-1-repel.png")
  U.tap(game, "a")   -- YES
  U.wait(30)
  settle()
  ok(save.repelSteps == 200 and save.inventory.SUPER_REPEL == 0 or save.inventory.SUPER_REPEL == nil,
    "YES: a SUPER REPEL's 200 steps (%s), none left in the bag (%s)", tostring(save.repelSteps),
    tostring(save.inventory.SUPER_REPEL))
  ok(has(since(n), "used the"), "and the bag's line")

  n = wearOff()
  for _ = 1, 20 do
    if since(n)[2] then break end
    U.tap(game, "a")
    U.wait(20)
  end
  ok(since(n)[2] == "Use another REPEL?", "none of it left: the weakest kind (%s)", tostring(since(n)[2]))
  U.wait(60)
  U.tap(game, "down")
  U.wait(10)
  U.tap(game, "a")   -- NO
  U.wait(30)
  settle()
  ok(save.repelSteps == 0 and save.inventory.REPEL == 3, "NO: nothing used (%s steps, %s REPEL)",
    tostring(save.repelSteps), tostring(save.inventory.REPEL))

  setOption("repelAgain", false)
  n = wearOff()
  settle()
  ok(#since(n) == 1 and save.inventory.REPEL == 3 and save.repelSteps == 0,
    "REPEL AGAIN OFF: Crystal's line alone (%d boxes)", #since(n))
  setOption("repelAgain", true)

  save.inventory.REPEL = nil
  n = wearOff()
  settle()
  ok(#since(n) == 1, "an empty bag: Crystal's line alone (%d boxes)", #since(n))

  -- ------------------------------------------------------------- QUICK HEAL
  ok(exports.quickHealReady(), "the nurse's short list is in place")
  local function talkToNurse()
    world:warpToMapId("CHERRYGROVE_POKECENTER_1F", 3, 3, "up")
    U.wait(200)
    mon.hp = 1
    local m = #texts
    U.tap(game, "a")
    U.wait(30)
    return m
  end

  setOption("quickHeal", true)
  n = talkToNurse()
  local shot = false
  for _ = 1, 60 do
    if not shot and has(since(n), "healed") then
      U.wait(150)
      U.shot(game, out .. "/comforts-2-nurse.png")
      shot = true
    end
    if not (world.vm and world.vm:running()) and game.stack:top() == game.overworld then break end
    U.tap(game, "a")
    U.wait(15)
  end
  local quick = since(n)
  ok(mon.hp == mon.maxHp, "QUICK HEAL ON: healed (%d/%d)", mon.hp, mon.maxHp)
  ok(#quick == 1 and quick[1]:find("fully healed") ~= nil, "with one line: %s", table.concat(quick, " | "))

  setOption("quickHeal", false)
  n = talkToNurse()
  settle(80)
  local crystal = since(n)
  ok(mon.hp == mon.maxHp, "OFF: Crystal's nurse heals too (%d/%d)", mon.hp, mon.maxHp)
  ok(#crystal >= 3 and has(crystal, "CENTER") and has(crystal, "Shall we heal"),
    "with Crystal's lines (%d): %s", #crystal,
    table.concat(crystal, " | "))

  -- ------------------------------------------------------------- RIDE MUSIC
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local mapSong = Music.current()
  ok(mapSong ~= nil and mapSong ~= "Music_Bicycle", "Route 29's song: %s", tostring(mapSong))
  local function ride(on)
    setOption("rideMusic", on)
    world:playBikeMusic()
    local bike = Music.current()
    Music.playMap(data, "ROUTE_29", nil, false, nil, mapSong)
    Music.playMap(data, "ROUTE_29", nil, true, nil, mapSong)
    local surf = Music.current()
    Music.playMap(data, "ROUTE_29", nil, false, nil, mapSong)
    return bike, surf
  end
  local bike, surf = ride(true)
  ok(bike == "Music_Bicycle" and surf ~= mapSong, "RIDE MUSIC ON: the bike's song (%s), the water's (%s)",
    tostring(bike), tostring(surf))
  bike, surf = ride(false)
  ok(bike == mapSong and surf == mapSong, "OFF: the map's song on both (%s, %s)", tostring(bike), tostring(surf))

  -- Through the bag: the bike itself, OFF.
  save.inventory.BICYCLE = 1
  ok(world:useBike("BICYCLE") == "bike_on", "on the bike")
  settle()
  ok(Music.current() == mapSong, "and the map's song keeps playing (%s)", tostring(Music.current()))

  TextBox.new = newBox
  finish()
end
