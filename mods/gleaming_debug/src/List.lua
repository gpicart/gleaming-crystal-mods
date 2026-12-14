-- The debug menu's screen: one list screen that every page of the menu is
-- drawn with (Gleaming Crystal's debug list, carried over):
--
--   the bar     20 px, dark: "DEBUG" and the page's name in white, "DEV
--               MOD" in gold at the right
--   the tabs    (a page with tabs: the warp's regions, the Mods page's mods)
--               a strip under the bar, the picked one underlined in orange;
--               SELECT steps to the next one (the pad has no shoulder keys);
--               when they don't fit the strip scrolls, arrows at its ends
--   the rows    12 px each, the label at the left, the current value in
--               grey at the right; the picked row is highlighted
--   the footer  one line: the keys ("A Open   B Back"), or for a moment
--               after an action what it did, in green
--
-- Up and down step a row, left and right a page, A runs the row, B goes
-- back.  Pure but for the drawing.
local MODULE = ...
local BASE = (MODULE or "src.List"):gsub("List$", "")
local SmallFont = require(BASE .. "SmallFont")
local Look = require(BASE .. "Look")

local List = {}
List.__index = List
List.isOpaque = true
List.isDebugScreen = true

List.W, List.H = 160, 144
List.BAR_H = 20
List.TABS_Y, List.TABS_H = 20, 13
List.ROW_H = 12
List.FOOT_Y = 131
List.LEFT, List.RIGHT = 8, 152
List.TITLE = "DEBUG"
List.BADGE = "DEV MOD"
List.NOTE_FRAMES = 120
List.COL = Look.COL
local COL = Look.COL

-- The first row of the list's area and how many rows show.
function List.area(hasTabs)
  local y0 = hasTabs and (List.TABS_Y + List.TABS_H + 1) or (List.BAR_H + 1)
  return y0, math.floor((List.FOOT_Y - y0) / List.ROW_H)
end

-- The least scroll that keeps `index` in view.
function List.scrollFor(index, scroll, total, view)
  if index <= scroll then scroll = index - 1
  elseif index > scroll + view then scroll = index - view end
  return math.max(0, math.min(scroll, math.max(0, total - view)))
end

-- A page down (dir 1) or up (-1): the cursor keeps its place on the screen;
-- on the last page it lands on the last row.  nil when nothing moves.
function List.pageStep(index, scroll, total, view, dir)
  if not (total > 0 and view > 0) then return nil end
  local to = math.max(1, math.min(total, index + dir * view))
  if to == index then return nil end
  local top = math.max(0, total - view)
  local s = math.max(0, math.min(top, scroll + dir * view))
  if to <= s then s = to - 1 elseif to > s + view then s = to - view end
  return to, math.max(0, math.min(top, s))
end

-- One key on a list of `total` rows with `view` in view: the new index and
-- scroll.
function List.move(index, scroll, total, view, key)
  if total < 1 then return 1, 0 end
  if key == "up" then index = math.max(1, index - 1)
  elseif key == "down" then index = math.min(total, index + 1)
  elseif key == "left" or key == "right" then
    local to, s = List.pageStep(index, scroll, total, view, key == "left" and -1 or 1)
    if to then return to, s end
  end
  return index, List.scrollFor(index, scroll, total, view)
end

List.TAB_X, List.TAB_GAP, List.TAB_EDGE = 6, 10, 12

-- Whether the tabs from `first` to `last` fit between `left` and `right`.
local function tabsFit(tabs, first, last, left, right)
  local x = left
  for i = first, last do
    x = x + SmallFont.width(tabs[i])
    if x > right then return false end
    x = x + List.TAB_GAP
  end
  return true
end

-- The first tab the strip shows: 1 when they all fit; else the least shift
-- from `first` that keeps the picked tab `tab` in view, so the strip scrolls
-- as SELECT steps past its edge (and back to the start when it wraps).
function List.tabsFirst(tabs, tab, first)
  local n = #tabs
  if n == 0 or tabsFit(tabs, 1, n, List.TAB_X, List.W - List.TAB_X) then return 1 end
  tab = math.max(1, math.min(n, tab or 1))
  first = math.max(1, math.min(first or 1, tab))
  while first < tab and not tabsFit(tabs, first, tab, List.TAB_EDGE, List.W - List.TAB_EDGE) do
    first = first + 1
  end
  return first
end

local function tabsLayout(out, tabs, tab, first)
  out[#out + 1] = { rect = COL.tab, x = 0, y = List.TABS_Y, w = List.W, h = List.TABS_H }
  first = List.tabsFirst(tabs, tab, first)
  local all = tabsFit(tabs, 1, #tabs, List.TAB_X, List.W - List.TAB_X)
  local x = all and List.TAB_X or List.TAB_EDGE
  local right = all and (List.W - List.TAB_X) or (List.W - List.TAB_EDGE)
  local last = first - 1
  for i = first, #tabs do
    local label = tabs[i]
    local w = SmallFont.width(label)
    if x + w > right then break end
    local picked = i == tab
    out[#out + 1] = { small = label, x = x, y = List.TABS_Y + 3, colour = picked and COL.ink or COL.grey }
    if picked then
      out[#out + 1] = { rect = COL.outline, x = x - 1, y = List.TABS_Y + List.TABS_H - 2, w = w + 2, h = 2 }
    end
    last = i
    x = x + w + List.TAB_GAP
  end
  -- Arrows at the ends when tabs are hidden that way.
  if first > 1 then
    out[#out + 1] = { glyph = Look.LEFT, x = 3, y = List.TABS_Y + 3, colour = COL.ink }
  end
  if last < #tabs then
    out[#out + 1] = { glyph = Look.RIGHT, x = List.W - 7, y = List.TABS_Y + 3, colour = COL.ink }
  end
end

-- The draw list.  view: { title, tabs, tab, rows ({ label, value, colour,
-- dim }), index, scroll, tabFirst (the first tab shown), hint, note,
-- noteColour, empty }.
function List.layout(view)
  local out = {}
  local rows = view.rows or {}
  local hasTabs = view.tabs and #view.tabs > 0
  local y0, n = List.area(hasTabs)
  out[#out + 1] = { rect = COL.paper, x = 0, y = 0, w = List.W, h = List.H }
  out[#out + 1] = { rect = COL.bar, x = 0, y = 0, w = List.W, h = List.BAR_H }
  out[#out + 1] = { rect = COL.barRule, x = 0, y = List.BAR_H - 1, w = List.W, h = 1 }
  out[#out + 1] = { small = List.TITLE, x = 5, y = 6, colour = COL.white }
  local badgeX = List.W - 4 - SmallFont.width(List.BADGE)
  if view.title and view.title ~= "" then
    local x = 5 + SmallFont.width(List.TITLE) + 6
    out[#out + 1] = { small = Look.fit(view.title, badgeX - x - 4), x = x, y = 6, colour = COL.white }
  end
  out[#out + 1] = { small = List.BADGE, x = badgeX, y = 6, colour = COL.gold }
  if hasTabs then tabsLayout(out, view.tabs, view.tab, view.tabFirst) end
  local scroll = view.scroll or 0
  for k = 1, n do
    local i = scroll + k
    local row = rows[i]
    if not row then break end
    local y = y0 + (k - 1) * List.ROW_H
    if i == view.index then Look.hot(out, y, List.ROW_H - 1, List.W) end
    local label = Look.fit(tostring(row.label or ""), List.RIGHT - List.LEFT)
    local labelW = SmallFont.width(label)
    out[#out + 1] = { small = label, x = List.LEFT, y = y + 2, colour = row.dim and COL.grey or COL.ink }
    if row.value ~= nil and row.value ~= "" then
      local value = Look.fit(tostring(row.value), List.RIGHT - List.LEFT - labelW - 8)
      out[#out + 1] = { small = value, x = List.RIGHT - SmallFont.width(value), y = y + 2,
        colour = row.colour or COL.grey }
    end
    if i ~= view.index then
      out[#out + 1] = { rect = COL.rule, x = List.LEFT, y = y + List.ROW_H - 1, w = List.RIGHT - List.LEFT, h = 1 }
    end
  end
  if #rows == 0 then
    out[#out + 1] = { small = view.empty or "Nothing here", x = List.LEFT, y = y0 + 2, colour = COL.grey }
  end
  if scroll > 0 then out[#out + 1] = { glyph = Look.UP, x = 150, y = y0 - 5, colour = COL.ink } end
  if scroll + n < #rows then
    out[#out + 1] = { glyph = Look.DOWN, x = 150, y = List.FOOT_Y - 5, colour = COL.ink }
  end
  out[#out + 1] = { rect = COL.panel, x = 0, y = List.FOOT_Y, w = List.W, h = List.H - List.FOOT_Y }
  out[#out + 1] = { rect = COL.rule, x = 0, y = List.FOOT_Y, w = List.W, h = 1 }
  local line, colour = view.hint or "", COL.grey
  if view.note and view.note ~= "" then line, colour = view.note, view.noteColour or COL.green end
  out[#out + 1] = { small = Look.fit(line, List.W - 10), x = 5, y = List.FOOT_Y + 3, colour = colour }
  return out
end

-- ------------------------------------------------------------ the screen

-- opts: title, rows (a function answering the rows, called again after
-- every action and tab change, so a value is always the current one), tabs
-- (labels), tab, onTab(i), hint, empty (the text of an empty page),
-- onClose(), index.  A row: { label, value, colour, dim, action(list, row) }.
function List.new(game, opts)
  opts = opts or {}
  local self = setmetatable({}, List)
  self.game = game
  self.title = opts.title
  self.rowsFn = opts.rows or function() return {} end
  self.tabs = opts.tabs
  self.tab = opts.tab or 1
  self.tabFirst = self.tabs and List.tabsFirst(self.tabs, self.tab, 1) or 1
  self.onTab = opts.onTab
  self.hint = opts.hint or "A Open   B Back"
  self.empty = opts.empty
  self.onClose = opts.onClose
  self.index, self.scroll = opts.index or 1, 0
  self.screenId = "GleamingDebugList"
  self:refresh()
  return self
end

function List.wantsFillScale(_) return true end
function List.drawsWidescreen(_) return true end

function List:view()
  local _, n = List.area(self.tabs and #self.tabs > 0)
  return n
end

-- Reads the rows again (after an action, or a tab change).
function List:refresh()
  self.rows = self.rowsFn(self) or {}
  local total = #self.rows
  self.index = math.max(1, math.min(self.index, math.max(1, total)))
  self.scroll = List.scrollFor(self.index, self.scroll, total, self:view())
end

-- The footer's line for a moment.
function List:say(text, colour)
  self.note, self.noteColour, self.noteFrames = text, colour, List.NOTE_FRAMES
end

function List:playSfx(name)
  local data = self.game and self.game.data
  pcall(function() require("src.core.Sound").play(data, name) end)
end

function List:close()
  if self.done then return end
  self.done = true
  local stack = self.game and self.game.stack
  if stack and stack.top and stack:top() == self then stack:pop() end
  if self.onClose then self.onClose() end
  -- The page under it shows what this one changed.
  local under = stack and stack.top and stack:top()
  if under and under ~= self and under.isDebugScreen and under.refresh and not under.done then
    under:refresh()
  end
end

-- One input step; `pressed(key)` answers whether a key was pressed.
function List:step(pressed)
  if pressed("b") then
    self:playSfx("Sfx_ReadText2")
    return self:close()
  end
  if self.tabs and #self.tabs > 1 and pressed("select") then
    self.tab = self.tab % #self.tabs + 1
    self.index, self.scroll = 1, 0
    self.tabFirst = List.tabsFirst(self.tabs, self.tab, self.tabFirst)
    if self.onTab then self.onTab(self.tab) end
    self:refresh()
    return
  end
  if pressed("a") then
    local row = self.rows[self.index]
    if row and row.action then
      self:playSfx("Sfx_ReadText2")
      row.action(self, row)
      if not self.done then self:refresh() end
    end
    return
  end
  for _, key in ipairs({ "up", "down", "left", "right" }) do
    if pressed(key) then
      self.index, self.scroll = List.move(self.index, self.scroll, #self.rows, self:view(), key)
      return
    end
  end
end

function List:update(_dt)
  if self.done then return end
  if self.noteFrames then
    self.noteFrames = self.noteFrames - 1
    if self.noteFrames <= 0 then self.note, self.noteFrames = nil, nil end
  end
  local input = self.game and self.game.input
  if not input then return end
  self:step(function(k) return input:wasPressed(k) end)
end

function List:layoutNow()
  return List.layout({
    title = self.title, tabs = self.tabs, tab = self.tab, tabFirst = self.tabFirst, rows = self.rows,
    index = self.index,
    scroll = self.scroll, hint = self.hint, note = self.note, noteColour = self.noteColour, empty = self.empty,
  })
end

function List:draw()
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withClip(function() Look.draw(self:layoutNow()) end)
end

function List:drawWidescreen(winW, winH)
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.withPanel(winW, winH, 1, 1, 1, function() Look.draw(self:layoutNow()) end)
end

return List
