-- The mail, drawn in the bag's look (docs/dev/screens-rest-plan.md, PR 4),
-- Gleaming Crystal's mail on the original Crystal.
--
-- The engine keeps the model of each screen: MailRead (a letter) and
-- MailboxMenu (the player's PC's MAILBOX, its submenu and its questions).
-- This module draws:
--
--   the letter   the bag's bar with a pink "Mail" tile and the
--                stationery's name; a white sheet on the stationery's paper
--                colour, ruled, the message in the game's font on Crystal's
--                two lines of sixteen, "From" and the author at the bottom
--                right, the item's drawing at the bottom left; the holder's
--                icon and name under the sheet when the letter is read from
--                the party.  The ten stationeries' art is not in the
--                engine's data, so each is its own paper colour
--   the mailbox  the bag's cards, five in view: the mail's drawing, the
--                author in the game's font, the start of the message in the
--                small font; "3/10" on the bar.  The engine's submenu, its
--                lines and its yes / no are drawn by the engine over the
--                cards (gleaming_ui's MENUS gives the submenu its highlight)
--
-- The mail's keyboard is the naming screen's pull request (PR 3).
--
-- The pure parts (the sheet, the cards, the scroll, the count) work without
-- LOVE, for the tests.
local MODULE = ...
local BagView = require((MODULE:gsub("MailView$", "BagView")))
local BagIcons = require((MODULE:gsub("MailView$", "BagIcons")))

local MailView = {}

local function SmallFont() return BagView.SmallFont end

MailView.TITLE, MailView.BOX_TITLE = "Mail", "Mailbox"
MailView.FROM = "From"
MailView.HELD_BY = "Held by "
-- Crystal's MAILBOX holds ten letters (MAILBOX_CAPACITY).
MailView.CAPACITY = 10
MailView.ROWS = BagView.ROWS
MailView.SHEET = { x = 6, y = 27, w = 148, h = 93 }
MailView.LINE_X, MailView.LINE_Y, MailView.LINE_STEP = 16, 42, 14
MailView.RULE_Y, MailView.RULES = 52, 4
MailView.PREVIEW_W = 118
MailView.HOLDER_Y = 124

-- The paper colour of each stationery, by the mail item's id.
MailView.PAPER = {
  FLOWER_MAIL = { 248, 224, 228 }, SURF_MAIL = { 208, 228, 248 }, LITEBLUEMAIL = { 216, 236, 248 },
  PORTRAITMAIL = { 244, 232, 200 }, LOVELY_MAIL = { 248, 212, 224 }, EON_MAIL = { 232, 220, 244 },
  MORPH_MAIL = { 228, 220, 248 }, BLUESKY_MAIL = { 204, 232, 248 }, MUSIC_MAIL = { 220, 240, 212 },
  MIRAGE_MAIL = { 248, 240, 204 },
}
MailView.DEFAULT_PAPER = { 244, 232, 200 }
MailView.COLOURS = { pink = BagIcons.POCKETS.MAIL.colour, rule = { 232, 208, 216 }, shadow = { 150, 140, 120 } }

-- The paper colour of a stationery (an unknown one gets the default).
function MailView.paper(itemId)
  return MailView.PAPER[tostring(itemId or "")] or MailView.DEFAULT_PAPER
end

-- The stationery's name: the item's in mixed case ("Flower Mail"), else its
-- id in words.
function MailView.itemName(items, id)
  local def = items and items[id]
  local name = def and def.name or tostring(id or ""):gsub("_", " ")
  name = tostring(name):lower()
  -- Crystal's LITEBLUEMAIL and PORTRAITMAIL are one word.
  name = name:gsub("mail$", " mail"):gsub("%s+", " "):gsub("^ ", "")
  return (name:gsub("(%a)([%w]*)", function(a, b) return a:upper() .. b end))
end

-- Names in mixed case, as Gleaming writes them ("LYRA" -> "Lyra"):
-- gleaming_ui's Menus.label (MailView.use), else as they are.
MailView.label = function(text) return text end
function MailView.use(kit)
  if kit and kit.Menus and type(kit.Menus.label) == "function" then MailView.label = kit.Menus.label end
end

-- What a letter shows: { lines = { top, bottom }, author, paper, item,
-- name, holder }.  opts.lines(entry) is the engine's Mail.lines.
function MailView.sheet(entry, opts)
  opts = opts or {}
  entry = type(entry) == "table" and entry or {}
  local top, bottom = "", ""
  if opts.lines then top, bottom = opts.lines(entry) end
  local out = { lines = {}, author = MailView.label(entry.author or ""), item = entry.type,
    paper = MailView.paper(entry.type),
    name = MailView.itemName(opts.items, entry.type), holder = opts.holder }
  if top and top ~= "" then out.lines[#out.lines + 1] = top end
  if bottom and bottom ~= "" then out.lines[#out.lines + 1] = bottom end
  return out
end

-- A letter's message on one line, for a card's preview.  Crystal's "#"
-- (POKé, one glyph of the game's font) is spelled out for the small font.
function MailView.plain(message)
  local s = tostring(message or ""):gsub("#", "Pok\xc3\xa9")
  return (s:gsub("[\n\f]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- The mailbox's cards in view: { index, entry, author, preview, item, y,
-- picked }.  `fit(text, width)` cuts the preview (the small font's).
function MailView.cards(menu, box, fit)
  local out = {}
  for k = 1, MailView.ROWS do
    local i = (menu.scroll or 0) + k
    local entry = box[i]
    if not entry then break end
    local preview = MailView.plain(entry.message)
    if fit then preview = fit(preview, MailView.PREVIEW_W) end
    out[#out + 1] = { index = i, entry = entry, author = MailView.label(entry.author or ""), preview = preview,
      item = entry.type,
      y = BagView.CARD_Y + (k - 1) * BagView.CARD_H, picked = i == menu.index }
  end
  return out
end

-- The engine's clampIndex on five rows in place of its four.
function MailView.clampIndex(menu, total)
  if total == 0 then
    menu.index, menu.scroll = 1, 0
    return
  end
  if menu.index > total then menu.index = total end
  if menu.index < 1 then menu.index = 1 end
  if menu.index <= menu.scroll then
    menu.scroll = menu.index - 1
  elseif menu.index > menu.scroll + MailView.ROWS then
    menu.scroll = menu.index - MailView.ROWS
  end
  menu.scroll = math.max(0, math.min(menu.scroll, math.max(0, total - MailView.ROWS)))
end

-- "3/10".
function MailView.count(total)
  return ("%d/%d"):format(total, MailView.CAPACITY)
end

-- The cursor is hollow while the submenu, a line or a question is up.
function MailView.hollow(menu)
  return menu.submenu ~= nil or menu.message ~= nil or menu.confirm ~= nil
end

-- ------------------------------------------------------------ drawing

local COL = BagView.COLOURS
local MC = MailView.COLOURS
local function P() return BagView.paint end

function MailView.drawBar(title, right)
  local p, SF = P(), SmallFont()
  p.fill(COL.bar, 0, 0, BagView.W, BagView.BAR_H)
  p.fill(COL.barRule, 0, BagView.BAR_H - 1, BagView.W, 1)
  local c = MC.pink
  local w = BagView.NAME_DX + SF.width(title) + 5
  local dark = { math.floor(c[1] * 0.6), math.floor(c[2] * 0.6), math.floor(c[3] * 0.6) }
  p.fill(dark, BagView.BAR_X, BagView.TILE_Y, w, BagView.TILE_H, 3)
  p.fill(c, BagView.BAR_X, BagView.TILE_Y, w, BagView.TILE_H - 1, 3)
  local img = BagIcons.image("MAIL")
  if img then
    p.colour(COL.white)
    love.graphics.draw(img, BagView.BAR_X + 2, BagView.TILE_Y + 1)
  end
  SF.print(title, BagView.BAR_X + BagView.NAME_DX, BagView.TILE_Y + 3, COL.white)
  if right and right ~= "" then
    right = SF.fit(right, BagView.RIGHT - (BagView.BAR_X + w + 6))
    SF.print(right, BagView.RIGHT - SF.width(right), 6, COL.dimGlyph)
  end
end

-- ctx.items (the game's item records), ctx.mini(mon, x, y),
-- ctx.monName(mon).
function MailView.drawSheet(s, ctx)
  ctx = ctx or {}
  local p, SF = P(), SmallFont()
  p.fill(s.paper, 0, 0, BagView.W, BagView.H)
  MailView.drawBar(MailView.TITLE, s.name)
  local b = MailView.SHEET
  p.fill(MC.shadow, b.x + 1, b.y + 2, b.w, b.h, 4)
  p.fill(COL.bar, b.x, b.y, b.w, b.h, 4)
  p.fill(COL.paper, b.x + 1, b.y + 1, b.w - 2, b.h - 2, 3)
  for i = 0, MailView.RULES - 1 do
    p.fill(MC.rule, b.x + 8, MailView.RULE_Y + i * MailView.LINE_STEP, b.w - 16, 1)
  end
  for i, line in ipairs(s.lines) do
    p.text(line, MailView.LINE_X, MailView.LINE_Y + (i - 1) * MailView.LINE_STEP, COL.paper, COL.ink)
  end
  if s.item then
    local def = ctx.items and ctx.items[s.item]
    BagView.drawItem(s.item, def, b.x + 6, b.y + 63)
  end
  if s.author ~= "" then
    local right = b.x + b.w - 8
    SF.print(MailView.FROM, right - SF.width(MailView.FROM), b.y + 70, COL.grey)
    p.text(s.author, right - p.textWidth(s.author), b.y + 79, COL.paper, COL.ink)
  end
  if s.holder then
    if ctx.mini then ctx.mini(s.holder, 6, MailView.HOLDER_Y) end
    local name = MailView.label(ctx.monName and ctx.monName(s.holder) or "")
    SF.print(MailView.HELD_BY .. name, 26, MailView.HOLDER_Y + 5, COL.ink)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- ctx.items.
function MailView.drawBox(menu, box, ctx)
  ctx = ctx or {}
  local p, SF = P(), SmallFont()
  p.fill(COL.paper, 0, 0, BagView.W, BagView.H)
  MailView.drawBar(MailView.BOX_TITLE, MailView.count(#box))
  local hollow = MailView.hollow(menu)
  for k, card in ipairs(MailView.cards(menu, box, SF.fit)) do
    local y = card.y
    local paper = card.picked and COL.picked or COL.paper
    if card.picked then p.fill(COL.picked, 0, y, BagView.W, BagView.CARD_H)
    elseif k > 1 then p.fill(COL.rule, 8, y, BagView.W - 16, 1) end
    local def = ctx.items and ctx.items[card.item]
    BagView.drawItem(card.item, def, BagView.ICON_X, y + 2)
    p.text(card.author, BagView.TEXT_X, y + 3, paper, COL.ink)
    SF.print(card.preview, BagView.TEXT_X, y + 14, card.picked and COL.pickedGrey or COL.grey)
    if card.picked then p.cursor(0, y + 8, hollow) end
  end
  if (menu.scroll or 0) > 0 then p.arrow(0, BagView.CARD_Y + 1, true) end
  if (menu.scroll or 0) + MailView.ROWS < #box then p.arrow(0, 140, false) end
  love.graphics.setColor(1, 1, 1, 1)
end

return MailView
