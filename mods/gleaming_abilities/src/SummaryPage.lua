-- The summary's ABILITY page, on Crystal's own screen (docs/dev/
-- abilities-plan.md, pull request 2): a fourth page after the blue one,
-- in Crystal's style, with its own square beside the other three.
--
--   row 8    ABILITY                 HIDDEN when it is the hidden slot
--   row 10    the name, mixed case
--   rows 12-13 the mod's line for it, two rows of 18
--   row 16    "Not in effect yet." for a rule not coded yet
--
-- Left and right go round the four pages; A turns the page on the first
-- three and closes on the fourth, as A closes on Crystal's last page.
-- With gleaming_party's GLEAMING summary on, that mod draws the screen
-- and this page is not added (its row comes in pull request 10).
-- ABILITIES OFF gives Crystal's three pages back.
local SummaryPage = {}

SummaryPage.PAGE = 4
SummaryPage.TAG = "gleaming_abilities.summary"

-- An orange page, beside Crystal's pink, green and blue
-- (gfx/stats/pages.pal's shape: white, two shades, black).
SummaryPage.PALETTE = { { 255, 255, 255 }, { 255, 206, 99 }, { 255, 173, 33 }, { 0, 0, 0 } }
SummaryPage.TINT = { 255, 206, 99 }
-- Crystal's three, from the same file (the engine keeps them local).
SummaryPage.PAGE_PALETTES = {
  { { 255, 255, 255 }, { 255, 156, 255 }, { 255, 123, 255 }, { 0, 0, 0 } },
  { { 255, 255, 255 }, { 173, 255, 115 }, { 140, 255, 0 }, { 0, 0, 0 } },
  { { 255, 255, 255 }, { 140, 255, 255 }, { 140, 255, 255 }, { 0, 0, 0 } },
  SummaryPage.PALETTE,
}
-- The four squares, one column left of Crystal's three, and the left
-- arrow moved two columns left so the first square has room.
SummaryPage.SQUARES = { 11, 13, 15, 17 }
SummaryPage.LEFT_ARROW = 10

SummaryPage.LABEL = "ABILITY"
SummaryPage.HIDDEN = "HIDDEN"
SummaryPage.NOT_YET = "Not in effect yet."

SummaryPage.drawn = 0

local function isEgg(mon) return type(mon) == "table" and mon.isEgg == true end

-- The page's writes, { text, x, y } like the engine's placements, for a
-- Pokemon (`ab` = the mod's exports).  Nil when it has no ability.
function SummaryPage.placements(ab, mon)
  local id, slot = ab.of(mon)
  if not id then return nil end
  local out = {}
  local function put(text, x, y) out[#out + 1] = { text = text, x = x, y = y } end
  put(SummaryPage.LABEL, 0, 8)
  if slot == 3 then put(SummaryPage.HIDDEN, 14, 8) end
  put(ab.name(id) or id, 1, 10)
  local rows = ab.Abilities.rows(ab.text(id) or "", ab.Abilities.ROW)
  for i = 1, math.min(#rows, ab.Abilities.ROWS) do put(rows[i], 1, 11 + i) end
  if not ab.works(id) then put(SummaryPage.NOT_YET, 1, 16) end
  return out
end

-- Whether a menu has the fourth page now.
function SummaryPage.active(ab, party, menu)
  if not ab.on() then return false end
  if type(menu) ~= "table" or type(menu.mon) ~= "table" or isEgg(menu.mon) then return false end
  if party and party.summaryOn and party.summaryOn() then return false end
  return true
end

-- `partyExports()` returns gleaming_party's exports or nil (read each time:
-- that mod can be switched off).
function SummaryPage.install(Patch, SummaryMenu, Chrome, Font, ab, partyExports)
  local function on(menu) return SummaryPage.active(ab, partyExports(), menu) end
  local LAST = SummaryMenu.BLUE_PAGE or 3

  Patch.wrap(SummaryMenu, "turnPage", SummaryPage.TAG, function(original, self, delta, ...)
    if not on(self) then
      if self.page == SummaryPage.PAGE then self.page = LAST end
      return original(self, delta, ...)
    end
    local page = (self.page or 1) + delta
    if page > SummaryPage.PAGE then page = 1 end
    if page < 1 then page = SummaryPage.PAGE end
    self.page = page
  end)

  Patch.wrap(SummaryMenu, "update", SummaryPage.TAG, function(original, self, ...)
    local input = self.game and self.game.input
    if input and not self.moveDetail and on(self) and input:wasPressed("a")
      and not input:wasPressed("b") then
      if self.page == LAST then
        self:turnPage(1)
        return
      elseif self.page == SummaryPage.PAGE then
        self:close()
        return
      end
    end
    if self.page == SummaryPage.PAGE and not on(self) then self.page = LAST end
    return original(self, ...)
  end)

  Patch.wrap(SummaryMenu, "lowerColors", SummaryPage.TAG, function(original, self, ...)
    if self.page == SummaryPage.PAGE then
      local t = SummaryPage.TINT
      return { t, t, t, { 0, 0, 0 } }
    end
    return original(self, ...)
  end)

  Patch.wrap(SummaryMenu, "drawPageIndicators", SummaryPage.TAG, function(original, self, ...)
    if not on(self) then return original(self, ...) end
    for i, tx in ipairs(SummaryPage.SQUARES) do
      self:drawPageSquare(tx, 5, i == self.page, SummaryPage.PAGE_PALETTES[i])
    end
    -- Crystal's left arrow sat where the first square is now.
    love.graphics.setColor(0, 0, 0, 1)
    Chrome.print("◀", SummaryPage.LEFT_ARROW, 6)
    love.graphics.setColor(1, 1, 1, 1)
  end)

  Patch.wrap(SummaryMenu, "drawPanel", SummaryPage.TAG, function(original, self, ...)
    if self.page ~= SummaryPage.PAGE or self.moveDetail or not on(self) then
      return original(self, ...)
    end
    local list = SummaryPage.placements(ab, self.mon)
    if not list then
      self.page = LAST
      return original(self, ...)
    end
    local wasBattle = Font.useBattleExtra(true)
    Chrome.clear()
    self:drawPageBackground()
    self:drawUpperHalf()
    self:drawPlacements(list, self:lowerColors())
    Font.useBattleExtra(wasBattle)
    love.graphics.setColor(1, 1, 1, 1)
    SummaryPage.drawn = SummaryPage.drawn + 1
  end)
end

return SummaryPage
