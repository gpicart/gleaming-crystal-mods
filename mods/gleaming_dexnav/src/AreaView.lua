-- The DexNav's area screen, as a draw list (gleaming_ui's Draw.list
-- format): pure Lua, tested without LOVE.  160x144:
--
--   the bar     20 px, dark: the place in the game's font (the small font
--               when it is too long), a pill with the time of day shown
--               (yellow when it is now, grey otherwise; only where the
--               time matters), the count of the area's species caught
--               ("3/9") and a Poke Ball
--   the lines   four of 20 px from y 22: a way's tile (src/Icons.lua) on
--               its first line, then up to seven cells of 20 px, each the
--               species' icon (Crystal's party icon; a grey shape when
--               never seen) with a small ball on the corner when caught;
--               the picked cell on the picked colour with an orange
--               outline.  A way with more than seven species goes on to a
--               second line; more lines than four scroll
--   the footer  from y 102: the name in the game's font ("?????" when never
--               seen), the levels, the share's bar and percent, a state
--               line and the keys
--
-- The icons are { call = "icon", species, seen, x, y } and the game's font
-- is { call = "text", text, x, y, paper, ink }: drawn by the screen.
local Icons = require((...):gsub("AreaView$", "Icons"))

local AreaView = {}

AreaView.W, AreaView.H = 160, 144
AreaView.BAR_H = 20
AreaView.LINE_Y, AreaView.LINE_H, AreaView.LINES = 22, 20, 4
AreaView.TILE_X = 2
AreaView.CELL_X, AreaView.CELL_STEP, AreaView.CELL = 21, 20, 18
AreaView.PER_LINE = 7
AreaView.FOOT_Y = 102
AreaView.BAR_W = 80
AreaView.TEXT_W = 8

AreaView.NOW = { 248, 208, 88 }
AreaView.OTHER = { 150, 156, 172 }
AreaView.SHARE = { 40, 152, 96 }

AreaView.TIME_NAMES = { MORN = "Morn", DAY = "Day", NITE = "Night" }
AreaView.WAY_NAMES = {
  grass = "Grass", cave = "Cave", floor = "Floor", surf = "Surf",
  old = "Old Rod", good = "Good Rod", super = "Super Rod",
  headbutt = "Headbutt", rocksmash = "Rock Smash",
}
AreaView.HINT = "A Info  SEL Time  B Back"
AreaView.HINT_NO_TIME = "A Info  B Back"
AreaView.EMPTY = "No wild Pokemon here."

-- "PIDGEY" -> "Pidgey", "MR__MIME" -> "Mr. Mime", "NIDORAN_F" -> "Nidoran".
-- A name the game gives in capitals is put in mixed case, as every Gleaming
-- UI mod writes names; one that has lower case already is left alone.
function AreaView.mixedCase(text)
  text = tostring(text or "")
  if text:gsub("\195\169", ""):find("%l") then return text end
  return (text:gsub("[%a\128-\255']+", function(word)
    return word:sub(1, 1) .. word:sub(2):lower()
  end))
end

-- The display lines of the ways: each { way, first (the way's first
-- line), cells = { row... } }, at most PER_LINE cells a line.
function AreaView.lines(ways)
  local out = {}
  for _, way in ipairs(ways or {}) do
    local rows = way.rows or {}
    local i = 1
    repeat
      local line = { way = way, first = i == 1, cells = {} }
      for k = i, math.min(#rows, i + AreaView.PER_LINE - 1) do line.cells[#line.cells + 1] = rows[k] end
      out[#out + 1] = line
      i = i + AreaView.PER_LINE
    until i > #rows
  end
  return out
end

-- The first line shown so that line `index` is in view.
function AreaView.scrollFor(index, scroll, total)
  scroll = scroll or 0
  if index <= scroll then scroll = index - 1 end
  if index > scroll + AreaView.LINES then scroll = index - AreaView.LINES end
  return math.max(0, math.min(scroll, math.max(0, total - AreaView.LINES)))
end

-- A cursor move on the lines: { line, cell, scroll } after `key`.
function AreaView.move(lines, cur, key)
  local line, cell = cur.line or 1, cur.cell or 1
  local n = #lines
  if n == 0 then return { line = 1, cell = 1, scroll = 0 } end
  if key == "up" then line = (line - 2) % n + 1
  elseif key == "down" then line = line % n + 1
  elseif key == "left" then cell = cell - 1
  elseif key == "right" then cell = cell + 1 end
  local count = #lines[line].cells
  if key == "left" and cell < 1 then cell = count
  elseif key == "right" and cell > count then cell = 1 end
  cell = math.max(1, math.min(cell, count))
  return { line = line, cell = cell, scroll = AreaView.scrollFor(line, cur.scroll, n) }
end

-- "50%", "<1%" for a share under half a percent.
function AreaView.percent(share)
  local p = math.floor((share or 0) * 100 + 0.5)
  if p == 0 and (share or 0) > 0 then return "<1%" end
  return p .. "%"
end

function AreaView.levels(row)
  if not row.min then return nil end
  if row.min == row.max then return "Lv " .. row.min end
  return ("Lv %d-%d"):format(row.min, row.max)
end

-- The way's name for the state line: "Grass, day", "Cave, night", "Good
-- Rod, night", "Surf".
function AreaView.wayName(way)
  local id = Icons.forWay(way)
  local name = AreaView.WAY_NAMES[id] or tostring(id)
  if way.daytime and (way.way == "land" or way.item) then
    name = name .. ", " .. AreaView.TIME_NAMES[way.daytime]:lower()
  end
  return name
end

function AreaView.timeMatters(ways)
  for _, way in ipairs(ways or {}) do
    if way.way == "land" or way.item then return true end
  end
  return false
end

-- The bar's filled width (at least a pixel for a share above none).
function AreaView.barFill(share, width)
  if not share or share <= 0 then return 0 end
  return math.max(1, math.min(width, math.floor(share * width + 0.5)))
end

-- A small builder over a draw list.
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

-- The bar: the place, the time's pill, the count and the ball.
local function drawBar(b, state, kit)
  local C, SF = kit.Palette.COL, kit.SmallFont
  b.rect(C.bar, 0, 0, AreaView.W, AreaView.BAR_H)
  b.rect(C.barRule, 0, AreaView.BAR_H - 1, AreaView.W, 1)
  local right = AreaView.W - 4
  b.glyph(Icons.BALL, right - 9, 5)
  right = right - 12
  if state.total and state.total > 0 then
    local count = ("%d/%d"):format(state.caught or 0, state.total)
    b.small(count, right - SF.width(count), 7, C.white)
    right = right - SF.width(count) - 4
  end
  local timeName = AreaView.timeMatters(state.ways) and AreaView.TIME_NAMES[state.daytime] or nil
  local pillW = timeName and SF.width(timeName) + 7 or 0
  local place = AreaView.mixedCase(state.place or "")
  local room = right - 4 - (pillW > 0 and pillW + 4 or 0)
  local x = 4
  if #place * AreaView.TEXT_W <= room then
    b.text(place, x, 6, C.bar, C.white)
    x = x + #place * AreaView.TEXT_W + 4
  else
    place = kit.Draw.fit(place, room)
    b.small(place, x, 7, C.white)
    x = x + SF.width(place) + 4
  end
  if timeName then
    b.rect(state.now and AreaView.NOW or AreaView.OTHER, x, 5, pillW, 10, 3)
    b.small(timeName, x + 4, 7, C.ink)
  end
end

-- One line of cells at `y`; `index` is its number among all the lines.
local function drawLine(out, b, C, line, index, y, cur, chain)
  if line.first then
    local def = Icons.WAYS[Icons.forWay(line.way)]
    if def then
      b.rect(def.edge, AreaView.TILE_X, y + 1, Icons.TILE, Icons.TILE, 3)
      b.rect(def.tile, AreaView.TILE_X + 1, y + 2, Icons.TILE - 2, Icons.TILE - 2, 2)
      b.glyph(def, AreaView.TILE_X + 2, y + 3)
    end
  end
  for c, row in ipairs(line.cells) do
    local cx = AreaView.CELL_X + (c - 1) * AreaView.CELL_STEP
    if index == cur.line and c == cur.cell then
      b.rect(C.pickedOutline, cx - 1, y, AreaView.CELL + 2, AreaView.CELL + 1, 3)
      b.rect(C.picked, cx, y + 1, AreaView.CELL, AreaView.CELL - 1, 2)
    end
    out[#out + 1] = { call = "icon", species = row.species, seen = row.seen or row.caught, x = cx + 1, y = y + 1 }
    if row.caught then b.glyph(Icons.BALL_SMALL, cx + 11, y + 11) end
    if chain and chain.species == row.species then b.glyph(Icons.LINK, cx + 13, y + 2) end
  end
  b.rect(C.rule, 3, y + AreaView.LINE_H - 1, AreaView.W - 6, 1)
end

-- The footer: the picked species' name, levels, share and state.
local function drawFooter(b, state, kit, picked, way)
  local C, SF = kit.Palette.COL, kit.SmallFont
  local fy = AreaView.FOOT_Y
  b.rect(C.panel, 0, fy, AreaView.W, AreaView.H - fy)
  b.rect(C.rule, 0, fy, AreaView.W, 1)
  if picked then
    local seen = picked.seen or picked.caught
    local name = seen and AreaView.mixedCase(state.names and state.names[picked.species] or picked.species)
      or "?????"
    b.text(name, 5, fy + 4, C.panel, C.ink)
    local lv = AreaView.levels(picked)
    if lv then b.small(lv, AreaView.W - 5 - SF.width(lv), fy + 5, C.ink) end
    b.rect(C.rule, 5, fy + 16, AreaView.BAR_W, 4, 1)
    local fill = AreaView.barFill(picked.share, AreaView.BAR_W)
    if fill > 0 then b.rect(AreaView.SHARE, 5, fy + 16, fill, 4, 1) end
    b.small(AreaView.percent(picked.share), 5 + AreaView.BAR_W + 5, fy + 15, C.ink)
    local chain = state.chain
    local stateLine = (chain and chain.species == picked.species and ("Chain x" .. chain.count .. ". "))
      or (picked.caught and "Caught. ") or (seen and "Seen. ") or "Not seen yet. "
    b.small(stateLine .. AreaView.wayName(way), 5, fy + 24, C.grey)
  end
  local hint = AreaView.timeMatters(state.ways) and AreaView.HINT or AreaView.HINT_NO_TIME
  b.small(hint, AreaView.W - 5 - SF.width(hint), AreaView.H - 9, C.grey)
end

-- The draw list.  state: { place, daytime, now (the time shown is the
-- clock's), caught, total, ways, cursor = { line, cell, scroll }, names
-- (species -> its name), chain ({ species, count } or nil: the DexNav
-- chain, marked on its species' cell) }.  kit: gleaming_ui's exports.
function AreaView.view(state, kit)
  local C, SF = kit.Palette.COL, kit.SmallFont
  local out = {}
  local b = builder(out)
  b.rect(C.paper, 0, 0, AreaView.W, AreaView.H)
  drawBar(b, state, kit)
  local lines = AreaView.lines(state.ways)
  local cur = state.cursor or { line = 1, cell = 1, scroll = 0 }
  if #lines == 0 then
    b.small(AreaView.EMPTY, math.floor((AreaView.W - SF.width(AreaView.EMPTY)) / 2), 56, C.grey)
  end
  for k = 1, AreaView.LINES do
    local index = (cur.scroll or 0) + k
    if not lines[index] then break end
    drawLine(out, b, C, lines[index], index, AreaView.LINE_Y + (k - 1) * AreaView.LINE_H, cur, state.chain)
  end
  if (cur.scroll or 0) > 0 then b.small("^", AreaView.W - 6, AreaView.LINE_Y, C.grey) end
  if (cur.scroll or 0) + AreaView.LINES < #lines then b.small("v", AreaView.W - 6, AreaView.FOOT_Y - 8, C.grey) end
  local line = lines[cur.line]
  drawFooter(b, state, kit, line and line.cells[cur.cell], line and line.way)
  return out
end

return AreaView
