-- Gleaming Menus, the mail (docs/dev/screens-rest-plan.md, PR 4): the
-- letter's sheet, the mailbox's cards and scroll, and the engine's MailRead
-- and MailboxMenu patched: the sheet and the cards with MAIL GLEAMING,
-- Crystal's screens with MAIL CRYSTAL and after a draw error.  gleaming_ui's
-- small font is a small fake (four pixels a character); the real one is the
-- driver's (tests/drivers/mail.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local G = { n = 0 }
function G.setColor() end
function G.rectangle() G.n = G.n + 1 end
function G.polygon() end
function G.draw() end
function G.setLineWidth() end
function G.push() end
function G.pop() end
function G.translate() end
function G.newImage() return { setFilter = function() end } end
_G.love = rawget(_G, "love") or {}
love.graphics = G
love.image = { newImageData = function() return { setPixel = function() end } end }

local T = require("tests.modkit")
love.graphics = G
local BagView = require("mods.gleaming_menus.src.BagView")
local MailView = require("mods.gleaming_menus.src.MailView")
local Mail = require("mods.gleaming_menus.src.Mail")
local Patch = require("mods.gleaming_menus.src.Patch")

local printed = {}
local kit = {
  SmallFont = {
    width = function(t) return #tostring(t) * 4 end,
    fit = function(t, max) return tostring(t):sub(1, math.floor(max / 4)) end,
    print = function(t) printed[#printed + 1] = t end,
  },
  Menus = { label = function(t) return (tostring(t):lower():gsub("^%l", string.upper)) end },
}
BagView.use(kit)
-- The game's font: what is printed, eight pixels a character.
local texts = {}
BagView.paint.text = function(str) texts[#texts + 1] = str end
BagView.paint.textWidth = function(str) return #tostring(str) * 8 end

local function has(list, value)
  for _, v in ipairs(list) do if v == value then return true end end
  return false
end

-- ---------------------------------------------------------- pure parts

do
  T.eq(MailView.itemName({ FLOWER_MAIL = { name = "FLOWER MAIL" } }, "FLOWER_MAIL"), "Flower Mail",
    "the stationery's name in mixed case")
  T.eq(MailView.itemName({ LITEBLUEMAIL = { name = "LITEBLUEMAIL" } }, "LITEBLUEMAIL"), "Liteblue Mail",
    "Crystal's one-word names get their Mail")
  T.eq(MailView.itemName(nil, "SURF_MAIL"), "Surf Mail", "no record: the id in words")
  T.eq(MailView.paper("SURF_MAIL")[3], 248, "Surf Mail's paper is blue")
  T.eq(MailView.paper("NOT_MAIL"), MailView.DEFAULT_PAPER, "an unknown stationery gets the default paper")
  T.eq(MailView.plain("Hi there\nfrom #MON"), "Hi there from Pok\xc3\xa9MON",
    "the preview is one line, POKé spelt out")

  MailView.use(kit)
  local lines = function(e)
    local a, b = e.message:match("^(.-)\n(.*)$")
    return a or e.message, b or ""
  end
  local s = MailView.sheet({ type = "FLOWER_MAIL", message = "Meet me at the\nPark!", author = "LYRA" },
    { lines = lines, holder = { species = "PIDGEY" } })
  T.eq(#s.lines, 2, "the sheet has the letter's two lines")
  T.eq(s.author, "Lyra", "the author in mixed case")
  T.eq(s.name, "Flower Mail", "the stationery's name")
  T.check(s.holder ~= nil, "the holder rides along")
  s = MailView.sheet({ type = "SURF_MAIL", message = "Short", author = "" }, { lines = lines })
  T.eq(#s.lines, 1, "a one-line letter has one line")
  T.eq(MailView.sheet(nil, {}).author, "", "no letter: an empty sheet")

  T.eq(MailView.count(3), "3/10", "the bar's count")

  local box = {}
  for i = 1, 7 do box[i] = { author = "A" .. i, message = ("x"):rep(60), type = "SURF_MAIL" } end
  local menu = { index = 1, scroll = 0 }
  local cards = MailView.cards(menu, box, kit.SmallFont.fit)
  T.eq(#cards, 5, "five cards in view")
  T.check(cards[1].picked and not cards[2].picked, "the first is picked")
  T.eq(#cards[1].preview, math.floor(MailView.PREVIEW_W / 4), "the preview fits its width")
  T.eq(cards[2].y, BagView.CARD_Y + BagView.CARD_H, "the bag's card rows")
  menu.index = 7
  MailView.clampIndex(menu, 7)
  T.eq(menu.scroll, 2, "the last letter: scrolled two")
  cards = MailView.cards(menu, box, nil)
  T.check(cards[5].picked and cards[5].index == 7, "the last card is the picked one")
  menu.index = 1
  MailView.clampIndex(menu, 7)
  T.eq(menu.scroll, 0, "back to the first")
  menu.index = 9
  MailView.clampIndex(menu, 3)
  T.eq(menu.index, 3, "an index past the end is the last")
  MailView.clampIndex(menu, 0)
  T.eq(menu.index .. "/" .. menu.scroll, "1/0", "an empty box")
  T.check(not MailView.hollow({}) and MailView.hollow({ submenu = {} }) and MailView.hollow({ confirm = {} }),
    "the cursor is hollow under the submenu or a question")
end

-- ---------------------------------------------------------- the patch

do
  local MailRead, MailboxMenu, MailMenu = {}, {}, {}
  MailMenu.__index = MailMenu
  function MailMenu.mon() return { species = "PIDGEY", nickname = "BIRDY" } end
  local crystal = { letter = 0, list = 0, text = 0, wide = 0 }
  function MailRead.new(game, opts) return { game = game, entry = opts.entry,
    drawPanel = function(self) return MailRead.drawPanel(self) end } end
  function MailRead.drawPanel() crystal.letter = crystal.letter + 1 end
  function MailRead.drawWidescreen() crystal.wide = crystal.wide + 1 end
  function MailboxMenu.clampIndex(menu) menu.scroll = -1 end
  function MailboxMenu.drawList() crystal.list = crystal.list + 1 end
  function MailboxMenu.drawTextBox() crystal.text = crystal.text + 1 end
  local panels = 0
  local Chrome = { withPanel = function(_, _, _, _, _, fn) panels = panels + 1 fn() end }
  local MailData = { lines = function(e) return e.message, "" end }
  local mode, broke = "gleaming", nil
  local function on() return mode == "gleaming" and not broke end
  Mail.install(Patch, { MailRead = MailRead, MailboxMenu = MailboxMenu, MailMenu = MailMenu, Mail = MailData,
    Chrome = Chrome }, on, function(why) broke = why end, {
      mini = function() end, monName = function(mon) return mon.nickname end }, kit)
  T.check(not Patch.wrap(MailRead, "drawPanel", "gleaming_menus.mail", function() end),
    "installed once: a second time is refused")

  local menuBelow = setmetatable({}, MailMenu)
  local game = { data = { items = {} }, stack = { top = function() return menuBelow end } }
  local entry = { type = "FLOWER_MAIL", message = "Hello", author = "LYRA" }
  local read = MailRead.new(game, { entry = entry })
  T.eq(read.gleamingHolder and read.gleamingHolder.nickname, "BIRDY", "read from the party: the holder")
  printed, texts = {}, {}
  MailRead.drawPanel(read)
  T.eq(crystal.letter, 0, "GLEAMING: Crystal's letter is not drawn")
  T.eq(Mail.drawn.letters, 1, "the sheet is drawn")
  T.check(has(texts, "Hello") and has(texts, "Lyra"), "the message and the author in the game's font")
  T.check(has(printed, "Held by Birdy") and has(printed, MailView.FROM), "From and the holder in the small font")
  MailRead.drawWidescreen(read, 320, 144)
  T.eq(panels .. "/" .. crystal.wide, "1/0", "wide: the sheet on the paper's colour")
  local alone = MailRead.new({ stack = { top = function() return {} end } }, { entry = entry })
  T.eq(alone.gleamingHolder, nil, "read from MAILBOX: no holder")

  local box = { { author = "MOM", message = "Hi", type = "SURF_MAIL" } }
  local mb = { index = 1, scroll = 0, game = game, box = function() return box end,
    count = function() return #box end }
  MailboxMenu.clampIndex(mb)
  T.eq(mb.scroll, 0, "GLEAMING: five rows' scroll")
  MailboxMenu.drawList(mb)
  T.eq(crystal.list .. "/" .. Mail.drawn.boxes, "0/1", "GLEAMING: the cards in place of the list")
  MailboxMenu.drawTextBox(mb)
  T.eq(crystal.text .. "/" .. Mail.drawn.boxes, "1/2", "a line: the cards under the engine's text box")
  box = {}
  MailboxMenu.drawTextBox(mb)
  T.eq(Mail.drawn.boxes, 2, "an empty MAILBOX draws no cards under its line")

  mode = "crystal"
  MailRead.drawPanel(read)
  MailboxMenu.drawList(mb)
  MailboxMenu.clampIndex(mb)
  MailRead.drawWidescreen(read, 320, 144)
  T.eq(crystal.letter .. "/" .. crystal.list .. "/" .. mb.scroll .. "/" .. crystal.wide, "1/1/-1/1",
    "CRYSTAL: Crystal's letter, list, scroll and wide screen")

  mode = "gleaming"
  local saved = BagView.paint.text
  BagView.paint.text = function() error("boom") end
  MailRead.drawPanel(read)
  BagView.paint.text = saved
  T.check(broke ~= nil and tostring(broke):find("boom", 1, true) ~= nil, "a draw error is reported")
  T.eq(crystal.letter, 2, "and Crystal's letter is drawn in its place")
  MailRead.drawPanel(read)
  T.eq(crystal.letter, 3, "after it, Crystal's for the session")
end

T.finish("gleaming_menus mail")
