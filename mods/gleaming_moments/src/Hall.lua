-- The Hall of Fame (docs/dev/screens-rest-plan.md, decision 14): the
-- induction and the PC's viewer.
--
-- The engine's HallOfFame keeps the slides (the scroll registers), the
-- cries, the music, the timings and the roster.  This mod:
--
--   * draws every phase under a gold "Hall of Fame" bar: the slides on the
--     stage (the engine's scrolled pictures, moved onto it and cut to it),
--     each Pokemon's card under it (nickname, gender, shiny star, level,
--     types, number, species, ID: what the roster keeps), "1/6" at the
--     bar's right;
--   * ends the induction on the team's photo in place of the player's
--     panel: the party around the player, the name, "Champion", the play
--     time, the badges, the Pokedex and the day, "No.n" at the bar's right.
--     It stays up until A or B;
--   * opens each team of the PC's viewer on its photo: A walks its Pokemon
--     and comes back to the photo after the last, A again, START or right
--     goes to the next team, left to the one before, B leaves.
--
-- The photo's caption is what the player had on the day the team was
-- inducted, kept in this mod's save bucket by win count (the roster itself
-- keeps only the Pokemon).  A team inducted before the mod was installed
-- has a photo with the name alone.
local Stage = require((...):gsub("Hall$", "Stage"))

local Hall = {}

Hall.TAG = "gleaming_moments.hall"
Hall.TEXT = {
  count = "%d/%d", no = "No.%d", dex = "No.%03d", id = "ID %05d", lv = "Lv", champion = "Champion",
  time = "Time %d:%02d", line = "%d badges, Pok\xc3\xa9dex %d", date = "%d %s %d",
}
local TEXT = Hall.TEXT
Hall.MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }

-- Where the engine's pictures go on the stage: its front pictures sit in a
-- 56 px box at (48,40), its back pictures end at y 104, the player's front
-- picture at (96,40).  The stage's box is at (52,30).
Hall.SHIFT = { front = { 4, -10 }, back = { 4, -18 }, player = { -44, -10 } }
Hall.STAGE = { 0, Stage.TOP, Stage.W, Stage.BOTTOM - Stage.TOP }

-- The card under the stage.
Hall.CARD = { x = 2, y = 98, w = 154, h = 42 }
-- The photo: its frame, the inside the pictures are cut to, the two rows.
Hall.FRAME = { x = 3, y = 23, w = 154, h = 87 }
Hall.INSIDE = { 4, 24, 151, 85 }
Hall.BACK_Y, Hall.FRONT_Y = 26, 50
Hall.PLAYER_X = 52
Hall.FRONT_X = { 12, 94 }
Hall.BACK_STEP = 64

-- How many times the stage, the cards and the photo were drawn, and the
-- last photo's caption and card's view (the driver's).
Hall.drawn = { stage = 0, card = 0, photo = 0 }
Hall.last = { photo = nil, card = nil }

-- A day, { year, month, day }, as "26 Nov 2026"; nil when none is kept.
function Hall.dateText(date)
  if type(date) ~= "table" or not tonumber(date.year) then return nil end
  return TEXT.date:format(tonumber(date.day) or 1, Hall.MONTHS[tonumber(date.month) or 1] or "", date.year)
end

-- ------------------------------------------------------------ the photo

-- The places of `count` Pokemon (1 to 6) and the player, in drawing order:
-- { x, y, mon = index } or { x, y, player = true }.  The first and the
-- last stand in front beside the player, the others in a row behind,
-- centred.
function Hall.places(count)
  count = math.max(0, math.min(6, math.floor(tonumber(count) or 0)))
  local out = {}
  local back = math.max(0, count - 2)
  local step = back > 1 and math.min(Hall.BACK_STEP, 100 / (back - 1)) or 0
  for i = 1, back do
    out[#out + 1] = { x = math.floor(Hall.PLAYER_X + (i - (back + 1) / 2) * step + 0.5), y = Hall.BACK_Y,
      mon = i + 1 }
  end
  if count == 1 then
    out[#out + 1] = { x = 30, y = Hall.FRONT_Y, mon = 1 }
    out[#out + 1] = { x = 74, y = Hall.FRONT_Y, player = true }
    return out
  end
  if count >= 2 then
    out[#out + 1] = { x = Hall.FRONT_X[1], y = Hall.FRONT_Y, mon = 1 }
    out[#out + 1] = { x = Hall.FRONT_X[2], y = Hall.FRONT_Y, mon = count }
  end
  out[#out + 1] = { x = Hall.PLAYER_X, y = Hall.FRONT_Y, player = true }
  return out
end

-- The caption kept for a team: the engine's Save.summary (name, badges,
-- caught, hours, minutes) and the day (`now`, an os.date("*t") table).
function Hall.caption(summary, now)
  if type(summary) ~= "table" then return nil end
  local out = { name = summary.name, badges = summary.badges or 0, caught = summary.caught or 0,
    hours = summary.hours or 0, minutes = summary.minutes or 0 }
  if type(now) == "table" and now.year then out.date = { year = now.year, month = now.month, day = now.day } end
  return out
end

-- The photo's draw list: the bar ("No.n"), the frame, a { call = "photo" }
-- for the pictures, the caption.  `caption` is a kept one, or { name }
-- alone for a team with none.
function Hall.photo(kit, winCount, caption, showNext)
  local out = {}
  local C, SF = kit.Palette.COL, kit.SmallFont
  local gold = Stage.MOMENTS.hall.colour
  out[#out + 1] = { rect = C.paper, x = 0, y = 0, w = Stage.W, h = Stage.H }
  Stage.bar(kit, out, "hall", TEXT.no:format(tonumber(winCount) or 1))
  local F = Hall.FRAME
  out[#out + 1] = { rect = gold, x = F.x, y = F.y, w = F.w, h = F.h, r = 4 }
  out[#out + 1] = { rect = Stage.tint(gold, 4), x = F.x + 1, y = F.y + 1, w = F.w - 2, h = F.h - 2, r = 3 }
  out[#out + 1] = { call = "ellipse", colour = Stage.tint(gold, 2), x = 10, y = 86, w = 139, h = 20 }
  out[#out + 1] = { call = "photo" }
  caption = caption or {}
  local name = tostring(caption.name or "")
  out[#out + 1] = { call = "text", text = name, x = 6, y = 114, paper = C.paper, ink = C.ink }
  kit.Draw.pill(out, TEXT.champion, 6 + 8 * #name + 4, 113, gold)
  if caption.hours then
    local time = TEXT.time:format(math.floor(caption.hours), math.floor(caption.minutes or 0))
    out[#out + 1] = { small = time, x = 156 - SF.width(time), y = 115, colour = C.ink }
    local date = Hall.dateText(caption.date)
    if date then out[#out + 1] = { small = date, x = 156 - SF.width(date), y = 124, colour = C.grey } end
    out[#out + 1] = { small = kit.Draw.fit(TEXT.line:format(caption.badges or 0, caption.caught or 0), 104), x = 6,
      y = 128, colour = C.grey }
  end
  if showNext ~= false then
    out[#out + 1] = { small = Stage.NEXT, x = 156 - SF.width(Stage.NEXT), y = 134, colour = C.pickedOutline }
  end
  return out
end

-- ------------------------------------------------------------ one Pokemon

-- The bar and the stage, with `note` at the bar's right.
function Hall.stage(kit, note)
  local out = { { rect = kit.Palette.COL.paper, x = 0, y = 0, w = Stage.W, h = Stage.H } }
  Stage.stage(kit, out, "hall")
  Stage.bar(kit, out, "hall", note)
  return out
end

-- The card's view from a roster row and its species row.
function Hall.view(mon, def)
  mon, def = mon or {}, def or {}
  return {
    name = Stage.mixed(mon.nickname or mon.name or def.name or mon.species), gender = mon.gender,
    shiny = mon.shiny and true or false, level = tonumber(mon.level) or 1, types = Stage.typesOf(def.types),
    dex = tonumber(def.dex), species = Stage.mixed(def.name or mon.species), id = tonumber(mon.otId) or 0,
  }
end

-- The card: name, gender and star, level; the types and the number; the
-- species and the ID.
function Hall.card(kit, view, out)
  out = out or {}
  local C, K, SF = kit.Palette.COL, Hall.CARD, kit.SmallFont
  kit.Draw.card(out, K.x, K.y, K.w, K.h, C.paper, Stage.MOMENTS.hall.colour)
  local x, right = K.x + 6, K.x + K.w - 6
  local name = view.name or ""
  out[#out + 1] = { call = "text", text = name, x = x, y = 104, paper = C.paper, ink = C.ink }
  local nx = x + 8 * #name + 1
  local mark, markColour = kit.Draw.gender(view.gender)
  if mark then
    out[#out + 1] = { small = mark, x = nx, y = 105, colour = markColour }
    nx = nx + SF.width(mark) + 2
  end
  if view.shiny then out[#out + 1] = { glyph = Stage.STAR, x = nx, y = 104, colour = C.gold } end
  local lv = TEXT.lv .. tostring(view.level or 1)
  out[#out + 1] = { small = lv, x = right - SF.width(lv), y = 105, colour = C.ink }
  local dex = view.dex and TEXT.dex:format(view.dex) or ""
  Stage.types(kit, out, view.types, x, 115, right - SF.width(dex) - 4)
  if dex ~= "" then out[#out + 1] = { small = dex, x = right - SF.width(dex), y = 117, colour = C.grey } end
  local id = TEXT.id:format(view.id or 0)
  out[#out + 1] = { small = id, x = right - SF.width(id), y = 129, colour = C.grey }
  out[#out + 1] = { small = kit.Draw.fit(view.species or "", right - x - SF.width(id) - 8), x = x, y = 129,
    colour = C.grey }
  return out
end

-- "1/6": which Pokemon of the team.
function Hall.countNote(index, entry)
  local n = entry and entry.mons and #entry.mons or 0
  if n == 0 then return nil end
  return TEXT.count:format(index or 1, n)
end

-- ------------------------------------------------------------ the viewer

-- The viewer's keys on the photo and on a Pokemon.  Answers what the
-- screen does: "out", "team" (the next team), "first" (its first Pokemon),
-- "photo" (back to the photo), "prev" (the team before), "stay", or nil
-- (the engine's own).  Right on the last team (`team` of `count`) stays.
function Hall.viewStep(phase, closing, index, entry, input, team, count)
  local function pressed(k) return input and input:wasPressed(k) end
  if phase == "gleamingPhoto" then
    if pressed("b") then return "out" end
    if pressed("left") then return (team or 1) > 1 and "prev" or "stay" end
    if pressed("right") then
      if count and (team or 1) >= count then return "stay" end
      return "team"
    end
    if pressed("start") or (pressed("a") and closing) then return "team" end
    if pressed("a") then return "first" end
    return "stay"
  end
  if phase == "display" and pressed("a") and not pressed("b") and not pressed("start") then
    local mons = entry and entry.mons or {}
    if (index or 1) + 1 > 6 or not mons[(index or 1) + 1] then return "photo" end
  end
  return nil
end

-- ------------------------------------------------------------ the player's picture

-- The player's pictures are opaque, their white included: a copy with the
-- white reached from the edges made clear, so the photo's Pokemon and the
-- stage show around the player.  ImageData in, the same ImageData out.
function Hall.clearEdges(data)
  local w, h = data:getDimensions()
  local r0, g0, b0 = data:getPixel(0, 0)
  local seen, stack = {}, {}
  local function push(x, y)
    if x < 0 or y < 0 or x >= w or y >= h then return end
    local k = y * w + x
    if seen[k] then return end
    seen[k] = true
    local r, g, b, a = data:getPixel(x, y)
    if a > 0 and r == r0 and g == g0 and b == b0 then stack[#stack + 1] = k end
  end
  for x = 0, w - 1 do push(x, 0); push(x, h - 1) end
  for y = 0, h - 1 do push(0, y); push(w - 1, y) end
  while #stack > 0 do
    local k = table.remove(stack)
    local x, y = k % w, math.floor(k / w)
    data:setPixel(x, y, r0, g0, b0, 0)
    push(x + 1, y); push(x - 1, y); push(x, y + 1); push(x, y - 1)
  end
  return data
end

return Hall
