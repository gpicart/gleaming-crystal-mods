-- The RECORDS pages of Crystal's trainer card (docs/dev/events-plan.md,
-- gleaming_records PRs 2 and 3).
--
-- Crystal's card has a status page and one or two badge pages; LEFT and
-- RIGHT go round them.  The mod's pages come after the last badge page, in
-- Crystal's own look: the top half of the card stays (as on the badge
-- pages), and the lower box lists rows, one a row, the value on the right.
--
--   RECORDS     the counters (the play time is left out: page 1 shows it)
--   RECORDS 2   the marks, ■ once done, - until then
--   COMPLETION  how much is done, row by row, and the total on the right
--
-- With more rows than the box holds, UP and DOWN scroll and an arrow shows
-- there is more.  A and B close the card, as on a badge page.
--
-- No hook reaches the trainer card, so three of its functions are wrapped
-- (src/Patch.lua, permission engine_internals): `pages` (the mod's pages
-- more), `update` (UP and DOWN) and `drawPanel` (the pages themselves).
local CardPage = {}

-- The lower box's rows (tiles 10 to 15) and the value's right edge.
CardPage.FIRST_ROW = 10
CardPage.ROWS = 6
CardPage.LABEL_X = 2
CardPage.VALUE_END = 18
CardPage.DONE = "■"
CardPage.NOT_YET = "-"

-- The counters' rows shown: every row but the play time, labels in
-- Crystal's capitals.
function CardPage.list(rows)
  local out = {}
  for _, r in ipairs(rows or {}) do
    if r.key ~= "playTime" then
      out[#out + 1] = { key = r.key, label = tostring(r.label):upper(), value = tostring(r.value) }
    end
  end
  return out
end

-- The marks' rows: ■ or -.
function CardPage.marks(rows)
  local out = {}
  for _, r in ipairs(rows or {}) do
    local value = r.done and CardPage.DONE or CardPage.NOT_YET
    out[#out + 1] = { key = r.key, label = tostring(r.label):upper(), value = value }
  end
  return out
end

-- The completion's rows: have/all.
function CardPage.counts(rows)
  local out = {}
  for _, r in ipairs(rows or {}) do
    local value = ("%d/%d"):format(r.have or 0, r.all or 0)
    out[#out + 1] = { key = r.key, label = tostring(r.label):upper(), value = value }
  end
  return out
end

-- Crystal's font has no "%": an 8x8 one drawn in the text's black, on
-- the text's white paper.
CardPage.PERCENT = {
  ".##...#.",
  ".##..#..",
  "....#...",
  "...#....",
  "..#.....",
  ".#..##..",
  "#...##..",
}
function CardPage.drawPercent(px, py)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", px, py, 8, 8)
  love.graphics.setColor(0, 0, 0, 1)
  for y, line in ipairs(CardPage.PERCENT) do
    for x = 1, #line do
      if line:sub(x, x) == "#" then love.graphics.rectangle("fill", px + x - 1, py + y - 1, 1, 1) end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- The first row shown, kept inside the list.
function CardPage.clamp(top, count)
  local last = math.max(1, count - CardPage.ROWS + 1)
  return math.max(1, math.min(last, top or 1))
end

-- Installs the pages: `pages` is a list of { caption, rows = function(card)
-- -> { { label, value } } }, in order.
function CardPage.install(TrainerCard, Chrome, Patch, pages)
  local crystalPages = TrainerCard.pages
  -- The mod's page shown, or nil on one of Crystal's.
  local function ours(card)
    local n = card.page - crystalPages(card)
    return n >= 1 and pages[n] or nil, n
  end

  Patch.wrap(TrainerCard, "pages", "gleaming_records.pages", function(original, card, ...)
    return original(card, ...) + #pages
  end)

  Patch.wrap(TrainerCard, "update", "gleaming_records.update", function(original, card, ...)
    local input = card.game and card.game.input
    local page, n = ours(card)
    if input and page then
      card.recordsTop = card.recordsTop or {}
      local count = #page.rows(card)
      if input:wasPressed("down") then
        card.recordsTop[n] = CardPage.clamp((card.recordsTop[n] or 1) + 1, count)
      elseif input:wasPressed("up") then
        card.recordsTop[n] = CardPage.clamp((card.recordsTop[n] or 1) - 1, count)
      end
    end
    return original(card, ...)
  end)

  Patch.wrap(TrainerCard, "drawPanel", "gleaming_records.draw", function(original, card, ...)
    local page, n = ours(card)
    if not page then return original(card, ...) end
    Chrome.paletteFill(0, 0, 160, 144, Chrome.DEFAULT_BOX_PALETTE)
    card:drawTopHalf()
    card:frame(8, 6)
    -- The caption, on the row the two halves share, as STATUS and BADGES.
    card:print(page.caption, 2, 8)
    -- A share on the caption's row, right (the COMPLETION total).
    if page.percent then
      local pct = tostring(page.percent(card))
      Chrome.printRightThrough(pct, CardPage.VALUE_END - 1, 8, card:colorsAt(CardPage.VALUE_END - 2, 8))
      CardPage.drawPercent((CardPage.VALUE_END - 1) * 8, 8 * 8)
    end
    local list = page.rows(card)
    card.recordsTop = card.recordsTop or {}
    local top = CardPage.clamp(card.recordsTop[n], #list)
    card.recordsTop[n] = top
    for i = 0, CardPage.ROWS - 1 do
      local row = list[top + i]
      if not row then break end
      local ty = CardPage.FIRST_ROW + i
      card:print(row.label, CardPage.LABEL_X, ty)
      Chrome.printRightThrough(row.value, CardPage.VALUE_END, ty, card:colorsAt(CardPage.VALUE_END - 1, ty))
    end
    -- More below: Crystal's down arrow, at the box's corner.
    if top + CardPage.ROWS - 1 < #list then card:print("▼", 18, 15) end
    love.graphics.setColor(1, 1, 1, 1)
  end)
end

return CardPage
