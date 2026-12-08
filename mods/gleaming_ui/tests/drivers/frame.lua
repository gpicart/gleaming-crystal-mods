-- Gleaming UI PR 1 in the real game: Crystal from the player's own ROM, the
-- mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_ui/tests/drivers/frame.lua
--
-- On seven screens (a dialogue box, YES/NO, START, the battle's menu and
-- move box, a mart and its buy list) it checks, with FRAME GLEAMING, that no
-- frame corner tile is drawn and cards are, and
-- with FRAME CRYSTAL that Crystal's corners are back.  Each screen is shot
-- both ways in SHOT_DIR (ui-<n>-<screen>-crystal.png / -gleaming.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Font = require("src.render.Font")
local TextBox = require("src.render.TextBox")
local ChoiceBox = require("src.ui.ChoiceBox")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[ui] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[ui] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  -- Frame corners drawn, counted through the engine's own glyph call.
  local corners = 0
  local drawCode = Font.drawCode
  Font.drawCode = function(code, ...)
    if code == Font.BORDER.tl then corners = corners + 1 end
    return drawCode(code, ...)
  end
  -- Cards drawn, counted through the mod's own export (a mod's
  -- love.graphics is its own copy, so the driver cannot watch it).
  local cards = 0
  local texts = {}
  local newBox = TextBox.new
  TextBox.new = function(g, text, ...)
    texts[#texts + 1] = tostring(text)
    return newBox(g, text, ...)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_ui
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local kit = loader.exports.gleaming_ui
  ok(kit and kit.frameOn() == true, "FRAME is GLEAMING by default")
  local drawTiles = kit.Card.drawTiles
  kit.Card.drawTiles = function(...)
    cards = cards + 1
    return drawTiles(...)
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local function setFrame(value)
    loader.modOptions.gleaming_ui = loader.modOptions.gleaming_ui or {}
    loader.modOptions.gleaming_ui.frame = value
  end

  -- Both ways, frozen: counts over a few drawn frames, then the shot.
  local n = 0
  local function screen(name)
    n = n + 1
    local update = rawget(game, "update")
    game.update = function() end
    for _, frame in ipairs({ "crystal", "gleaming" }) do
      setFrame(frame)
      U.wait(3)
      corners, cards = 0, 0
      U.wait(30)
      if frame == "crystal" then
        ok(corners > 0, "%s, CRYSTAL: Crystal's frame (%d corners)", name, corners)
      else
        ok(corners == 0, "%s, GLEAMING: no frame tiles (%d corners)", name, corners)
        ok(cards > 0, "%s, GLEAMING: cards drawn (%d)", name, cards)
      end
      U.shot(game, ("%s/ui-%d-%s-%s.png"):format(out, n, name, frame))
    end
    game.update = update
  end

  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  local lead = mk("QUILAVA", 18)
  save.party = { lead, mk("PIDGEOTTO", 17) }

  -- The nurse: a dialogue box, then YES/NO.
  world:warpToMapId("CHERRYGROVE_POKECENTER_1F", 3, 3, "up")
  U.wait(200)
  lead.hp = 10
  local before = #texts
  U.tap(game, "a")
  for _ = 1, 40 do
    U.wait(10)
    if #texts > before then break end
  end
  U.wait(120)
  screen("dialogue")
  local yes = false
  for _ = 1, 60 do
    local top = game.stack:top()
    if getmetatable(top) == ChoiceBox or (top and top.choice) then yes = true break end
    U.tap(game, "a")
    U.wait(20)
  end
  U.wait(40)
  ok(yes, "the nurse asked YES/NO")
  screen("yesno")
  for _ = 1, 80 do
    if not (world.vm and world.vm:running()) and game.stack:top() == game.overworld then break end
    U.tap(game, "a")
    U.wait(15)
  end
  U.wait(60)
  ok(lead.hp == lead.maxHp, "and healed (%d/%d)", lead.hp, lead.maxHp)

  -- START.
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  U.tap(game, "start")
  U.wait(40)
  screen("start")
  U.tap(game, "b")
  U.wait(30)

  -- A wild battle: the menu and the move box.
  world:startBattle({ wild = Mon.new(data, "SENTRET", 6, { wild = true }) })
  local battle
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then battle = top break end
  end
  if ok(battle ~= nil, "a wild battle started") then
    for _ = 1, 600 do
      if battle.phase == "menu" then break end
      U.tap(game, "a")
      U.wait(2)
    end
    U.wait(120)
    screen("battle")
    U.tap(game, "a")
    U.wait(40)
    screen("moves")
    U.tap(game, "b")
    U.wait(20)
    U.tap(game, "down") U.wait(5) U.tap(game, "right") U.wait(5) U.tap(game, "a")
    U.wait(200)
    for _ = 1, 60 do
      if game.stack:top() == game.overworld then break end
      U.tap(game, "a")
      U.wait(10)
    end
    U.wait(60)
  end

  -- A mart: the menu over the map, then the buy list.
  world:openMart(0, 0)
  U.wait(60)
  screen("mart")
  local mart = game.stack:top()
  for _ = 1, 30 do
    if mart.phase == "buy" then break end
    U.tap(game, "a")
    U.wait(10)
  end
  U.wait(40)
  screen("buy")

  finish()
end
