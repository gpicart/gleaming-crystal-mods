-- Gleaming Celebi, PR 4: the cave under Tohjo Falls and Giovanni's battle,
-- in the real game from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_celebi/tests/drivers/cave.lua
--
-- With Gleaming Rivals too (DRIVER_MODS="gleaming_celebi gleaming_rivals"),
-- Kris comes along and speaks after the win.  At the Ilex Forest shrine,
-- with a Celebi leading and the ball placed:
--   * the cave is registered: Crystal's cave tiles, no warps, no way out;
--   * the radio is a sprite of its own, its sheet made from the bedroom
--     radio's tiles (not blank);
--   * Giovanni's class is in the game, with Crystal's executive's picture,
--     and his team is Nidoking 42, Murkrow 43, Nidoqueen 46, Kangaskhan 40;
--   * the trip: Route 22, then the cave: Giovanni, the radio
--     (cave-1-radio.png), he turns (cave-2-seen.png), the battle
--     (cave-3-battle.png);
--   * lost: his line, back at the shrine, the party healed, the save's trip
--     "lost", the trip still open;
--   * won (second trip): his line (cave-4-won.png), Kris's line with
--     Gleaming Rivals, back at the shrine, trip "won", the trip shut.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[cave] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[cave] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local texts = {}
  local newBox = TextBox.new
  TextBox.new = function(g, text, ...)
    texts[#texts + 1] = tostring(text)
    return newBox(g, text, ...)
  end
  local function since(n)
    local t = {}
    for i = n + 1, #texts do t[#t + 1] = (texts[i]:gsub("[\n\v\f]", " ")) end
    return t
  end
  local function has(list, pattern)
    for _, s in ipairs(list) do
      if s:lower():find(pattern:lower(), 1, true) then return true end
    end
    return false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_celebi
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_celebi
  local Cave, Giovanni = exports.Cave, exports.Giovanni
  local withRivals = loader.mods.gleaming_rivals ~= nil and loader.mods.gleaming_rivals.state == "loaded"
  print("[cave] Gleaming Rivals: " .. (withRivals and "installed" or "not installed"))

  -- ------------------------------------------------------------ the map
  local cave = data.gen2Maps[Cave.ID]
  local caveId = tostring(exports.cave and exports.cave.id)
  if not ok(exports.cave ~= nil and cave ~= nil, "the cave is registered (%s)", caveId) then return finish() end
  ok(cave.tileset == "TILESET_CAVE" and cave.width == Cave.WIDTH and cave.height == Cave.HEIGHT,
    "Crystal's cave tiles, %dx%d", cave.width, cave.height)
  ok(#(cave.warps or {}) == 0 and next(cave.connections or {}) == nil, "no warp and no connection: no way out by foot")
  ok(cave.landmark == data.gen2Maps.TOHJO_FALLS.landmark and cave.palette == data.gen2Maps.TOHJO_FALLS.palette,
    "Tohjo Falls' sign and colours")
  local radio = data.gen2Sprites[Cave.RADIO.name]
  ok(radio ~= nil and radio.image == Cave.RADIO.image, "the radio's sprite is in the game")
  local Assets = require("src.render.Assets")
  local sheet = Assets.imageData(Cave.RADIO.image)
  local dark = 0
  for y = 0, 15 do for x = 0, 15 do
    local r = sheet:getPixel(x, y)
    if r < 0.1 then dark = dark + 1 end
  end end
  ok(dark > 40, "the radio's sheet is the bedroom radio's tiles (%d black pixels)", dark)

  -- ------------------------------------------------------------ Giovanni
  local class = data.trainers.classes[Giovanni.CLASS]
  ok(class ~= nil and class.pic ~= nil and class.pic == data.gen2MenuGfx.battleHud.trainerPics[Giovanni.PIC],
    "Giovanni's class, with the executive's picture")

  -- ------------------------------------------------------------ the shrine
  local shrine
  for _, b in ipairs(data.gen2Maps.ILEX_FOREST.bgEvents or {}) do
    if b.kind == 1 then shrine = b end
  end
  local p = world.player
  local function idle()
    return not (world.vm and world.vm:running()) and game.stack:top() == game.overworld and not world:busy()
  end
  local modSave = exports.store()
  modSave:set("placed", true)

  local shots, seenTeam, battled = {}, nil, false
  local function shotOnce(name)
    if shots[name] then return end
    shots[name] = true
    U.wait(45)
    U.shot(game, out .. "/" .. name)
  end
  -- The whole trip, A pressed through.  `mode` "lose" or "win".
  local function trip(mode)
    world:warpToMapId("ILEX_FOREST", shrine.x, shrine.y + 1, "up")
    U.wait(200)
    if p.facing ~= "up" then U.tap(game, "up") U.wait(20) end
    local n = #texts
    U.tap(game, "a")
    U.wait(30)
    local inCave = false
    for _ = 1, 3000 do
      if idle() and world.map.id == "ILEX_FOREST" and #texts > n + 3 then break end
      local lines = since(n)
      if world.map.id == Cave.ID then
        inCave = true
        if has(lines, "Kzzt") then shotOnce("cave-1-radio.png") end
        if has(lines, "Those eyes") then shotOnce("cave-2-seen.png") end
        if mode == "win" and has(lines, "My road") then shotOnce("cave-4-won.png") end
      end
      local top = game.stack:top()
      local b = top and (top.battle or top.core)
      if type(b) == "table" and b.enemyParty then
        battled = true
        if not seenTeam then
          seenTeam = {}
          for i, m in ipairs(b.enemyParty) do seenTeam[i] = tostring(m.species) .. " " .. tostring(m.level) end
          shotOnce("cave-3-battle.png")
        end
        if mode == "win" then
          -- His whole team down at once: the next hit ends the battle.
          for _, m in ipairs(b.enemyParty or {}) do m.hp = 0 end
          if b.enemy then b.enemy.hp = 0 end
        else
          if b.player and (b.player.hp or 0) > 1 then b.player.hp = 1 end
          if b.enemy and b.enemy.maxHp then b.enemy.hp = b.enemy.maxHp end
        end
      end
      U.tap(game, "a")
      U.wait(10)
    end
    U.wait(60)
    local top = game.stack:top()
    print(("[cave] after the trip: map %s, overworld on top %s, script %s"):format(tostring(world.map.id),
      tostring(top == game.overworld), tostring(world.vm and world.vm:running())))
    return since(n), inCave
  end

  -- ------------------------------------------------------------ lost
  local celebi = Mon.new(data, "CELEBI", 30)
  Mon.stampOT(save, celebi)
  save.party = { celebi }
  exports.setTrip(nil)
  ok(exports.tripOpen() == true, "the trip is open")
  local lines, inCave = trip("lose")
  print("[cave] lines: " .. table.concat(lines, " | "))
  ok(inCave, "after Route 22, the cave")
  ok(has(lines, "TEAM ROCKET is") and has(lines, "Kzzt") and has(lines, "still call") and has(lines, "Those eyes"),
    "Route 22, then the radio, Giovanni alone, Giovanni turning")
  ok(battled, "the battle with Giovanni")
  local team = table.concat(seenTeam or {}, ", ")
  ok(team:find("NIDOKING 42", 1, true) and team:find("MURKROW 43", 1, true) and team:find("NIDOQUEEN 46", 1, true)
    and team:find("KANGASKHAN 40", 1, true), "his team: %s", team)
  ok(has(lines, "no threat"), "lost: his line after")
  ok(world.map.id == "ILEX_FOREST" and p.cellX == shrine.x and p.cellY == shrine.y + 1,
    "lost: back at the shrine (%s %s,%s)", tostring(world.map.id), tostring(p.cellX), tostring(p.cellY))
  ok(save.party[1].hp == save.party[1].maxHp, "lost: the party healed (%s/%s)", tostring(save.party[1].hp),
    tostring(save.party[1].maxHp))
  ok(exports.trip() == "lost" and exports.tripOpen() == true, "lost: trip %s, still open", tostring(exports.trip()))
  ok(not has(lines, "changed the past"), "lost: Kris says nothing")
  U.shot(game, out .. "/cave-5-back.png")

  -- ------------------------------------------------------------ won
  -- Celebi alone: with a second Pokemon, A at "switch?" opens the party.
  save.party = { celebi }
  battled, seenTeam = false, nil
  lines = trip("win")
  print("[cave] lines: " .. table.concat(lines, " | "))
  ok(battled, "won: the battle again")
  ok(has(lines, "My road"), "won: he will not answer the call")
  if withRivals then
    ok(has(lines, "changed the past"), "won: Kris speaks")
  else
    ok(not has(lines, "changed the past"), "won: without Gleaming Rivals, no Kris")
  end
  ok(world.map.id == "ILEX_FOREST", "won: back at the shrine (%s)", tostring(world.map.id))
  ok(exports.trip() == "won" and exports.tripOpen() == false and exports.stage() == "done",
    "won: trip %s, shut, stage %s", tostring(exports.trip()), tostring(exports.stage()))
  return finish()
end
