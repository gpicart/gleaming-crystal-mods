-- The RECORDS page of Crystal's trainer card (docs/dev/events-plan.md,
-- gleaming_records PR 2).
--
-- Crystal's card has a status page and one or two badge pages; LEFT and
-- RIGHT go round them.  RECORDS is one more page after the last badge page,
-- in Crystal's own look: the top half of the card stays (as on the badge
-- pages), and the lower box lists the counters, one a row, the number on
-- the right.  The play time is left out: page 1 shows it.  With more rows
-- than the box holds (another mod's rows), UP and DOWN scroll and an arrow
-- shows there is more.  A and B close the card, as on a badge page.
--
-- No hook reaches the trainer card, so three of its functions are wrapped
-- (src/Patch.lua, permission engine_internals): `pages` (one more),
-- `update` (UP and DOWN on the page) and `drawPanel` (the page itself).
local CardPage = {}

-- The lower box's rows (tiles 10 to 15) and the value's right edge.
CardPage.FIRST_ROW = 10
CardPage.ROWS = 6
CardPage.LABEL_X = 2
CardPage.VALUE_END = 18
CardPage.CAPTION = "RECORDS"

-- The rows shown: every row but the play time, labels in Crystal's capitals.
function CardPage.list(rows)
  local out = {}
  for _, r in ipairs(rows or {}) do
    if r.key ~= "playTime" then
      out[#out + 1] = { key = r.key, label = tostring(r.label):upper(), value = tostring(r.value) }
    end
  end
  return out
end

-- The first row shown, kept inside the list.
function CardPage.clamp(top, count)
  local last = math.max(1, count - CardPage.ROWS + 1)
  return math.max(1, math.min(last, top or 1))
end

-- Installs the page.  `rows()` gives Counters.rows for the card's save.
function CardPage.install(TrainerCard, Chrome, Patch, rows)
  local crystalPages = TrainerCard.pages
  local function isRecords(card)
    return card.page == crystalPages(card) + 1
  end

  Patch.wrap(TrainerCard, "pages", "gleaming_records.pages", function(original, card, ...)
    return original(card, ...) + 1
  end)

  Patch.wrap(TrainerCard, "update", "gleaming_records.update", function(original, card, ...)
    local input = card.game and card.game.input
    if input and isRecords(card) then
      local count = #CardPage.list(rows(card))
      if input:wasPressed("down") then
        card.recordsTop = CardPage.clamp((card.recordsTop or 1) + 1, count)
      elseif input:wasPressed("up") then
        card.recordsTop = CardPage.clamp((card.recordsTop or 1) - 1, count)
      end
    end
    return original(card, ...)
  end)

  Patch.wrap(TrainerCard, "drawPanel", "gleaming_records.draw", function(original, card, ...)
    if not isRecords(card) then return original(card, ...) end
    local G = love.graphics
    Chrome.paletteFill(0, 0, 160, 144, Chrome.DEFAULT_BOX_PALETTE)
    card:drawTopHalf()
    card:frame(8, 6)
    -- The caption, on the row the two halves share, as STATUS and BADGES.
    card:print(CardPage.CAPTION, 2, 8)
    local list = CardPage.list(rows(card))
    local top = CardPage.clamp(card.recordsTop, #list)
    card.recordsTop = top
    for i = 0, CardPage.ROWS - 1 do
      local row = list[top + i]
      if not row then break end
      local ty = CardPage.FIRST_ROW + i
      card:print(row.label, CardPage.LABEL_X, ty)
      Chrome.printRightThrough(row.value, CardPage.VALUE_END, ty, card:colorsAt(CardPage.VALUE_END - 1, ty))
    end
    -- More below: Crystal's down arrow, at the box's corner.
    if top + CardPage.ROWS - 1 < #list then card:print("▼", 18, 15) end
    G.setColor(1, 1, 1, 1)
  end)
end

return CardPage
