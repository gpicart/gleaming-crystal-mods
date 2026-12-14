-- Gleaming Menus, screens-rest plan PR 3: the naming screen and the mail's
-- keyboard.  The view's state from the engine's screens, the layout (the
-- chip's label and colour, who is named, the counter, the field's slots,
-- the keys, the space key, the buttons, the cursor's rectangle, a hooked
-- board), the mail's layout, and the engine's NamingScreen and MailCompose
-- patched: the caller's opts noted, drawn by the mod, Crystal's with NAMING
-- CRYSTAL or after a draw error.  A small stand-in for gleaming_ui's kit;
-- the real one is the driver's (tests/drivers/naming.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

_G.love = rawget(_G, "love") or {}
love.graphics = love.graphics or {}
local G = love.graphics
function G.setColor() end
function G.getShader() return nil end
function G.push() end
function G.pop() end
function G.translate() end

local T = require("tests.modkit")
local NamingView = require("mods.gleaming_menus.src.NamingView")
local Naming = require("mods.gleaming_menus.src.Naming")
local Patch = require("mods.gleaming_menus.src.Patch")

local COL = setmetatable({ picked = { 255, 232, 160 }, pickedOutline = { 248, 128, 16 }, paper = { 255, 255, 255 },
  panel = { 236, 240, 246 } }, { __index = function() return { 1, 2, 3 } end })
local drawn = 0
local kit = {
  SmallFont = { width = function(t) return #tostring(t) * 4 end, HEIGHT = 7 },
  Palette = { COL = COL },
  Draw = {
    W = 160,
    fit = function(t, max)
      t = tostring(t)
      if #t * 4 <= max then return t end
      return t:sub(1, math.floor(max / 4) - 2) .. ".."
    end,
    gender = function(g) if g == "female" then return "♀", { 9, 9, 9 } end return nil end,
    bar = function(out, label, colour, icon) out[#out + 1] = { bar = label, colour = colour, icon = icon } end,
    list = function() drawn = drawn + 1 end,
  },
  Menus = { label = function(s)
    return (s:gsub("%w+", function(w) if w:find("%d") then return w end return w:sub(1, 1) .. w:sub(2):lower() end))
  end },
}
NamingView.use(kit)

local function find(list, key, value)
  for _, d in ipairs(list) do if d[key] == value then return d end end
  return nil
end
local function count(list, key)
  local n = 0
  for _, d in ipairs(list) do if d[key] ~= nil then n = n + 1 end end
  return n
end

local function rows(n, cols)
  local out = {}
  for r = 1, n do
    out[r] = {}
    for c = 1, cols or 9 do out[r][c] = string.char(64 + ((r - 1) * 9 + c - 1) % 26 + 1) end
  end
  return out
end

-- A stand-in screen with the engine's methods the view reads.
local function screen(fields)
  local s = { text = "", maxLength = 10, row = 0, col = 0, lower = false, board = rows(4) }
  for k, v in pairs(fields or {}) do s[k] = v end
  function s.rows(self) return self.board end
  function s.onBottomRow(self) return self.row == #self.board end
  function s.bottomTarget(self) return self.col < 3 and 1 or self.col < 6 and 2 or 3 end
  return s
end

-- ---------------------------------------------------------- the state

do
  local mon = { species = "FLAAFFY", shiny = true, gender = "female" }
  local st = NamingView.state(screen({ mon = mon, monName = "FLAAFFY", gleamingKind = "nickname", text = "Fl" }))
  T.eq(st.kind, "nickname", "a nickname")
  T.eq(st.monName, "FLAAFFY", "the species named")
  T.check(st.shiny, "the shiny star")
  T.eq(st.gender, "female", "the gender")
  T.eq(NamingView.state(screen({ isBox = true })).kind, "box", "no kind given: a box screen is a box")
  T.eq(NamingView.state(screen()).kind, "player", "no kind given: the player")
  local bottom = NamingView.state(screen({ row = 4, col = 7 }))
  T.eq(bottom.bottom, 3, "on the bottom row: the target (OK)")
  T.eq(NamingView.state(screen({ row = 1 })).bottom, nil, "on a letter row: none")
end

-- ---------------------------------------------------------- the layout

do
  local st = NamingView.state(screen({ mon = { gender = "female", shiny = true }, monName = "FLAAFFY",
    gleamingKind = "nickname", text = "Fl<PK>", iconImage = {} }))
  local list = NamingView.layout(st)
  local bar = find(list, "bar", "Nickname")
  T.check(bar ~= nil, "the chip says Nickname")
  T.eq(bar.colour, NamingView.COLOURS.mon, "red for a Pokemon")
  T.eq(bar.icon, NamingView.PEN, "with the pen")
  T.check(find(list, "pill", "ABC") ~= nil, "the case's pill: ABC")
  T.check(find(list, "counter", "3/10") ~= nil, "the counter counts glyphs (<PK> is one)")
  T.check(find(list, "subject", "Flaaffy") ~= nil, "the species in mixed case")
  T.check(find(list, "gender", "♀") ~= nil and find(list, "shiny", true) ~= nil, "gender and shiny star")
  T.check(find(list, "call", "icon") ~= nil, "the engine's icon in its box")
  T.eq(find(list, "next", 4) ~= nil, true, "the orange underline on the fourth slot")
  T.eq(count(list, "entry"), 3, "three glyphs typed in the field")
  T.eq(count(list, "key"), 36, "four rows of nine keys")
  T.check(find(list, "button", "OK") ~= nil and find(list, "button", "Shift") ~= nil
    and find(list, "button", "Del") ~= nil, "the three buttons")
  local full = NamingView.layout(NamingView.state(screen({ text = "ABCDEFG", maxLength = 7 })))
  T.eq(find(full, "next", 8), nil, "a full name: no underline")
  T.eq(find(NamingView.layout(NamingView.state(screen({ lower = true }))), "pill", "abc") ~= nil, true, "abc")
end

do
  -- The labels and colours.
  T.eq(NamingView.label({ kind = "player" }), "Your name", "the player")
  T.eq(NamingView.label({ kind = "rival" }), "Rival's name", "the rival")
  T.eq(NamingView.label({ kind = "box" }), "Box name", "a box")
  T.eq(NamingView.label({ kind = "player", label = "What's trendy?" }), "What's trendy?", "a caller's prompt")
  T.eq(NamingView.tileColour({ kind = "player" }), NamingView.COLOURS.person, "blue for a person")
  T.eq(NamingView.tileColour({ kind = "box", tileColour = { 1, 1, 1 } })[1], 1, "the box's own colour")
  T.eq(NamingView.tileColour({ kind = "box" }), NamingView.COLOURS.box, "a box without one: green")
  local long = NamingView.layout({ kind = "player", label = ("W"):rep(60), text = "", maxLength = 7, rows = rows(4) })
  local chip
  for _, d in ipairs(long) do if d.bar then chip = d.bar end end
  T.check(#chip < 60 and chip:sub(-2) == "..", "a prompt too wide is cut (%s)", chip)
end

do
  -- A box: its name, its glyph, five rows.
  local st = NamingView.state(screen({ isBox = true, gleamingKind = "box", gleamingBoxName = "BOX3",
    gleamingColour = { 200, 56, 48 }, board = rows(5), maxLength = 8 }))
  local list = NamingView.layout(st)
  T.check(find(list, "subject", "BOX3") ~= nil, "the box's name (a word with a digit stays)")
  T.check(find(list, "glyph", NamingView.BOX) ~= nil, "the box's glyph in the icon box")
  T.eq(find(list, "call", "icon"), nil, "no engine icon for a box")
  T.eq(count(list, "key"), 45, "five rows of nine keys")
  -- A person: no subject line, the counter only.
  local p = NamingView.layout(NamingView.state(screen({ gleamingKind = "player", maxLength = 7 })))
  T.eq(count(p, "subject"), 0, "the player: no subject line")
  T.check(find(p, "counter", "0/7") ~= nil, "the counter")
end

do
  -- The space key: a blank cell types a space, so it shows a line.
  local board = rows(4)
  board[3][9] = " "
  local list = NamingView.layout(NamingView.state(screen({ board = board })))
  T.eq(count(list, "space"), 1, "a blank cell is a space key")
  T.eq(count(list, "key"), 35, "with no glyph")
end

do
  -- Rows and the cursor.
  local p4, h4 = NamingView.rowPitch(4)
  local p5, h5 = NamingView.rowPitch(5)
  T.check(p4 > p5 and h4 > h5, "four rows are roomier than five")
  local p8, h8 = NamingView.rowPitch(8)
  T.check(NamingView.KEY_TOP + 7 * p8 + h8 <= NamingView.BUTTON_Y, "eight rows still end above the buttons")
  local r = NamingView.cursorRect({ rows = rows(4), row = 3, col = 8 })
  T.eq(r.x, NamingView.KEY_X + 8 * NamingView.KEY_DX, "the last key's column")
  T.eq(r.y, NamingView.KEY_TOP + 3 * p4, "the last key's row")
  for t = 1, 3 do
    T.eq(NamingView.cursorRect({ rows = rows(4), bottom = t }).x, NamingView.BUTTON_X[t], "button %d", t)
  end
  T.check(NamingView.slotPitch(10) * 10 + 6 <= NamingView.FIELD_RIGHT - NamingView.FIELD_X, "ten slots fit")
  T.check(NamingView.slotPitch(16) * 16 + 6 <= NamingView.FIELD_RIGHT - NamingView.FIELD_X, "sixteen slots fit")
  local hooked = NamingView.layout(NamingView.state(screen({ board = rows(7) })))
  T.eq(count(hooked, "key"), 63, "a hooked board's seven rows are drawn")
end

do
  -- The glyphs.
  T.eq(#NamingView.glyphs("Fl<PK>'d\195\169"), 5, "tokens, 'd and an accented letter are a glyph each")
  T.eq(NamingView.plain("<PK><MN>"), "Pokémon", "<PK><MN> spelt")
end

-- ---------------------------------------------------------- the mail

do
  local menu = screen({ text = "HELLO", board = rows(5, 10), row = 1, col = 9 })
  function menu.onBottomRow(self) return self.row == 5 end
  menu.board[5][10] = " "
  local chars = function(t) local out = {} for c in t:gmatch(".") do out[#out + 1] = c end return out end
  local st = NamingView.mailState(menu, chars, 32)
  local list = NamingView.mailLayout(st)
  T.check(find(list, "bar", "Mail") ~= nil, "the chip says Mail")
  T.check(find(list, "counter", "5/32") ~= nil, "the letter's count on the bar")
  T.eq(count(list, "entry"), 5, "the letters typed")
  T.check(find(list, "next", 6) ~= nil, "the underline on the next cell")
  T.eq(count(list, "key"), 49, "ten by five keys, a blank one empty")
  T.eq(count(list, "space"), 0, "the mail's blanks type nothing: no space mark")
  local r = NamingView.cursorRect(st)
  T.eq(r.x, NamingView.MAIL.keyX + 9 * NamingView.MAIL.keyDX, "the mail's cursor on its tenth column")
  menu.row, menu.col = 5, 7
  T.eq(NamingView.cursorRect(NamingView.mailState(menu, chars, 32)).x, NamingView.MAIL.buttonX[3], "on OK")
  local last = 0
  for _, d in ipairs(NamingView.mailLayout(st)) do
    if d.rect and d.y and d.h then last = math.max(last, d.y + d.h) end
  end
  T.check(last <= 144, "the mail's keyboard fits the screen (%d)", last)
end

-- ---------------------------------------------------------- the engine

do
  local NamingScreen, MailCompose = {}, {}
  NamingScreen.__index, MailCompose.__index = NamingScreen, MailCompose
  local crystal = { naming = 0, mail = 0, wide = 0 }
  function NamingScreen.new(_, _) return setmetatable(screen(), NamingScreen) end
  function NamingScreen.drawPanel() crystal.naming = crystal.naming + 1 end
  function NamingScreen.drawWidescreen() crystal.wide = crystal.wide + 1 end
  function MailCompose.drawPanel() crystal.mail = crystal.mail + 1 end
  function MailCompose.drawWidescreen() crystal.wide = crystal.wide + 1 end
  local on, broke = true, nil
  local panels = 0
  local engine = {
    NamingScreen = NamingScreen, MailCompose = MailCompose,
    Mail = { characters = function() return {} end, MAIL_MSG_LENGTH = 32 },
    Chrome = { withPanel = function(_, _, _, _, _, fn) panels = panels + 1 fn() end },
    Strings = function(s) return s end,
  }
  Naming.install(Patch, engine, kit, function() return on end, function(why) broke = why end)
  T.check(not Patch.wrap(NamingScreen, "drawPanel", "gleaming_menus.naming", function() end),
    "installed twice: no second copy")
  local s = NamingScreen.new({}, { type = "box", boxName = "BOX3", boxColour = { 1, 2, 3 }, prompt = "NEW NAME?" })
  T.eq(s.gleamingKind, "box", "the caller's kind noted")
  T.eq(s.gleamingBoxName, "BOX3", "the box's name noted")
  T.eq(s.gleamingColour[3], 3, "the box's colour noted")
  T.eq(s.gleamingLabel, "New Name?", "the caller's prompt, in mixed case")
  local before = drawn
  s:drawPanel()
  T.eq(drawn, before + 1, "drawn by the mod")
  T.eq(crystal.naming, 0, "not Crystal's")
  T.eq(Naming.drawn, 1, "counted")
  s:drawWidescreen(320, 144)
  T.eq(panels, 1, "widescreen: the paper around the 160 px")
  T.eq(crystal.wide, 0, "not Crystal's border")
  local m = setmetatable(screen({ board = rows(5, 10) }), MailCompose)
  m:drawPanel()
  T.eq(crystal.mail, 0, "the mail's keyboard drawn by the mod")
  on = false
  s:drawPanel()
  m:drawPanel()
  s:drawWidescreen(320, 144)
  T.eq(crystal.naming + crystal.mail + crystal.wide, 3, "NAMING CRYSTAL: Crystal's screens")
  on = true
  local bad = setmetatable(screen(), NamingScreen)
  function bad.rows() error("boom") end
  bad:drawPanel()
  T.check(broke ~= nil and crystal.naming == 2, "a draw error: Crystal's screen and the mod told")
end

T.finish("gleaming_menus naming")
