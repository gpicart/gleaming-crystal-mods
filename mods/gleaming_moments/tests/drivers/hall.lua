-- Gleaming Moments' Hall of Fame in the real game: the induction and the
-- PC's viewer.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moments/tests/drivers/hall.lua
--   (VERSION=gold GOLD_ROM=... for Gold)
--
-- Checks: two inductions (six Pokemon, then three) are drawn on the stage
-- with each Pokemon's card ("1/6"), end on the team's photo with its kept
-- caption, which stays up until A; the viewer opens on the newest team's
-- photo, A walks its Pokemon and comes back to the photo, right goes to
-- the older team, B leaves.  With MOMENTS CRYSTAL nothing of it is drawn.
-- Shots in SHOT_DIR (hall-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")
local Core = require("src.core.gen2.HallOfFame")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[hall] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[hall] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader.exports.gleaming_moments
  if not ok(exports ~= nil and exports.installed(), "the mod is in place") then return finish() end
  local world, data, save = game.world, game.data, game.save
  local function setMoments(value)
    loader.modOptions.gleaming_moments = loader.modOptions.gleaming_moments or {}
    loader.modOptions.gleaming_moments.moments = value
  end
  local function mk(sp, lv, nick)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    m.nickname = nick
    return m
  end
  world:warpToMapId("NEW_BARK_TOWN", 10, 10, "down")
  U.wait(120)
  save.player = save.player or {}
  save.player.badges = { true, true, true, true, true, true, true, true }
  save.playTime = { hours = 31, minutes = 7 }
  save.pokedex = save.pokedex or {}
  save.pokedex.caught = save.pokedex.caught or {}
  for i, sp in ipairs({ "TYPHLOSION", "AMPHAROS", "SKARMORY", "TYRANITAR", "LAPRAS", "ESPEON", "PIDGEY" }) do
    save.pokedex.caught[sp] = i > 0
  end

  local n = 0
  local function still(name)
    n = n + 1
    U.still(game, ("%s/hall-%d-%s.png"):format(out, n, name))
  end
  local function top() return game.stack:top() end
  local function drawn() return exports.drawn() end
  -- Presses `key` (once every 40 frames: the viewer takes no key while a
  -- picture animates) until `done()`, at most `tries` times.
  local function pressUntil(key, done, tries)
    for _ = 1, tries or 10 do
      if done() then return true end
      U.tap(game, key)
      U.wait(40)
    end
    return done()
  end

  local function induct(party, shots)
    save.party = party
    local entry = Core.induct(save, party)
    local base = top()
    local hof = Screens.push(game, "Gen2HallOfFame", { save = save, mode = "induct", entry = entry,
      text = world.text, onDone = function() game.stack:pop() end })
    local seen, frame, photoAt = {}, 0, nil
    while top() ~= base and frame < 12000 do
      frame = frame + 1
      local key = tostring(hof.phase) .. ":" .. tostring(hof.index)
      if not seen[key] then
        seen[key] = frame
        if shots and key == "backpic:1" then U.wait(20) still("induct-slide") end
        if shots and key == "display:1" then U.wait(30) still("induct-card-1") end
        if shots and key == "display:2" then U.wait(30) still("induct-card-2") end
        if shots and key:match("^playerFront") then U.wait(84) still("induct-player") end
      end
      if hof.phase == "player" then
        photoAt = photoAt or frame
        if frame - photoAt == 60 and shots then still("induct-photo") end
        if frame - photoAt >= 60 and (frame - photoAt) % 30 == 0 then U.tap(game, "a") end
      end
      U.wait(1)
    end
    ok(top() == base, "the induction ended (%d frames)", frame)
    return entry, photoAt and frame - photoAt or nil
  end

  setMoments("gleaming")
  local before = drawn()
  local team = { mk("TYPHLOSION", 52, "BLAZE"), mk("AMPHAROS", 50), mk("SKARMORY", 49), mk("TYRANITAR", 55),
    mk("LAPRAS", 50), mk("ESPEON", 51) }
  team[3].shiny = true
  local first, held = induct(team, true)
  local after = drawn()
  ok(after.hall > before.hall, "the stage was drawn (%d)", after.hall - before.hall)
  ok(after.hallCard > before.hallCard, "each Pokemon's card (%d)", after.hallCard - before.hallCard)
  ok(after.hallPhoto > before.hallPhoto, "the team's photo (%d)", after.hallPhoto - before.hallPhoto)
  ok(held ~= nil and held >= 60, "the photo stayed up until A (%s frames)", tostring(held))
  local photo = exports.lastHall().photo
  ok(photo ~= nil and photo.hours == 31 and photo.badges == 8, "the caption: 31 hours, 8 badges")
  ok(first ~= nil and first.winCount ~= nil, "the first team is No.%s", tostring(first and first.winCount))

  save.playTime = { hours = 40, minutes = 30 }
  induct({ mk("FERALIGATR", 60), mk("PIKACHU", 40), mk("DRAGONITE", 62) }, false)
  ok(Core.teamCount(save) >= 2, "two teams in the roster")

  -- The viewer.
  local base = top()
  local view = Screens.push(game, "Gen2HallOfFame", { save = save, mode = "view",
    onDone = function() game.stack:pop() end })
  U.wait(30)
  ok(view.phase == "gleamingPhoto" and view.team == 1, "the viewer opens on the newest team's photo")
  ok(exports.lastHall().photo and exports.lastHall().photo.hours == 40, "with its own caption (40 hours)")
  still("viewer-photo")
  pressUntil("a", function() return view.phase == "display" end)
  ok(view.phase == "display" and view.index == 1, "A: its first Pokemon")
  U.wait(60)
  still("viewer-card")
  local walked = pressUntil("a", function() return view.phase == "gleamingPhoto" end, 20)
  ok(walked and view.team == 1, "after its last, the photo again")
  pressUntil("right", function() return view.team == 2 end)
  U.wait(10)
  ok(view.team == 2 and view.phase == "gleamingPhoto", "right: the older team's photo")
  ok(exports.lastHall().photo and exports.lastHall().photo.hours == 31, "with its caption (31 hours)")
  still("viewer-older")
  pressUntil("b", function() return top() == base end)
  ok(top() == base, "B leaves")

  -- MOMENTS CRYSTAL.
  setMoments("crystal")
  before = drawn()
  local crystal = Screens.push(game, "Gen2HallOfFame", { save = save, mode = "view",
    onDone = function() game.stack:pop() end })
  U.wait(30)
  ok(crystal.phase == "display", "MOMENTS CRYSTAL: Crystal's viewer")
  still("viewer-crystal")
  U.tap(game, "b")
  U.wait(30)
  after = drawn()
  ok(after.hall == before.hall and after.hallPhoto == before.hallPhoto, "nothing of the mod drawn")
  setMoments("gleaming")
  finish()
end
