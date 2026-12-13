-- The DexNav's species card, as a draw list (gleaming_ui's Draw.list
-- format): pure Lua, tested without LOVE.  160x144:
--
--   the bar     20 px, dark: the place in the game's font and, at the
--               right, a pill with the way's tile and name ("Grass")
--   the picture a 60 px well at the left: Crystal's front picture (a grey
--               shape when never seen)
--   the facts   the name in the game's font ("?????" when never seen), the
--               types' pills ("???" when never seen), the levels, the
--               state ("Caught" in green, "Seen, not caught", "Not seen
--               yet") and, when WILD SCALING raised it, "Scaled from X"
--               in orange
--   where       a bar a time of day (morning, day, night; the clock's
--               time in yellow) with its share, or one "All" bar for a
--               way the time does not change
--               With a DexNav chain of this species "Where" gives its place
--               to the chain's mark, "Chain x12" and four pills (1 DV, 2 DV,
--               3 DV, Egg) lit from the count
--   the footer  the keys and, with DEXNAV CALL on, the call's button at
--               the right: "A Call" (navy, orange outline), or the reason it
--               cannot in grey ("Face a tree!")
--
-- The picture is { call = "pic", species, seen, x, y } and the game's font
-- is { call = "text", text, x, y, paper, ink }: drawn by the screen.
local base = (...):gsub("CardView$", "")
local AreaView = require(base .. "AreaView")
local Icons = require(base .. "Icons")
local Chain = require(base .. "Chain")

local CardView = {}

CardView.W, CardView.H = 160, 144
CardView.BAR_H = 20
CardView.WELL = { x = 3, y = 23, size = 60, pic = 2 }
CardView.COLUMN = 68
CardView.RIGHT = 156
CardView.WHERE_Y = 88
CardView.WHERE_ROW_Y, CardView.WHERE_STEP = 101, 9
CardView.PILL_W = 29
CardView.BAR_X, CardView.BAR_W = 38, 80
CardView.PERCENT_X = 122
CardView.FOOT_Y = 132
CardView.TEXT_W = 8

CardView.CAUGHT = { 40, 152, 96 }
CardView.SCALED = { 248, 128, 16 }

CardView.TIMES = { "MORN", "DAY", "NITE" }
CardView.HINT_NEXT = "LEFT/RIGHT Next"
CardView.HINT_BACK = "B Back"
CardView.HINT_SHORT = "B Back  L/R Next"
CardView.BUTTON_ON = { 32, 36, 56 }
CardView.UNSEEN = "?????"

-- The way's name on the bar's pill: "Grass", "Good Rod".
function CardView.wayLabel(way)
  local id = Icons.forWay(way)
  return AreaView.WAY_NAMES[id] or tostring(id)
end

function CardView.timeMatters(way)
  return way ~= nil and (way.way == "land" or way.item ~= nil)
end

-- The species' share on `way` in another list of ways (the same way
-- seen at another time of day): 0 when it is not there.
local function shareIn(ways, way, species)
  for _, w in ipairs(ways or {}) do
    if w.way == way.way and w.item == way.item then
      for _, row in ipairs(w.rows or {}) do
        if row.species == species then return row.share or 0 end
      end
      return 0
    end
  end
  return 0
end

-- The "Where" rows: { label, share, now } a time of day for a way the time
-- changes (byTime = { MORN = ways, DAY = ways, NITE = ways }), or the one
-- "All" row with the row's own share.
function CardView.where(way, row, byTime, nowTime)
  if not CardView.timeMatters(way) then
    return { { label = "All", share = row.share or 0, now = true } }
  end
  local out = {}
  for _, time in ipairs(CardView.TIMES) do
    out[#out + 1] = {
      label = AreaView.TIME_NAMES[time], share = shareIn(byTime and byTime[time], way, row.species),
      now = time == nowTime, time = time,
    }
  end
  return out
end

-- The first table species WILD SCALING raised this one from, or nil.
function CardView.scaledFrom(row)
  for _, b in ipairs(row.bases or {}) do
    if b ~= row.species then return b end
  end
  return nil
end

-- The state line and its colour key ("caught" or "grey").
function CardView.stateLine(row)
  if row.caught then return "Caught", "caught" end
  if row.seen then return "Seen, not caught", "grey" end
  return "Not seen yet", "grey"
end

local function builder(out)
  local b = {}
  function b.rect(colour, x, y, w, h, r) out[#out + 1] = { rect = colour, x = x, y = y, w = w, h = h, r = r } end
  function b.small(text, x, y, colour) out[#out + 1] = { small = text, x = x, y = y, colour = colour } end
  function b.text(t, x, y, paper, ink)
    out[#out + 1] = { call = "text", text = t, x = x, y = y, paper = paper, ink = ink }
  end
  function b.glyph(def, x, y) out[#out + 1] = { glyph = def.rows, inks = def.ink, x = x, y = y } end
  return b
end

-- The bar: the place and the way's pill.
local function drawBar(b, state, kit)
  local C, SF = kit.Palette.COL, kit.SmallFont
  b.rect(C.bar, 0, 0, CardView.W, CardView.BAR_H)
  b.rect(C.barRule, 0, CardView.BAR_H - 1, CardView.W, 1)
  local left = CardView.RIGHT
  local def = state.way and Icons.WAYS[Icons.forWay(state.way)]
  if def then
    local label = CardView.wayLabel(state.way)
    local w = SF.width(label) + 24
    left = CardView.RIGHT - w
    b.rect(def.edge, left, 2, w, 16, 4)
    b.rect(def.tile, left + 1, 3, w - 2, 14, 3)
    b.glyph(def, left + 2, 4)
    b.small(label, left + 17, 7, C.ink)
  end
  local place = AreaView.mixedCase(state.place or "")
  local room = left - 8
  if #place * CardView.TEXT_W <= room then
    b.text(place, 4, 6, C.bar, C.white)
  else
    b.small(kit.Draw.fit(place, room), 4, 7, C.white)
  end
end

-- The picture's well and the facts beside it.
local function drawFacts(out, b, state, kit)
  local C, Draw = kit.Palette.COL, kit.Draw
  local row = state.row
  local seen = row.seen or row.caught
  local well = CardView.WELL
  b.rect(C.rule, well.x, well.y, well.size, well.size, 4)
  b.rect(C.paper, well.x + 1, well.y + 1, well.size - 2, well.size - 2, 3)
  out[#out + 1] = { call = "pic", species = row.species, seen = seen, x = well.x + well.pic, y = well.y + well.pic }
  local x = CardView.COLUMN
  local name = seen and AreaView.mixedCase(state.name or row.species) or CardView.UNSEEN
  b.text(name, x, 25, C.paper, C.ink)
  local types = seen and state.types or { "UNKNOWN_T" }
  local tx, ty = x, 37
  for i, t in ipairs(types or {}) do
    local w = Draw.pillWidth(Draw.typeName(t))
    if i > 1 and tx + w > CardView.RIGHT then tx, ty = x, ty + Draw.PILL_H + 2 end
    Draw.typePill(out, t, tx, ty)
    tx = tx + w + 2
  end
  local y = ty + Draw.PILL_H + 5
  local lv = AreaView.levels(row)
  if lv then b.small(lv, x, y, C.ink); y = y + 10 end
  local text, key = CardView.stateLine(row)
  b.small(text, x, y, key == "caught" and CardView.CAUGHT or C.grey)
  y = y + 10
  if seen and state.scaledFrom then
    b.small(kit.Draw.fit("Scaled from " .. AreaView.mixedCase(state.scaledFrom), CardView.RIGHT - x), x, y,
      CardView.SCALED)
  end
end

-- The where rows: a pill, the share's bar, the percent.
local function drawWhere(b, state, kit)
  local C = kit.Palette.COL
  b.rect(C.rule, 4, CardView.WHERE_Y, CardView.W - 8, 1)
  if state.chain then
    local row = Chain.row(state.chain, state.chainUnit)
    b.glyph(Icons.LINK, 5, CardView.WHERE_Y + 6)
    b.small(row.text, 12, CardView.WHERE_Y + 4, CardView.SCALED)
    local x = CardView.W - 5
    for i = #row.pills, 1, -1 do
      local p = row.pills[i]
      local w = kit.SmallFont.width(p.label) + 6
      x = x - w
      b.rect(p.lit and CardView.SCALED or C.rule, x, CardView.WHERE_Y + 3, w, 8, 3)
      b.small(p.label, x + 3, CardView.WHERE_Y + 4, p.lit and C.white or C.grey)
      x = x - 2
    end
  else
    b.small("Where", 5, CardView.WHERE_Y + 4, C.grey)
  end
  for i, w in ipairs(state.where or {}) do
    local y = CardView.WHERE_ROW_Y + (i - 1) * CardView.WHERE_STEP
    b.rect(w.now and AreaView.NOW or AreaView.OTHER, 5, y, CardView.PILL_W, 8, 3)
    b.small(w.label, 8, y + 1, C.ink)
    b.rect(C.rule, CardView.BAR_X, y + 2, CardView.BAR_W, 4)
    local fill = AreaView.barFill(w.share, CardView.BAR_W)
    if fill > 0 then b.rect(AreaView.SHARE, CardView.BAR_X, y + 2, fill, 4) end
    if (w.share or 0) > 0 then
      b.small(AreaView.percent(w.share), CardView.PERCENT_X, y + 1, C.ink)
    else
      b.small("-", CardView.PERCENT_X, y + 1, C.grey)
    end
  end
end

-- The draw list.  state: { place, way, row (a Rows row), name (the
-- species' name), types, scaledFrom (a species' name, or nil), where
-- (CardView.where), more (another species to go to), button ({ label, ok }
-- or nil: the call's, src/Call.lua), chain (the DexNav chain's count when
-- it is this species', or nil) }.  kit: gleaming_ui's exports.
function CardView.view(state, kit)
  local C, SF = kit.Palette.COL, kit.SmallFont
  local out = {}
  local b = builder(out)
  b.rect(C.paper, 0, 0, CardView.W, CardView.H)
  drawBar(b, state, kit)
  if state.row then
    drawFacts(out, b, state, kit)
    drawWhere(b, state, kit)
  end
  local fy = CardView.FOOT_Y
  b.rect(C.panel, 0, fy, CardView.W, CardView.H - fy)
  b.rect(C.rule, 0, fy, CardView.W, 1)
  local button = state.button
  if button then
    b.small(state.more and CardView.HINT_SHORT or CardView.HINT_BACK, 5, fy + 3, C.grey)
    local w = SF.width(button.label) + 10
    local x = CardView.W - 5 - w
    b.rect(button.ok and CardView.SCALED or C.rule, x, fy + 1, w, 10, 3)
    b.rect(button.ok and CardView.BUTTON_ON or C.rule, x + 1, fy + 2, w - 2, 8, 2)
    b.small(button.label, x + 5, fy + 3, button.ok and C.white or C.grey)
  else
    if state.more then b.small(CardView.HINT_NEXT, 5, fy + 3, C.grey) end
    b.small(CardView.HINT_BACK, CardView.W - 5 - SF.width(CardView.HINT_BACK), fy + 3, C.grey)
  end
  return out
end

return CardView
