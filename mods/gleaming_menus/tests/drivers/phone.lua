-- Gleaming Menus PR 1 in the real game: Crystal from the player's own ROM,
-- gleaming_ui and gleaming_menus loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_menus/tests/drivers/phone.lua
--
-- START opens the phone with every row of Crystal's menu as an icon; the
-- arrows move round the grid; A opens the row under the cursor (the PACK);
-- SELECT picks an icon up, the arrows carry it and SELECT puts it down,
-- kept in the mod's save data for the next START; B while moving puts it
-- back; QUIT asks YES/NO over the phone; START MENU LIST gives Crystal's
-- list back.  Shots in SHOT_DIR (menus-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[menus] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[menus] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/menus-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_menus
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local menus = loader.exports.gleaming_menus
  if not ok(menus and menus.phoneOn() == true, "START MENU is PHONE by default") then return finish() end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local function setMenu(value)
    loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
    loader.modOptions.gleaming_menus.startMenu = value
  end

  -- Every row of Crystal's menu: a party, the Pokedex and the Pokegear.
  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  save.party = { mk("QUILAVA", 18), mk("PIDGEOTTO", 17) }
  save.engineFlags = save.engineFlags or {}
  save.engineFlags[EngineFlags.id("ENGINE_POKEDEX")] = true
  save.engineFlags[EngineFlags.id("ENGINE_POKEGEAR")] = true
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local function openStart()
    for _ = 1, 5 do
      U.tap(game, "start")
      U.wait(30)
      local top = game.stack:top()
      if top and top.screenId == "Gen2StartMenu" then return top end
    end
    return game.stack:top()
  end
  local function closeTo(overworld)
    for _ = 1, 20 do
      if game.stack:top() == overworld then return true end
      U.tap(game, "b")
      U.wait(15)
    end
    return game.stack:top() == overworld
  end
  local overworld = game.stack:top()

  -- Before: Crystal's list.
  setMenu("list")
  local list = openStart()
  ok(list and list.isPhoneMenu == nil, "LIST: Crystal's own START menu")
  shot("list")
  closeTo(overworld)

  -- The phone.
  setMenu("phone")
  local before = menus.drawn()
  local phone = openStart()
  if not ok(phone and phone.isPhoneMenu == true, "PHONE: START opens the phone") then return finish() end
  U.wait(10)
  ok(menus.drawn() > before, "the phone is drawn (%d)", menus.drawn() - before)
  local ids = {}
  for i, item in ipairs(phone.items) do ids[i] = tostring(item.value or item.label) end
  ok(#phone.items >= 8, "every row is an icon: %s", table.concat(ids, " "))
  shot("phone")

  -- Every icon's title is plain text the font draws: Crystal's POKeGEAR row
  -- is "<PO><KE>GEAR" in the ROM, which once read "<Po><Ke>Gear" and drew
  -- the tokens' letters spaced out over the frame.
  local Text = require("mods.gleaming_menus.src.Text")
  local titles, clean = {}, true
  for i, item in ipairs(phone.items) do
    local t = item.mixedLabel or Text.mixedCase(item.label or "")
    titles[i] = t
    if t:find("[<>]") then clean = false end
  end
  ok(clean, "every title is plain text: %s", table.concat(titles, " | "))
  for i, item in ipairs(phone.items) do
    if item.value == "pokegear" then
      phone.list.index = i
      U.wait(8)
      ok(titles[i] == "Pok\195\169gear", "the Pokegear's title reads Pokegear (%s)", titles[i])
      shot("pokegear-title")
    end
  end
  phone.list.index = 1
  U.wait(8)

  U.tap(game, "right") U.wait(8)
  ok(phone.list.index == 2, "right: the next icon")
  U.tap(game, "down") U.wait(8)
  ok(phone.list.index == 5, "down: the icon under it")
  shot("cursor")
  -- The PACK's place: third in Crystal's order, later when another mod
  -- adds a row before it (gleaming_dexnav's DexNav).
  local packAt
  for i, item in ipairs(phone.items) do
    if item.value == "pack" then packAt = i end
  end
  phone.list.index = packAt or 3
  U.wait(8)
  ok(phone.items[phone.list.index].value == "pack", "the PACK is icon %s", tostring(packAt))
  U.tap(game, "a")
  U.wait(60)
  local pack = game.stack:top()
  ok(pack ~= phone and pack.screenId == "Gen2PackMenu", "A opens the PACK (%s)", tostring(pack and pack.screenId))
  closeTo(overworld)

  -- Moving an icon: the PACK to the first place.
  phone = openStart()
  local first = phone.items[1].value
  phone.list.index = packAt or 3
  U.tap(game, "select") U.wait(8)
  ok(phone.moving ~= nil, "SELECT picks the icon up")
  for _ = 2, packAt or 3 do
    U.tap(game, "left") U.wait(8)
  end
  shot("moving")
  U.tap(game, "select") U.wait(8)
  ok(phone.moving == nil and phone.items[1].value == "pack" and phone.items[2].value == first,
    "SELECT puts it down first, the others shift")
  closeTo(overworld)
  phone = openStart()
  ok(phone.items[1].value == "pack", "the next START keeps the order")
  local order = loader.modSave.gleaming_menus and loader.modSave.gleaming_menus.order
  ok(type(order) == "table" and order[1] == "pack", "kept in the mod's save data")
  -- B while moving puts it back.
  phone.list.index = 1
  U.tap(game, "select") U.wait(8)
  U.tap(game, "right") U.wait(8)
  U.tap(game, "b") U.wait(8)
  ok(phone.moving == nil and phone.items[1].value == "pack", "B puts a moved icon back")
  shot("phone-moved")

  -- QUIT asks YES/NO over the phone.
  for i, item in ipairs(phone.items) do
    if item.value == "quit" then phone.list.index = i end
  end
  phone.list:ensureVisible()
  U.wait(10)
  U.tap(game, "a")
  U.wait(120)
  ok(phone.phase == "confirm", "QUIT asks first")
  shot("quit")
  U.tap(game, "b") U.wait(20)
  ok(phone.phase == nil and game.stack:top() == phone, "NO keeps the game")
  closeTo(overworld)

  -- Back to Crystal's list, in the order Crystal has.
  setMenu("list")
  list = openStart()
  ok(list and list.isPhoneMenu == nil and list.items[1].value == "pokedex",
    "LIST again: Crystal's list, Crystal's order")
  closeTo(overworld)
  setMenu("phone")

  finish()
end
