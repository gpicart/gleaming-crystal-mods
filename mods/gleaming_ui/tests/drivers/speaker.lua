-- Gleaming UI PR 2 in the real game: the speaker's tab and the YES/NO
-- highlight, on Crystal from the player's own ROM with the mod loaded by
-- gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_ui/tests/drivers/speaker.lua
--
-- It sweeps every text of the ROM for "NAME: " (and lists what the sweep
-- takes and leaves), shows ELM's line and one where the player speaks on
-- some pages only, talks to Youngster Mikey on Route 30 (his class and name
-- on the tab) and asks the nurse YES/NO (the highlight on YES, then NO).
-- Shots in SHOT_DIR: speaker-<n>-<screen>.png.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TextBox = require("src.render.TextBox")
local ChoiceBox = require("src.ui.ChoiceBox")

-- ../pokecrystal/maps/Route30.asm TrainerYoungsterMikey
local MIKEY_MAP, MIKEY_X, MIKEY_Y = "ROUTE_30", 5, 24

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[speaker] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[speaker] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.shot(game, ("%s/speaker-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_ui
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local kit = loader.exports.gleaming_ui
  local Speaker = kit.Speaker
  ok(kit.tabOn() == true, "SPEAKER TAB is on by default")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and world.vm and world.vm.text, "the Crystal world booted") then return finish() end
  local texts = world.vm.text

  -- The sweep.
  local taken, left, count = {}, {}, 0
  for _, body in pairs(texts) do
    if type(body) == "string" then
      for paragraph in (body .. "\f"):gmatch("(.-)\f") do
        local name = Speaker.split(paragraph)
        if name then
          count = count + 1
          taken[name] = (taken[name] or 0) + 1
        else
          local raw = paragraph:match("^([^:\n]-): ")
          if raw and #raw < 20 then left[raw] = (left[raw] or 0) + 1 end
        end
      end
    end
  end
  local function keys(t)
    local list = {}
    for k in pairs(t) do list[#list + 1] = k end
    table.sort(list)
    return table.concat(list, ", ")
  end
  print("[speaker] names: " .. keys(taken))
  print("[speaker] left: " .. keys(left))
  ok(count >= 250, "the sweep finds the texts' names (%d paragraphs)", count)
  ok(taken.ELM and taken.BUENA and taken["{PLAYER}"] and true or false, "ELM, BUENA and the player among them")
  ok(not taken.LEADER, "a gym's sign is not a speaker")

  -- Drawn tabs, counted through the mod's export (a mod's love.graphics is
  -- its own copy, so the driver cannot watch it).
  local function tabsOver(frames)
    Speaker.tabs = 0
    U.wait(frames)
    return Speaker.tabs or 0
  end

  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  local lead = mk("QUILAVA", 18)
  save.party = { lead }
  world:warpToMapId("NEW_BARK_TOWN", 6, 8, "down")
  U.wait(120)

  local function closeAll()
    for _ = 1, 80 do
      if not (world.vm and world.vm:running()) and game.stack:top() == game.overworld then return end
      U.tap(game, "a")
      U.wait(12)
    end
  end

  -- ELM's line, a real ROM text.
  local elm = texts["1e:53c8"]
  if ok(type(elm) == "string" and elm:find("^ELM: "), "ELM's line is in the ROM's texts") then
    local box = TextBox.new(game, elm, function() game.stack:pop() end)
    game.stack:push(box)
    U.wait(90)
    ok(box.gleamingSpeaker == "ELM", "the box carries ELM (%s)", tostring(box.gleamingSpeaker))
    ok(tabsOver(20) > 0, "and the tab is drawn")
    shot("elm")
    closeAll()
  end

  -- The player on pages 1, 3 and 4 only: page 2 has no tab.
  local doll = texts["62:7064"]
  if ok(type(doll) == "string" and doll:find("^{PLAYER}: "), "the POKé DOLL text is in the ROM's texts") then
    local box = TextBox.new(game, doll, function() game.stack:pop() end)
    game.stack:push(box)
    U.wait(90)
    local name = Speaker.current(box)
    ok(name == save.playerName or (name and not name:find("{", 1, true)),
      "page 1: the player's name (%s)", tostring(name))
    shot("player-page1")
    for _ = 1, 40 do
      if box.pageIndex == 2 then break end
      U.tap(game, "a")
      U.wait(10)
    end
    U.wait(40)
    ok(box.pageIndex == 2 and Speaker.current(box) == nil, "page 2: no one (page %s, %s)",
      tostring(box.pageIndex), tostring(Speaker.current(box)))
    ok(tabsOver(20) == 0, "and no tab drawn")
    shot("player-page2")
    closeAll()
  end

  -- A trainer: Youngster Mikey.
  save.party = { mk("QUILAVA", 18) }
  world:warpToMapId(MIKEY_MAP, MIKEY_X, MIKEY_Y, "up")
  U.wait(90)
  U.tap(game, "a")
  local seen
  for _ = 1, 40 do
    U.wait(5)
    local top = game.stack:top()
    if top and top.isTextBox then seen = top break end
  end
  if ok(seen ~= nil, "Mikey's seen text is up") then
    U.wait(60)
    ok(seen.gleamingSpeaker and seen.gleamingSpeaker:find("MIKEY", 1, true) ~= nil,
      "his tab: %s", tostring(seen.gleamingSpeaker))
    ok(tabsOver(20) > 0, "drawn")
    shot("trainer")
  end
  -- Out of his battle.
  for _ = 1, 1200 do
    local top = game.stack:top()
    if top and top.battle then
      top.battle.over = true
      break
    end
    U.tap(game, "a")
    U.wait(3)
  end
  world:warpToMapId("CHERRYGROVE_POKECENTER_1F", 3, 3, "up")
  U.wait(240)
  for _ = 1, 60 do
    if game.stack:top() == game.overworld and not (world.vm and world.vm:running()) then break end
    U.tap(game, "b")
    U.wait(10)
  end
  U.wait(60)

  -- The nurse's YES/NO.
  lead.hp = 10
  save.party = { lead }
  U.tap(game, "a")
  local choice
  for _ = 1, 60 do
    U.wait(15)
    local top = game.stack:top()
    if getmetatable(top) == ChoiceBox or (top and top.labels and top.index) then choice = top break end
    U.tap(game, "a")
  end
  if ok(choice ~= nil, "the nurse asked YES/NO") then
    U.wait(40)
    Speaker.highlights = 0
    U.wait(20)
    ok((Speaker.highlights or 0) > 0 and choice.index == 1, "YES highlighted (%d draws)", Speaker.highlights or 0)
    shot("yes")
    U.tap(game, "down")
    U.wait(30)
    ok(choice.index == 2 and Speaker.highlightRow(choice) == (choice.firstItem or 1) + 2, "down: NO highlighted")
    shot("no")
    local option = loader.modOptions
    option.gleaming_ui = option.gleaming_ui or {}
    option.gleaming_ui.frame = "crystal"
    U.wait(5)
    Speaker.highlights = 0
    U.wait(20)
    ok((Speaker.highlights or 0) == 0, "FRAME CRYSTAL: no highlight")
    shot("no-crystal")
    option.gleaming_ui.frame = "gleaming"
    U.tap(game, "up")
    U.wait(10)
    closeAll()
  end

  finish()
end
