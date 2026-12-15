-- The Candy Jar's screen in Gleaming's look (docs/dev/candy-plan.md, pull
-- request 2), with Gleaming UI installed and its FRAME on GLEAMING: in
-- place of PR 1's boxes once a Pokemon is picked in the party menu.
--
--   the bar      "Candy Jar" on a pink chip, the Pokemon's name and level
--                and its party icon on the right
--   five cards   each size: its icon (the official one, traced: ice-blue
--                crystals that grow with the size), "Candy S", "+800 Exp." and the count
--                (grey at zero); the picked card is highlighted
--   the footer   the level, the experience bar and what is left to the next
--                level; under it the level the picked candy reaches ("One
--                Candy S: reaches Lv14", "×5 Candy S: reaches Lv19")
--
-- Up and down pick the candy, A takes it (a size with none says "You don't
-- have any." in the footer), then up and down change the count by one and
-- left and right by ten, on the card; A asks YES/NO in the dialogue box, B
-- goes back a step.  B on the list goes back to the party.
--
--   JarScreen.new(game, opts)   opts: kit, Candy, Mon, mon, menu (the party
--                               menu under it, for the icon), counts(),
--                               ceiling(mon) -> exp, top, growth,
--                               onUse(i, n), onClose()
local JarScreen = {}
JarScreen.__index = JarScreen
JarScreen.isOpaque = true

JarScreen.W, JarScreen.H = 160, 144
JarScreen.CARD_Y, JarScreen.CARD_H = 21, 19
JarScreen.ICON_X, JarScreen.TEXT_X, JarScreen.RIGHT = 4, 26, 155
JarScreen.FOOT_Y = JarScreen.CARD_Y + 5 * JarScreen.CARD_H + 2
JarScreen.PINK = { 232, 88, 136 }
JarScreen.TEXT = {
  title = "Candy Jar",
  gives = "+%d Exp.",
  one = "One %s",
  many = "×%d %s",
  reaches = "%s: reaches Lv%d",
  noLevel = "%s: no new level",
  toNext = "%d to Lv%d",
  none = "You don't have any.",
}

-- How many times the screen was drawn, and the last view (the driver's).
JarScreen.drawn = 0
JarScreen.last = nil

-- ------------------------------------------------------------ the icons

-- The candies' icons: the official Exp. Candy icons traced pixel by pixel
-- (PokeAPI's exp-candy-xs..xl), the same drawings as Gleaming Menus' mart
-- cards (src/ItemArt.lua there, EXP_CANDY_*), trimmed (gpicart,
-- 2026-12-15: the jar and the mart show the same candies).  Rows for
-- Draw's glyphs: '#' the outline (OUTLINE), any other letter a colour of
-- the icon's own ICON_INKS.
JarScreen.ICONS, JarScreen.ICON_INKS = {}, {}
-- XS
JarScreen.ICONS[1] = {
  "     ##",
  "   ##AA#",
  "  #EBAAB#",
  " #DCAACB#",
  "#CCBAAECB#",
  "#CBBABCBC#",
  "#BDABEBECB#",
  " #BACECCBB#",
  " #AABDDA##",
  "  #AAB##",
  "   ###",
}
JarScreen.ICON_INKS[1] = {
  A = { 225, 248, 251 }, B = { 159, 237, 246 }, C = { 92, 201, 216 },
  D = { 117, 164, 168 }, E = { 11, 174, 198 },
}
-- S
JarScreen.ICONS[2] = {
  "       ###",
  "     ##AAA#",
  "    #DBAABB#",
  "   #DCBABCBB#",
  "  #DBBBADBCB#",
  " #DCBDABEECEA#",
  "#DBBDAABEEBDBB#",
  "#CBDEAADEEEDDB#",
  " #BDDABEBEDDBBB#",
  " #BDBABEEEBEDDB#",
  "  #BABEEEEEECCD#",
  "  #BAAEECCCCC##",
  "   ##ACCCC###",
  "     #####",
}
JarScreen.ICON_INKS[2] = {
  A = { 232, 249, 252 }, B = { 162, 237, 245 }, C = { 104, 223, 242 },
  D = { 88, 185, 198 }, E = { 7, 160, 183 },
}
-- M
JarScreen.ICONS[3] = {
  "     ####",
  "   ##BBAB##",
  " ##ABCDEBBA#",
  "#AAACCADABAA#",
  "#AAAAEEDEBBAA#",
  "#BAAACECCAAAB#",
  "#BBAAAAAAAACC#",
  "#BABCAAAACCCC#",
  "#BDBCAAACCACC#",
  "#BAAEBABEEEAC#",
  "#ECCEBABEAECC#",
  " #EDEBABECCC#",
  "  #ECBABCC##",
  "   #EBAA##",
  "    ####",
}
JarScreen.ICON_INKS[3] = {
  A = { 220, 246, 250 }, B = { 148, 235, 245 }, C = { 99, 189, 203 },
  D = { 77, 188, 203 }, E = { 12, 140, 157 },
}
-- L
JarScreen.ICONS[4] = {
  "      ###",
  "     #AAA#",
  "    #DAAAA#",
  "   #DAAABBB#",
  "  #DBAAABBAA#",
  " #DAAAAAEBEBB#",
  " #BAAABCEABAB#",
  "#AAAAABAEEBECA#",
  "#AAAAABAEEAAAA#",
  "#BDCAAAAAAAABC#",
  " #BBBBAAABEEB#",
  "  #BBBBAEEEC#",
  "   #BBBBEEB#",
  "    #BBBEC#",
  "     #DBE#",
  "      ###",
}
JarScreen.ICON_INKS[4] = {
  A = { 224, 247, 251 }, B = { 116, 218, 231 }, C = { 150, 196, 201 },
  D = { 74, 150, 157 }, E = { 8, 159, 180 },
}
-- XL
JarScreen.ICONS[5] = {
  "       ##",
  "     ##DD##",
  "    #AFBBFD#",
  "   #ACBBFFBD#",
  "  #ACFCBCCFBD#",
  " #ACFCCBCCCFBD#",
  " #CFCCCBCECCFF#",
  "#DBFCCEBCECCCBD#",
  " #FBFCCBCEEFBF#",
  " #DFBBBBBCBFFD#",
  "  #DFFBBBFCCA#",
  "   #DFCFCEEA#",
  "    #DCFCEA#",
  "     ##DA##",
  "       ##",
}
JarScreen.ICON_INKS[5] = {
  A = { 35, 77, 83 }, B = { 220, 249, 252 }, C = { 91, 187, 200 },
  D = { 95, 109, 115 }, E = { 14, 138, 158 }, F = { 164, 226, 234 },
}
-- An icon's width: its longest row.
function JarScreen.width(icon)
  local w = 0
  for _, row in ipairs(icon) do w = math.max(w, #row) end
  return w
end
JarScreen.OUTLINE = { 40, 40, 48 }
-- The jar on the title chip: 9 rows, white.
JarScreen.JAR = {
  " ##### ",
  "  ###  ",
  " #   # ",
  "# # # #",
  "#  #  #",
  "# # # #",
  " ##### ",
}

-- ------------------------------------------------------------ the view

local function nameOf(Candy, i)
  return "Candy " .. Candy.SIZES[i].short
end

-- "CYNDAQUIL" -> "Cyndaquil", as Gleaming writes names; a nickname that
-- already has lower case (but for the accent) is left as it is.
function JarScreen.mixedCase(text)
  text = tostring(text or "")
  if text:gsub("\195\169", ""):find("%l") then return text end
  return (text:gsub("[%a\128-\255']+", function(word)
    return word:sub(1, 1) .. word:sub(2):lower()
  end))
end

-- The footer's experience line: { level, frac, text }.
function JarScreen.expLine(Mon, growth, mon)
  local level = mon.level or 1
  if level >= 100 then return { level = level, frac = 1 } end
  local lo = Mon.experienceForLevel(growth, level)
  local hi = Mon.experienceForLevel(growth, level + 1)
  local exp = mon.experience or lo
  local frac = hi > lo and math.max(0, math.min(1, (exp - lo) / (hi - lo))) or 0
  return { level = level, frac = frac, text = JarScreen.TEXT.toNext:format(math.max(0, hi - exp), level + 1) }
end

-- The footer's preview for `n` of size `i` from `mon`.
function JarScreen.preview(Candy, i, n, level, reached)
  local who = n > 1 and JarScreen.TEXT.many:format(n, nameOf(Candy, i)) or JarScreen.TEXT.one:format(nameOf(Candy, i))
  if reached > level then return JarScreen.TEXT.reaches:format(who, reached) end
  return JarScreen.TEXT.noLevel:format(who)
end

function JarScreen.new(game, opts)
  local self = setmetatable({}, JarScreen)
  self.game, self.opts = game, opts
  self.kit, self.Candy, self.Mon, self.mon = opts.kit, opts.Candy, opts.Mon, opts.mon
  self.counts = opts.counts()
  self.index = self.Candy.first(self.counts)
  self.phase = "menu"
  self.n = 1
  return self
end

function JarScreen.wantsFillScale() return true end

function JarScreen:playSfx(name)
  local data = self.game and self.game.data
  pcall(function() require("src.core.Sound").play(data, name) end)
end

function JarScreen:close(after)
  if self.closed then return end
  self.closed = true
  local stack = self.game and self.game.stack
  if stack and stack:top() == self then stack:pop() end
  if after then after() end
end

-- What the picked size can be used for: the most, and the level `n` reach.
function JarScreen:most(i)
  local exp, _, growth = self.opts.ceiling(self.mon)
  local size = self.Candy.SIZES[i]
  local most = self.Candy.usable(self.mon.experience or 0, exp, size.points, self.counts[i] or 0)
  return most, function(n)
    return self.Mon.levelForExperience(growth, self.Candy.after(self.mon.experience or 0, exp, size.points, n))
  end
end

function JarScreen:step(pressed)
  if self.phase == "menu" then
    if pressed("up") then self.index = math.max(1, self.index - 1) end
    if pressed("down") then self.index = math.min(#self.Candy.SIZES, self.index + 1) end
    if pressed("b") then
      self:playSfx("Sfx_ReadText2")
      return self:close(self.opts.onClose)
    end
    if pressed("a") then
      self:playSfx("Sfx_ReadText2")
      if (self.counts[self.index] or 0) <= 0 then
        self.phase = "none"
        return
      end
      self.max = self:most(self.index)
      if self.max <= 0 then
        self.phase = "none"
        return
      end
      self.n = 1
      self.phase = "qty"
    end
  elseif self.phase == "none" then
    if pressed("a") or pressed("b") then self.phase = "menu" end
  elseif self.phase == "qty" then
    local n, max = self.n, self.max
    if pressed("up") then n = n >= max and 1 or n + 1 end
    if pressed("down") then n = n <= 1 and max or n - 1 end
    if pressed("right") then n = math.min(max, n + 10) end
    if pressed("left") then n = math.max(1, n - 10) end
    self.n = n
    if pressed("b") then
      self:playSfx("Sfx_ReadText2")
      self.phase = "menu"
    elseif pressed("a") then
      self:playSfx("Sfx_ReadText2")
      self:confirm()
    end
  end
end

function JarScreen:confirm()
  local i, n = self.index, self.n
  local _, reach = self:most(i)
  local to = reach(n)
  local Candy, mon = self.Candy, self.mon
  local text = to > (mon.level or 1) and Candy.TEXT.confirm:format(n, nameOf(Candy, i), mon.level, to)
    or Candy.TEXT.noLevel:format(n, nameOf(Candy, i))
  self.phase = "confirm"
  local TextBox = require("src.render.TextBox")
  self.game.stack:push(TextBox.new(self.game, text, nil, {
    choice = function(yes)
      if yes then
        self:close(function() self.opts.onUse(i, n) end)
      else
        self.phase = "qty"
      end
    end,
  }))
end

function JarScreen:update(_dt)
  if self.closed then return end
  local input = self.game and self.game.input
  if input then self:step(function(k) return input:wasPressed(k) end) end
end

function JarScreen:view()
  local Mon, mon = self.Mon, self.mon
  local _, _, growth = self.opts.ceiling(mon)
  local i = self.index
  local n = self.phase == "qty" and self.n or 1
  local preview
  if self.phase == "none" then
    preview = JarScreen.TEXT.none
  else
    local _, reach = self:most(i)
    preview = JarScreen.preview(self.Candy, i, n, mon.level or 1, reach(n))
  end
  return {
    name = JarScreen.mixedCase(Mon.displayName(mon)), level = mon.level or 1, counts = self.counts, index = i,
    phase = self.phase, n = self.n, exp = JarScreen.expLine(Mon, growth, mon), preview = preview,
  }
end

-- The draw list for `view` with Gleaming UI's kit.
function JarScreen.layout(kit, Candy, view)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local out = {}
  out[#out + 1] = { rect = C.paper, x = 0, y = 0, w = JarScreen.W, h = JarScreen.H }
  Draw.bar(out, JarScreen.TEXT.title, JarScreen.PINK, JarScreen.JAR)
  -- The Pokemon on the right of the bar: its name over its level, its icon.
  local name = Draw.fit(view.name or "?", 70)
  local lv = "Lv" .. tostring(view.level or 1)
  out[#out + 1] = { small = name, x = 138 - SmallFont.width(name), y = 2, colour = C.white }
  out[#out + 1] = { small = lv, x = 138 - SmallFont.width(lv), y = 11, colour = C.barNote }
  out[#out + 1] = { call = "mini", x = 140, y = 2 }
  for i = 1, #Candy.SIZES do
    local y = JarScreen.CARD_Y + (i - 1) * JarScreen.CARD_H
    local count = view.counts[i] or 0
    local hot = i == view.index
    if hot then
      out[#out + 1] = { rect = C.pickedOutline, x = 1, y = y, w = 158, h = JarScreen.CARD_H - 1, r = 3 }
      out[#out + 1] = { rect = C.picked, x = 2, y = y + 1, w = 156, h = JarScreen.CARD_H - 3, r = 2 }
    elseif i > 1 and i - 1 ~= view.index then
      out[#out + 1] = { rect = C.rule, x = 24, y = y - 1, w = 132, h = 1 }
    end
    local icon = JarScreen.ICONS[i]
    out[#out + 1] = { glyph = icon, x = JarScreen.ICON_X + math.floor((17 - JarScreen.width(icon)) / 2),
      y = y + math.floor((JarScreen.CARD_H - 1 - #icon) / 2), colour = JarScreen.OUTLINE,
      inks = JarScreen.ICON_INKS[i] }
    local ink = count > 0 and C.ink or C.grey
    out[#out + 1] = { small = nameOf(Candy, i), x = JarScreen.TEXT_X, y = y + 2, colour = ink }
    out[#out + 1] = { small = JarScreen.TEXT.gives:format(Candy.SIZES[i].points), x = JarScreen.TEXT_X,
      y = y + 10, colour = C.grey }
    if hot and view.phase == "qty" then
      local q = ("×%02d"):format(view.n or 1)
      local w = SmallFont.width(q) + 8
      local x = JarScreen.RIGHT - w
      out[#out + 1] = { rect = C.pickedOutline, x = x, y = y + 3, w = w, h = 12, r = 3 }
      out[#out + 1] = { rect = C.white, x = x + 1, y = y + 4, w = w - 2, h = 10, r = 2 }
      out[#out + 1] = { small = q, x = x + 4, y = y + 6, colour = C.ink }
    else
      local c = "×" .. tostring(count)
      out[#out + 1] = { small = c, x = JarScreen.RIGHT - SmallFont.width(c), y = y + 6, colour = ink }
    end
  end
  -- The footer.
  local fy = JarScreen.FOOT_Y
  out[#out + 1] = { rect = C.panel, x = 0, y = fy - 1, w = JarScreen.W, h = JarScreen.H - fy + 1 }
  out[#out + 1] = { rect = C.rule, x = 0, y = fy - 1, w = JarScreen.W, h = 1 }
  local e = view.exp or { level = view.level, frac = 0 }
  out[#out + 1] = { small = "Lv" .. tostring(e.level), x = 5, y = fy + 3, colour = C.ink }
  out[#out + 1] = { rect = C.rule, x = 27, y = fy + 4, w = 62, h = 5, r = 2 }
  local fill = math.floor(60 * (e.frac or 0) + 0.5)
  if fill > 0 then out[#out + 1] = { rect = C.exp, x = 28, y = fy + 5, w = fill, h = 3 } end
  if e.text then
    out[#out + 1] = { small = e.text, x = JarScreen.RIGHT - SmallFont.width(e.text), y = fy + 3, colour = C.grey }
  end
  out[#out + 1] = { small = Draw.fit(view.preview or "", 150), x = 5, y = fy + 14,
    colour = view.phase == "none" and C.red or C.grey }
  return out
end

function JarScreen:draw()
  local view = self:view()
  local menu = self.opts.menu
  self.kit.Draw.list(JarScreen.layout(self.kit, self.Candy, view), {
    mini = function(d)
      if menu and menu.drawIcon then pcall(menu.drawIcon, menu, self.mon, d.x, d.y) end
    end,
  })
  JarScreen.drawn = JarScreen.drawn + 1
  JarScreen.last = view
end

return JarScreen
