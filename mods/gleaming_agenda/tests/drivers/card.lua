-- Gleaming Agenda PR 2 in the real game: the AGENDA card in the Pokegear.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_pokegear gleaming_agenda" \
--     tools/driver.sh mods/gleaming_agenda/tests/drivers/card.lua
--
-- On a Tuesday with a few of Crystal's weekly things known and some offers
-- waiting: with Gleaming Pokegear, the dock has a fourth button, A on it
-- opens the AGENDA on Today, right turns to You, up and down move the
-- cursor, B goes home; right from the radio turns to the AGENDA. With
-- POKEGEAR CRYSTAL the card comes after the radio in Crystal's strip.
-- Shots in SHOT_DIR (agenda-<n>-<what>.png).
local U = require("tests.drivers.util")
local EngineFlags = require("src.core.gen2.EngineFlags")
local FlagIds = require("src.core.gen2.FlagIds")
local Clock = require("src.core.gen2.Clock")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[agenda] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[agenda] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local ex = loader.exports.gleaming_agenda
  if not ok(ex and ex.Card, "the AGENDA card is installed") then return finish() end
  local Card = ex.Card
  local world = game.world
  world:warpToMapId("GOLDENROD_CITY", 12, 20, "down")
  for _, n in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD",
      "ENGINE_JOEY_READY_FOR_REMATCH", "ENGINE_WADE_READY_FOR_REMATCH", "ENGINE_LIZ_READY_FOR_REMATCH",
      "ENGINE_BEVERLY_HAS_NUGGET", "ENGINE_KURT_MAKING_BALLS", "ENGINE_DAILY_BUG_CONTEST",
      "ENGINE_YANMA_SWARM" }) do
    world:setEngineFlag(EngineFlags.id(n), true)
  end
  local events = FlagIds.events(game.data.gen2Constants)
  for _, n in ipairs({ "EVENT_MET_TUSCANY_OF_TUESDAY", "EVENT_GAVE_KURT_BLU_APRICORN" }) do
    world.events:set(events[n], true)
  end
  game.save.swarmMaps = game.save.swarmMaps or {}
  game.save.swarmMaps.YANMA = "ROUTE_35"
  game.save.dailyFlags = game.save.dailyFlags or {}
  game.save.dailyFlags.swarm = true
  game.save.dayCare = game.save.dayCare or {}
  game.save.dayCare.hasEgg = true
  game.save.luckyNumber = 41207
  loader.modSave.gleaming_agenda = loader.modSave.gleaming_agenda or {}
  loader.modSave.gleaming_agenda.visited = { GOLDENROD_UNDERGROUND = true, RADIO_TOWER_1F = true }
  Clock.setWeekday(game.save, 2)
  Clock.setTime(game.save, 14, 5)

  local function open()
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.wait(1)
    end
    game:openStartMenuItem("pokegear")
    for _ = 1, 180 do
      local top = game.stack:top()
      if top and top.screenId == "Gen2Pokegear" then
        U.wait(20)
        return top
      end
      U.wait(1)
    end
    return nil
  end
  local function closeAll()
    for _ = 1, 10 do
      local top = game.stack:top()
      if not (top and top.screenId == "Gen2Pokegear") then return end
      U.tap(game, "b")
      U.wait(8)
    end
  end
  local function cardId(gear) return gear:card() and gear:card().id end
  local n = 0
  local function shot(what)
    n = n + 1
    U.wait(6)
    U.still(game, ("%s/agenda-%d-%s.png"):format(out, n, what))
  end
  local function press(btn, wait)
    U.tap(game, btn)
    U.wait(wait or 6)
  end
  local function texts(rows)
    local t = {}
    for i, r in ipairs(rows or {}) do t[i] = r.title end
    return table.concat(t, ", ")
  end

  -- With Gleaming Pokegear.
  local gear = open()
  if not ok(gear ~= nil, "the Pokegear opened") then return finish() end
  ok(#gear.cards == 5 and gear.cards[5].id == "agenda", "five cards, the AGENDA last (%d)", #gear.cards)
  for _ = 1, 3 do press("right") end
  ok(gear.gleamingDock == "agenda", "the dock's fourth button (%s)", tostring(gear.gleamingDock))
  shot("home")
  press("a")
  ok(cardId(gear) == "agenda", "A opens the AGENDA (%s)", tostring(cardId(gear)))
  local d0 = Card.drawn.card
  U.wait(10)
  ok(Card.drawn.card > d0, "the card is drawn")
  ok(Card.last and Card.last.page == "today", "on Today: %s", Card.last and texts(Card.last.rows) or "?")
  shot("today")
  press("down")
  press("down")
  ok(Card.state(gear).cursor == 3, "down moves the cursor (%d)", Card.state(gear).cursor)
  shot("today-cursor")
  press("right")
  U.wait(6)
  ok(Card.last.page == "you", "right: You: %s", texts(Card.last.rows))
  ok(Card.last.head.right ~= nil, "the head counts what is left (%s)", tostring(Card.last.head.right))
  shot("you")
  -- Week: today first, the days on with right, back to You from Monday.
  press("right", 12)
  ok(Card.last.page == "week" and Card.state(gear).day == 2, "right: Week, on Tuesday (%s)",
    tostring(Card.state(gear).day))
  ok(#Card.last.rows > 0, "Tuesday's lines: %s", texts(Card.last.rows))
  local dots = Card.last.week and Card.last.week.dots or {}
  ok((dots[2] or 0) == #Card.last.rows, "Tuesday's dots count its lines (%s)", tostring(dots[2]))
  shot("week")
  press("right")
  press("right")
  ok(Card.state(gear).day == 4 and Card.last.day.when == "In 2 days", "right twice: Thursday, %s",
    tostring(Card.last.day and Card.last.day.when))
  ok(#Card.last.rows > 0, "Thursday's lines: %s", texts(Card.last.rows))
  shot("week-thursday")
  for _ = 1, 3 do press("left") end
  ok(Card.state(gear).day == 1, "left: back to Monday")
  press("left")
  ok(Card.state(gear).page == "you", "left from Monday: You")
  press("left")
  ok(Card.state(gear).page == "today", "left: back to Today")
  -- TO DO: the done rows hidden, kept in the mod's save.
  local all = #Card.last.rows
  press("select")
  U.wait(6)
  ok(loader.modSave.gleaming_agenda.filter == "todo", "SELECT: TO DO, in the save")
  ok(#Card.last.rows == all - 1 and Card.last.rows[1].title ~= "Bug Contest",
    "the entered contest hidden: %s", texts(Card.last.rows))
  ok(Card.last.head.todo, "the head says it (%s)", tostring(Card.last.head.right))
  shot("today-todo")
  press("select")
  U.wait(6)
  ok(#Card.last.rows == all, "SELECT again: ALL (%d)", #Card.last.rows)
  press("left")
  ok(cardId(gear) == "radio", "left from Today: the radio (%s)", tostring(cardId(gear)))
  press("right")
  ok(cardId(gear) == "agenda", "right from the radio: the AGENDA (%s)", tostring(cardId(gear)))
  press("b")
  ok(cardId(gear) == "clock" and gear.gleamingDock == "agenda", "B: home, the cursor on the AGENDA")
  -- A on a row with a place: the map card there, with the day's marks.
  press("a", 10)
  local st = Card.state(gear)
  st.page, st.cursor, st.top = "today", 2, 1
  U.wait(6)
  ok(Card.last.rows[2] and Card.last.rows[2].title == "Tuscany", "Tuscany picked")
  local m0 = Card.drawn.marks
  press("a", 12)
  ok(cardId(gear) == "map" and Card.opened == "ROUTE_29", "A: the map, on Route 29 (%s, %s)",
    tostring(cardId(gear)), tostring(Card.opened))
  local mk = gear.mapLandmark and gear:mapLandmark()
  ok(mk and tostring(mk.name):upper():find("29"), "the map's cursor on Route 29 (%s)", tostring(mk and mk.name))
  ok(Card.drawn.marks > m0, "the marks are drawn on the map")
  local icons = {}
  for _, m in ipairs(Card.marks or {}) do icons[#icons + 1] = m.icon .. "@" .. m.map end
  ok(#icons >= 3, "the day's marks: %s", table.concat(icons, ", "))
  local contest = false
  for _, m in ipairs(Card.marks or {}) do if m.icon == "contest" then contest = true end end
  ok(not contest, "no mark for the contest already entered")
  shot("map-marks")
  press("b")
  closeAll()

  -- POKEGEAR CRYSTAL.
  loader.modOptions.gleaming_pokegear = loader.modOptions.gleaming_pokegear or {}
  loader.modOptions.gleaming_pokegear.gear = "crystal"
  gear = open()
  if gear then
    for _ = 1, 4 do press("right") end
    ok(cardId(gear) == "agenda", "Crystal's strip: right four times reaches the AGENDA (%s)", tostring(cardId(gear)))
    shot("crystal-strip")
    if gear.mode ~= "card" then press("a") end
    U.wait(6)
    shot("crystal-today")
    ok(Card.drawn.strip > 0, "the calendar in Crystal's strip")
    press("right")
    press("right")
    ok(Card.last.page == "week", "Crystal's: Week too")
    shot("crystal-week")
    press("b")
    closeAll()
    gear = open()
    press("right", 12)
    ok(cardId(gear) == "map", "Crystal's map (%s)", tostring(cardId(gear)))
    U.wait(6)
    ok(#(Card.marks or {}) >= 3, "the marks on Crystal's map (%d)", #(Card.marks or {}))
    shot("crystal-map")
    press("b")
    ok(gear.mode == "strip", "B: back to the strip (%s)", tostring(gear.mode))
    closeAll()
  end
  ok(Card.failed == nil, "nothing failed (%s)", tostring(Card.failed))
  finish()
end
