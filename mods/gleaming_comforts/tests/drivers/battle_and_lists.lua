-- Gleaming Comforts PR 4 in the real game: Crystal from the player's own
-- ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_comforts \
--     tools/driver.sh mods/gleaming_comforts/tests/drivers/battle_and_lists.lua
--
-- Checks, with the buttons:
--   * LAST ITEM: in a wild battle, SELECT before any item opens the PACK; a
--     POTION used from it, SELECT uses one again (the party list, the bag);
--     OFF, SELECT does nothing.
--   * PAGE JUMP: right and left in a mart's BUY list and in the item PC's
--     WITHDRAW list move four rows; OFF, nothing.
--   * INSTANT TEXT: a map text box and a battle line are printed whole on
--     their first frames; OFF, they type at Crystal's speed.
-- Screenshots in SHOT_DIR (comforts-4-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[comforts4] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[comforts4] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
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
  local function topName()
    local top = game.stack:top()
    return top and (top.screenId or top.id or (getmetatable(top) and getmetatable(top).__name)) or "?"
  end

  local mon = Mon.new(data, "TYPHLOSION", 30)
  Mon.stampOT(save, mon)
  -- Hurt before the battle: the HUD must agree with the HP for SELECT to
  -- count (the same safe moments as START), so it is never changed mid-fight.
  mon.hp = 10
  save.party = { mon }
  save.inventory = save.inventory or {}
  save.inventory.POTION = 3

  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  -- ---------------------------------------------------------------- LAST ITEM
  local foe = Mon.new(data, "PIDGEY", 2, { wild = true })
  foe.moves = { { id = "GROWL", pp = 40, maxPp = 40 } }
  ok(world:startBattle({ wild = foe }), "a wild Pidgey battle starts")
  local screen
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then screen = top break end
  end
  if not ok(screen ~= nil, "the battle opened") then return finish() end
  local function toMenu()
    for _ = 1, 900 do
      if game.stack:top() == screen and screen.phase == "menu" and screen:menuAuxiliarySafe() then return true end
      -- A pages the lines (the party list's "recovered" one too); never on
      -- the battle menu itself, where it is FIGHT.
      if game.stack:top() ~= screen or screen.phase ~= "menu" then U.tap(game, "a") end
      U.wait(3)
    end
    local b = screen.battle
    local why = {}
    for _, k in ipairs({ "over", "turnOpen", "pendingSwitch", "pendingEnemySwitch", "forcedSwitch" }) do
      if b[k] then why[#why + 1] = "battle." .. k end
    end
    if b.events and next(b.events) then why[#why + 1] = "events" end
    if screen.queue and next(screen.queue) then why[#why + 1] = "queue" end
    for _, k in ipairs({ "winSliding", "trainerSlide", "backpicSlide", "faintSlide", "frontAnim", "hpAnim", "expAnim",
      "expBurst", "pendingStatsMon", "statsBoxMon", "pendingSendOut", "afterSendOut", "pendingAfterAnim",
      "shiftSwitchIndex", "pendingLearn", "waitSfx", "messagePages", "messageDelay", "anim", "typer" }) do
      if screen[k] then why[#why + 1] = k end
    end
    print("[comforts4] unsafe: " .. table.concat(why, " "))
    print(("[comforts4] toMenu stuck: top %s phase %s msg %s timer %s"):format(topName(), tostring(screen.phase),
      tostring(screen.message), tostring(screen.messageTimer)))
    return false
  end
  ok(toMenu(), "the battle menu")

  -- INSTANT TEXT in the battle: a line, typed or whole.
  local function battleLine(on)
    setOption("instantText", on)
    screen.message = "Testing a battle line that is long."
    screen.typedText = nil
    screen:syncTyper()
    U.wait(2)
    local done = screen.typer and screen.typer:done()
    screen.message, screen.typedText, screen.typer = nil, nil, nil
    return done
  end
  ok(battleLine(false) == false, "INSTANT TEXT OFF: a battle line is still typing two frames in")
  ok(battleLine(true) == true, "ON: whole after two frames")
  setOption("instantText", false)

  -- SELECT with nothing used yet: the PACK.
  U.tap(game, "select")
  U.wait(30)
  ok(game.stack:top() ~= screen and screen.phase == "submenu", "SELECT before any item: the PACK opens (%s)", topName())
  U.wait(60)
  U.shot(game, out .. "/comforts-4-pack.png")
  for _ = 1, 10 do
    if game.stack:top() == screen then break end
    U.tap(game, "b")
    U.wait(20)
  end
  ok(game.stack:top() == screen and screen.phase == "menu", "B closes it")

  -- A POTION as the PACK hands it over, on the first Pokemon.
  local function potionOnFirst()
    for _ = 1, 60 do
      if game.stack:top() ~= screen then break end
      U.wait(2)
    end
    U.wait(30)
    U.tap(game, "a")   -- the first Pokemon of the list
    U.wait(30)
    return toMenu()
  end
  screen:useItem("POTION")
  ok(potionOnFirst(), "a POTION used from the PACK")
  ok(exports.lastBattleItem() == "POTION" and save.inventory.POTION == 2,
    "it is remembered (%s), the bag holds 2 (%s)", tostring(exports.lastBattleItem()), tostring(save.inventory.POTION))

  local before = mon.hp
  U.tap(game, "select")
  U.wait(40)
  ok(game.stack:top() ~= screen, "SELECT: the party list, to give it to (%s)", topName())
  U.wait(60)
  U.shot(game, out .. "/comforts-4-select.png")
  U.tap(game, "a")
  U.wait(30)
  ok(toMenu(), "the turn played")
  ok(save.inventory.POTION == 1 and mon.hp > before, "SELECT used a POTION again (%s left, HP %d)",
    tostring(save.inventory.POTION), mon.hp)

  setOption("lastItem", false)
  U.tap(game, "select")
  U.wait(40)
  ok(game.stack:top() == screen and screen.phase == "menu" and save.inventory.POTION == 1,
    "LAST ITEM OFF: SELECT does nothing")
  setOption("lastItem", true)

  -- Run away (Pidgey 2 against a level 30).
  screen:submit({ kind = "run" })
  for _ = 1, 600 do
    if game.stack:top() ~= screen then break end
    U.tap(game, "a")
    U.wait(4)
  end
  ok(game.stack:top() ~= screen, "the battle is over")
  U.wait(60)

  -- -------------------------------------------------------------- INSTANT TEXT
  local LINE = "A text box with a long line\nand a second one to type."
  local function mapBox(on)
    setOption("instantText", on)
    local box = TextBox.new(game, LINE)
    game.stack:push(box)
    U.wait(4)
    local done = box.waiting or box.done or false
    if on then
      U.wait(60)
      U.shot(game, out .. "/comforts-4-instant.png")
    end
    for _ = 1, 40 do
      if game.stack:top() ~= box then break end
      U.tap(game, "a")
      U.wait(6)
    end
    return done
  end
  ok(mapBox(false) == false, "INSTANT TEXT OFF: a map box still types four frames in")
  ok(mapBox(true) == true, "ON: the page is whole and waits for A")
  setOption("instantText", false)
  U.wait(30)

  -- ---------------------------------------------------------------- PAGE JUMP
  -- The biggest mart list there is.
  local marts = world.marts
  local best, size = 0, 0
  for i, list in ipairs(marts and marts.lists or {}) do
    if #list > size then best, size = i - 1, #list end
  end
  ok(size > 8, "a mart with %d items (mart %d)", size, best)
  local function mart(on, presses)
    setOption("pageJump", on)
    world:openMart(0, best)
    U.wait(30)
    local m = game.stack:top()
    for _ = 1, 30 do
      if m.phase == "buy" then break end
      if m.phase == "top" and not m.message then U.tap(game, "a") else U.tap(game, "a") end
      U.wait(10)
    end
    for _, key in ipairs(presses) do
      U.tap(game, key)
      U.wait(8)
    end
    local got = ("%d/%d"):format(m.index or -1, m.scroll or -1)
    return m, got
  end
  local m, got = mart(true, { "right" })
  ok(got == "5/4", "a mart's BUY list: right jumps four rows (%s)", got)
  U.wait(30)
  U.shot(game, out .. "/comforts-4-mart.png")
  U.tap(game, "left")
  U.wait(8)
  ok(m.index == 1 and m.scroll == 0, "left jumps back (%d/%d)", m.index, m.scroll)
  local function closeAll()
    for _ = 1, 40 do
      if game.stack:top() == game.overworld and not (world.vm and world.vm:running()) then break end
      U.tap(game, "b")
      U.wait(10)
    end
    U.wait(30)
  end
  closeAll()
  local _, gotOff = mart(false, { "right" })
  ok(gotOff == "1/0", "PAGE JUMP OFF: right does nothing (%s)", gotOff)
  closeAll()

  setOption("pageJump", true)
  save.pcItems = {}
  local kinds = { "POTION", "SUPER_POTION", "HYPER_POTION", "ANTIDOTE", "AWAKENING", "BURN_HEAL", "ICE_HEAL",
    "PARLYZ_HEAL", "ESCAPE_ROPE", "REPEL", "POKE_BALL", "GREAT_BALL" }
  for _, id in ipairs(kinds) do save.pcItems[id] = 1 end
  world:openPc({ house = true })
  U.wait(30)
  local pc = game.stack:top()
  ok(pc and pc.listTotal ~= nil, "the item PC")
  for _ = 1, 20 do
    if pc.phase == "withdraw" then break end
    U.tap(game, "a")
    U.wait(10)
  end
  ok(pc.phase == "withdraw", "WITHDRAW ITEM (%d rows)", #(pc.rows or {}))
  U.tap(game, "right")
  U.wait(8)
  U.tap(game, "right")
  U.wait(8)
  ok(pc.listIndex == 9 and pc.scroll == 8, "the item PC: right twice, row 9 at the top (%d/%d)", pc.listIndex,
    pc.scroll)
  U.wait(30)
  U.shot(game, out .. "/comforts-4-pc.png")
  U.tap(game, "left")
  U.wait(8)
  ok(pc.listIndex == 5 and pc.scroll == 4, "left: a page back (%d/%d)", pc.listIndex, pc.scroll)
  closeAll()

  finish()
end
