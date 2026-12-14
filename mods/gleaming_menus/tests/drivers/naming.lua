-- Gleaming Menus, the naming screen and the mail's keyboard (screens-rest
-- plan PR 3) in the real game: Crystal (or Gold, VERSION=gold) from the
-- player's own ROM, gleaming_ui and gleaming_menus loaded by gen1recomp's
-- loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_menus/tests/drivers/naming.lua
--
-- A nickname (a shiny Flaaffy): drawn by the mod, typing, the case, B, the
-- full name parking on OK, OK giving the name; the player, the rival and a
-- box with its name and colour; the mail's keyboard; NAMING CRYSTAL gives
-- Crystal's screens back at once.  Shots in SHOT_DIR (naming-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[naming] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[naming] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/naming-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local menus = loader.exports.gleaming_menus
  if not ok(menus and menus.namingOn and menus.namingOn() == true, "NAMING is GLEAMING by default") then
    return finish()
  end
  local function setNaming(value)
    loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
    loader.modOptions.gleaming_menus.naming = value
  end
  local data, save = game.data, game.save
  local world = game.world
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local overworld = game.stack:top()

  local function drawnSince(before)
    U.wait(10)
    return menus.namingsDrawn() > before
  end

  -- A nickname: a shiny Flaaffy.
  local named
  local mon = Mon.new(data, "FLAAFFY", 15)
  mon.shiny = true
  mon.gender = "female"
  Screens.push(game, "Gen2NamingScreen", {
    type = "nickname", mon = mon, monName = mon.name or mon.species, menuGfx = data.gen2MenuGfx,
    onDone = function(name) named = name game.stack:pop() end,
  })
  U.wait(30)
  local screen = game.stack:top()
  if not ok(screen ~= overworld and screen.maxLength == 10, "the naming screen opens (a nickname, ten letters)") then
    return finish()
  end
  ok(drawnSince(menus.namingsDrawn()), "drawn by the mod")
  local state = menus.NamingView.state(screen)
  ok(state.kind == "nickname" and state.shiny and state.monName ~= nil, "a nickname of a shiny %s",
    tostring(state.monName))
  shot("nickname-empty")
  -- F, l, a (SELECT switches the case).
  U.tap(game, "right") U.wait(4) U.tap(game, "right") U.wait(4)
  U.tap(game, "right") U.wait(4) U.tap(game, "right") U.wait(4)
  U.tap(game, "right") U.wait(4) U.tap(game, "a") U.wait(6)
  ok(screen.text == "F", "A types the key (%q)", screen.text)
  U.tap(game, "select") U.wait(6)
  ok(screen.lower == true and menus.NamingView.state(screen).lower, "SELECT: lower case")
  shot("nickname-lower")
  U.tap(game, "b") U.wait(6)
  ok(screen.text == "", "B deletes")
  for _ = 1, 10 do U.tap(game, "a") U.wait(4) end
  ok(#screen.text == 10 and screen:onBottomRow() and screen:bottomTarget() == 3,
    "a full name parks the cursor on OK (%q)", screen.text)
  local rect = menus.NamingView.cursorRect(menus.NamingView.state(screen))
  ok(rect.x == menus.NamingView.BUTTON_X[3], "the OK button is the picked one")
  shot("nickname-full")
  U.tap(game, "a") U.wait(20)
  ok(named == screen.text and game.stack:top() == overworld, "OK gives the name back (%q)", tostring(named))

  -- The player, the rival and a box.
  local NamingScreen = require("src.ui.gen2.NamingScreen")
  local Palettes = require("src.world.gen2.Palettes")
  local function open(opts, name)
    opts.menuGfx = data.gen2MenuGfx
    opts.onDone = function() game.stack:pop() end
    Screens.push(game, "Gen2NamingScreen", opts)
    U.wait(30)
    local s = game.stack:top()
    ok(s ~= overworld and drawnSince(menus.namingsDrawn()), "%s: drawn by the mod", name)
    return s
  end
  local def = data.gen2Sprites and data.gen2Sprites[NamingScreen.playerSprite(save.player.gender)]
  local s = open({ type = "player", gender = save.player.gender, iconPath = def and def.image,
    iconColors = Palettes.spritePalette(data.gen2Palettes, "DAY", def) }, "the player")
  ok(menus.NamingView.label(menus.NamingView.state(s)) == "Your name", "the player: \"Your name\"")
  for _ = 1, 3 do U.tap(game, "a") U.wait(4) end
  shot("player")
  game.stack:pop() U.wait(10)
  local rival = data.gen2Sprites and data.gen2Sprites.SPRITE_RIVAL
  open({ type = "rival", iconPath = rival and rival.image,
    iconColors = Palettes.spritePalette(data.gen2Palettes, "DAY", rival) }, "the rival")
  shot("rival")
  game.stack:pop() U.wait(10)
  s = open({ type = "box", boxName = "BOX3", boxColour = { 200, 56, 48 } }, "a box")
  local bs = menus.NamingView.state(s)
  ok(bs.kind == "box" and bs.boxName == "BOX3" and #bs.rows == 5, "a box: its name and five rows")
  U.tap(game, "down") U.wait(4) U.tap(game, "down") U.wait(4) U.tap(game, "down") U.wait(4)
  shot("box")
  -- NAMING CRYSTAL: Crystal's screen at once.
  setNaming("crystal")
  local before = menus.namingsDrawn()
  U.wait(10)
  ok(menus.namingOn() == false and menus.namingsDrawn() == before, "NAMING CRYSTAL: Crystal's screen")
  shot("box-crystal")
  setNaming("gleaming")
  game.stack:pop() U.wait(10)

  -- The mail's keyboard.
  local letter
  Screens.push(game, "Gen2MailCompose", {
    menuGfx = data.gen2MenuGfx, onDone = function(m) letter = m game.stack:pop() end,
  })
  U.wait(30)
  local mail = game.stack:top()
  ok(mail ~= overworld and drawnSince(menus.namingsDrawn()), "the mail's keyboard: drawn by the mod")
  for _ = 1, 3 do U.tap(game, "a") U.wait(4) U.tap(game, "right") U.wait(4) end
  U.tap(game, "select") U.wait(6)
  for _ = 1, 15 do U.tap(game, "a") U.wait(4) end
  local ms = menus.NamingView.mailState(mail, require("src.core.gen2.Mail").characters, 32)
  ok(#ms.chars == 18 and ms.lower, "typed 18 letters across the two lines, lower case")
  shot("mail")
  U.tap(game, "start") U.wait(6)
  ok(mail:onBottomRow() and mail:bottomTarget() == 3, "START: the cursor on OK")
  U.tap(game, "a") U.wait(20)
  ok(letter ~= nil and game.stack:top() == overworld, "OK writes the letter (%q)", tostring(letter))

  finish()
end
