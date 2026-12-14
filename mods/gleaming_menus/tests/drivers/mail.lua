-- Gleaming Menus, the mail (docs/dev/screens-rest-plan.md, PR 4) in the real
-- game: the player's own ROM, gleaming_ui and gleaming_menus loaded by
-- gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_menus/tests/drivers/mail.lua
--
-- A letter read from the party (the holder under the sheet); MAILBOX with
-- seven letters as the bag's cards, five in view, scrolled to the last; the
-- submenu over the cards, READ MAIL, PUT IN PACK's question; MAIL CRYSTAL
-- gives Crystal's screens back at once.  Shots in SHOT_DIR
-- (mail-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Mail = require("src.core.gen2.Mail")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[mail] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[mail] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/mail-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local menus = loader.exports.gleaming_menus
  if not ok(menus and menus.mailOn and menus.mailOn() == true, "MAIL is GLEAMING by default") then
    return finish()
  end
  local world, data, save = game.world, game.data, game.save
  local function setMail(value)
    loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
    loader.modOptions.gleaming_menus.mail = value
  end
  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  save.party = { mk("QUILAVA", 18), mk("PIDGEOTTO", 17) }
  save.party[2].item = "FLOWER_MAIL"
  Mail.set(save, 2, Mail.entry("FLOWER_MAIL", "Meet me at the\nNational Park!", "LYRA", 1234, "PIDGEOTTO"))
  local letters = {
    { "SURF_MAIL", "The sea is calm\ntoday. Come by!", "MOM" },
    { "PORTRAITMAIL", "Your #MON look\nhealthy. -ELM", "ELM" },
    { "LOVELY_MAIL", "Thanks for the\nhelp at the Gym!", "WHITNEY" },
    { "EON_MAIL", "I saw a strange\n#MON fly by!", "JOEY" },
    { "MUSIC_MAIL", "Radio show at 8!\nTune in!", "DJ MARY" },
    { "MIRAGE_MAIL", "Have you heard\nthe legend?", "EUSINE" },
    { "BLUESKY_MAIL", "Clear skies all\nweek long!", "FALKNER" },
  }
  local box = Mail.mailbox(save)
  for i, l in ipairs(letters) do box[i] = Mail.entry(l[1], l[2], l[3], 100 + i) end
  world:warpToMapId("PLAYERS_HOUSE_2F", 3, 3, "up")
  U.wait(200)
  local overworld = game.stack:top()
  local function closeAll()
    for _ = 1, 30 do
      if game.stack:top() == overworld then return true end
      U.tap(game, "b") U.wait(15)
    end
    return false
  end

  -- The letter from the party: MailMenu's READ.
  local function readFromParty()
    Screens.push(game, "Gen2MailMenu", { save = save, slot = 2, onClose = function() game.stack:pop() end })
    U.wait(20)
    U.tap(game, "a") U.wait(30)
  end
  local before = menus.mailsDrawn().letters
  readFromParty()
  local read = game.stack:top()
  ok(read and read.entry and read.entry.author == "LYRA", "READ opens Lyra's letter")
  ok(menus.mailsDrawn().letters > before, "the letter is drawn as a sheet")
  ok(read and read.gleamingHolder == save.party[2], "the holder is the Pokemon in the menu's slot")
  shot("letter-party")
  closeAll()

  -- MAILBOX: seven letters, five cards.
  local function openBox()
    Screens.push(game, "Gen2MailboxMenu", { save = save, onClose = function() game.stack:pop() end })
    U.wait(30)
    return game.stack:top()
  end
  before = menus.mailsDrawn().boxes
  local mb = openBox()
  U.wait(10)
  ok(menus.mailsDrawn().boxes > before, "MAILBOX is drawn as cards")
  shot("mailbox")
  for _ = 1, #letters do U.tap(game, "down") U.wait(6) end
  ok(mb.index == 1, "down past the last wraps to the first (index %d)", mb.index)
  for _ = 1, #letters - 1 do U.tap(game, "down") U.wait(6) end
  ok(mb.index == #letters and mb.scroll == #letters - 5, "down to the last, five in view (index %d, scroll %d)",
    mb.index, mb.scroll)
  shot("mailbox-scrolled")
  U.tap(game, "a") U.wait(20)
  ok(mb.submenu ~= nil, "A: the submenu over the cards")
  shot("mailbox-submenu")
  U.tap(game, "a") U.wait(30)
  read = game.stack:top()
  ok(read ~= mb and read.entry and read.entry.author == "FALKNER", "READ MAIL opens Falkner's letter")
  ok(read.gleamingHolder == nil, "a letter from MAILBOX has no holder")
  shot("letter-box")
  U.tap(game, "b") U.wait(20)
  ok(game.stack:top() == mb and mb.submenu == nil, "B: back to the cards")
  U.tap(game, "a") U.wait(10)
  U.tap(game, "down") U.wait(6)
  U.tap(game, "a") U.wait(20)
  for _ = 1, 40 do
    if mb.confirm and mb.confirm.page >= #mb.confirm.pages then break end
    U.tap(game, "a") U.wait(10)
  end
  ok(mb.confirm ~= nil, "PUT IN PACK asks first")
  shot("mailbox-question")
  U.tap(game, "b") U.wait(20)
  ok(Mail.mailboxCount(save) == #letters, "B: no, the letter stays (%d)", Mail.mailboxCount(save))
  closeAll()

  -- Every stationery's paper.
  for i = 1, #letters - 1 do
    Screens.push(game, "Gen2MailRead", { entry = box[i], onClose = function() game.stack:pop() end })
    U.wait(10)
    if i == 2 then shot("letter-portrait") end
    U.tap(game, "a") U.wait(10)
  end

  -- MAIL CRYSTAL: Crystal's screens at once.
  setMail("crystal")
  ok(menus.mailOn() == false, "MAIL CRYSTAL")
  before = menus.mailsDrawn()
  readFromParty()
  U.wait(10)
  ok(menus.mailsDrawn().letters == before.letters, "CRYSTAL: Crystal's letter")
  shot("crystal-letter")
  closeAll()
  openBox()
  U.wait(10)
  ok(menus.mailsDrawn().boxes == before.boxes, "CRYSTAL: Crystal's MAILBOX")
  shot("crystal-mailbox")
  closeAll()
  setMail("gleaming")
  finish()
end
