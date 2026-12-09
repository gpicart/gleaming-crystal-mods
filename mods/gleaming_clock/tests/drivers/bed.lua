-- Gleaming Clock PR 2 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_clock \
--     tools/driver.sh mods/gleaming_clock/tests/drivers/bed.lua
--
-- Checks: the bed's two tiles are on the player's room; A on the bed asks
-- "Sleep until…" with MORNING / DAY / NIGHT / CANCEL; NIGHT at 15:00 wakes
-- at 20:00 the same day; MORNING at 20:00 wakes at 6:00 the next day (a
-- new day: clock.day_changed and Crystal's daily reset); NIGHT at night
-- answers "It's already night!" and moves nothing; CANCEL moves nothing;
-- the party is not healed.  Mom's script plays through with the
-- POKEGEAR and no weekday wheel or daylight saving question.  Screenshots in
-- SHOT_DIR (bed-*.png).
local U = require("tests.drivers.util")
local Clock = require("src.core.gen2.Clock")
local ScriptMenu = require("src.ui.gen2.ScriptMenu")
local InitClock = require("src.ui.gen2.InitClock")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[bed] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[bed] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_clock
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s)", tostring(entry and entry.state))
  local exports = loader.exports.gleaming_clock
  if not (game.save and game.world) then U.newGame(game) end
  U.wait(30)
  local world, save, data = game.world, game.save, game.data
  if not ok(world and world.map and save, "the Crystal world booted") then return finish() end

  local bed = 0
  for _, ev in ipairs((data.gen2Maps.PLAYERS_HOUSE_2F or {}).bgEvents or {}) do
    if ev.gleamingClock then bed = bed + 1 end
  end
  ok(bed == 2, "the bed's two tiles are on the player's room (%d)", bed)

  save.party = { Mon.new(data, "CYNDAQUIL", 10) }
  Mon.stampOT(save, save.party[1])
  save.party[1].hp = 1

  local function idle()
    for _ = 1, 600 do
      if world.vm == nil or not world:busy() then
        if game.stack:top() == game.overworld then return true end
      end
      U.wait(1)
    end
    return false
  end

  -- A on the bed, then `downs` presses and A (or B with downs = "B").
  local function sleep(downs, shot)
    world:warpToMapId("PLAYERS_HOUSE_2F", 1, 4, "left")
    U.wait(60)
    U.tap(game, "a")
    local menu
    for _ = 1, 300 do
      local top = game.stack:top()
      if getmetatable(top) == ScriptMenu then menu = top break end
      U.wait(1)
    end
    if not menu then return false end
    if shot then U.shot(game, out .. "/bed-1-menu.png") end
    if downs == "B" then
      U.tap(game, "b")
    else
      for _ = 1, downs do U.tap(game, "down") U.wait(4) end
      U.tap(game, "a")
    end
    U.wait(150)
    return menu
  end
  local function closeText(shot)
    if shot then U.shot(game, out .. shot) end
    for _ = 1, 10 do
      if idle() then break end
      U.tap(game, "a")
      U.wait(20)
    end
  end

  local changed = {}
  loader.events:on("clock.day_changed", function(p) changed[#changed + 1] = p end)

  Clock.setTime(save, 15, 0)
  local day = exports.day()
  local menu = sleep(2, true)
  ok(menu and #menu.items == 4 and menu.items[1] == "MORNING" and menu.items[4] == "CANCEL",
    "A on the bed: MORNING / DAY / NIGHT / CANCEL")
  closeText("/bed-2-night.png")
  ok(Clock.hour(save) == 20 and exports.day() == day, "NIGHT at 15:00: 20:%02d the same day (%d:%02d, day %+d)",
    Clock.minute(save), Clock.hour(save), Clock.minute(save), exports.day() - day)
  ok(save.party[1].hp == 1, "the party is not healed")

  sleep(0)
  closeText("/bed-3-morning.png")
  ok(Clock.hour(save) == 6 and exports.day() == day + 1, "MORNING at 20:00: 6:00 the next day (%d:%02d, day %+d)",
    Clock.hour(save), Clock.minute(save), exports.day() - day)
  ok(#changed == 1 and changed[1].reason == "rollover", "clock.day_changed once (%d)", #changed)

  Clock.setTime(save, 21, 0)
  sleep(2)
  closeText("/bed-4-already.png")
  ok(Clock.hour(save) == 21 and exports.day() == day + 1, "NIGHT at 21:00: it's already night, nothing moves")

  sleep("B")
  closeText()
  ok(Clock.hour(save) == 21 and exports.day() == day + 1, "B on the menu: nothing moves")

  -- Mom's script: find it and play it through, answering YES.
  local momKey
  for k, list in pairs(data.gen2Scripts) do
    if type(list) == "table" and list.gleamingClock and list[1] and list[1].op == "opentext" then momKey = k end
  end
  ok(momKey ~= nil, "Mom's script was changed (%s)", tostring(momKey))
  if momKey then
    world:warpToMapId("PLAYERS_HOUSE_1F", 8, 4, "left")
    U.wait(60)
    world.queuedScript = momKey
    local sawWheel = false
    for _ = 1, 200 do
      U.wait(10)
      local top = game.stack:top()
      if getmetatable(top) == InitClock then sawWheel = true end
      if idle() then break end
      U.tap(game, "a")
    end
    U.shot(game, out .. "/bed-5-mom.png")
    ok(not sawWheel, "Mom puts up no weekday wheel")
    ok(save.rtc == nil or save.rtc.dst == nil, "and asks nothing about daylight saving")
    ok(idle(), "her script ends")
  end
  finish()
end
