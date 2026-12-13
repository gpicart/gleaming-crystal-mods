-- Gleaming Agenda PR 6 in the real game: the GUIDE page and the calls.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_pokegear gleaming_agenda \
--     gleaming_rivals gleaming_rematch gleaming_records gleaming_clock" \
--     tools/driver.sh mods/gleaming_agenda/tests/drivers/guide.lua
--
-- The AGENDA's GUIDE: right from Week's Sunday, the entries (the AGENDA's
-- own first), A opens one, right and A turn its screens, B closes it.  The
-- calls: with Kris's number held, on a route, the gym leaders' call (Red
-- beaten) rings once in Kris's name and is told; it does not ring again.
-- Shots in SHOT_DIR (guide-<n>-<what>.png).
local U = require("tests.drivers.util")
local Phone = require("src.core.gen2.Phone")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[guide] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[guide] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(what)
    n = n + 1
    U.wait(6)
    U.shot(game, ("%s/guide-%d-%s.png"):format(out, n, what))
  end
  local function press(btn, wait)
    U.tap(game, btn)
    U.wait(wait or 6)
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local ex = loader.exports.gleaming_agenda
    local rivals = loader.exports.gleaming_rivals
    if not ok(ex and ex.Card and rivals, "the AGENDA card and Gleaming Rivals") then return finish() end
    local Card, world = ex.Card, game.world
    local EngineFlags = require("src.core.gen2.EngineFlags")
    for _, f in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
      world:setEngineFlag(EngineFlags.id(f), true)
    end
    world:warpToMapId("ROUTE_29", 50, 8, "left")
    U.wait(60)

    -- The GUIDE.
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.wait(1)
    end
    game:openStartMenuItem("pokegear")
    local gear
    for _ = 1, 180 do
      local top = game.stack:top()
      if top and top.screenId == "Gen2Pokegear" then gear = top break end
      U.wait(1)
    end
    if not ok(gear ~= nil, "the Pokegear opened") then return finish() end
    U.wait(20)
    for _ = 1, 3 do press("right") end
    press("a", 10)
    local st = Card.state(gear)
    st.page, st.day = "week", 0
    U.wait(6)
    press("right", 10)
    ok(st.page == "guide", "right from Sunday: the GUIDE (%s)", tostring(st.page))
    local titles = {}
    for i, r in ipairs(Card.last.rows or {}) do titles[i] = r.title end
    print("[guide] entries: " .. table.concat(titles, ", "))
    ok(titles[1] == "The Agenda", "the AGENDA's own entry first")
    ok(#titles >= 4, "the other mods' entries (%d)", #titles)
    ok(Card.last.head.right ~= nil, "the head counts them (%s)", tostring(Card.last.head.right))
    press("down")
    shot("list")
    press("up")
    press("a", 10)
    ok(st.reading == 1 and Card.last.read ~= nil, "A opens the entry")
    ok(#(Card.last.read.lines or {}) > 0, "its lines: %s", table.concat(Card.last.read.lines or {}, " / "))
    ok(Card.last.read.more, "more screens after the first (%s)", tostring(Card.last.head.right))
    shot("read")
    press("right", 10)
    ok(st.screen == 2, "right: the next screen")
    shot("read-next")
    press("b", 10)
    ok(st.reading == nil and st.page == "guide", "B closes it, still on the GUIDE")
    press("left", 10)
    ok(st.page == "week" and st.day == 0, "left: Week on Sunday")
    for _ = 1, 10 do
      local top = game.stack:top()
      if not (top and top.screenId == "Gen2Pokegear") then break end
      press("b", 8)
    end

    -- The calls.
    ok(Phone.addContact(game.save, rivals.Kris.PHONE_INDEX) ~= false, "Kris's number held")
    loader.exports.gleaming_rematch.setRedBeaten(true)
    U.wait(30)
    local due = ex.calls({})
    local ids = {}
    for i, c in ipairs(due) do ids[i] = c.id end
    print("[guide] due: " .. table.concat(ids, ", "))
    ex.ring()
    U.wait(5)
    ok(world:scriptRunning(), "the phone rings")
    local told = loader.modSave.gleaming_agenda.told or {}
    ok(told[ids[1]] == true, "told: %s", tostring(ids[1]))
    U.wait(200)
    shot("ring")
    for _ = 1, 4 do press("a", 30) end
    shot("call")
    for _ = 1, 400 do
      if not world:scriptRunning() then break end
      press("a", 10)
    end
    ok(not world:scriptRunning(), "the call is over")
    local again = ex.calls(loader.modSave.gleaming_agenda.told)
    local still = false
    for _, c in ipairs(again) do if c.id == ids[1] then still = true end end
    ok(not still, "not due again")
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[guide] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
