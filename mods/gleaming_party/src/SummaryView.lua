-- The summary as a draw list (docs/dev/ui-plan.md, gleaming_party PRs 2 and 3),
-- in gleaming_ui's format:
--
--   the bar    20 px, dark: three tabs (Info pink, Stats blue, Moves
--              green), the open one wide with its name; the nickname and
--              level at the right
--   Info       the picture in a white box (the status and Pokerus badges
--              on it); the nickname with gender and star, the species and
--              its number, the types, OT and ID (and Gleaming Natures'
--              nature with the stats it moves); under a rule where and
--              when it was met, the experience and its bar
--   Stats      the picture, Hidden Power's type under it; the six stats
--              (the nature's raised one red, its lowered one blue)
--              with their DVs and stat experience (or Gleaming EVs' EVs and
--              their total); under a rule the held item and its
--              description, or with Gleaming Abilities the ability (a
--              Hidden pill for the hidden slot) and its line in its place
--              (the item stays on the Moves page's footer)
--   Moves      four rows of 20 px: the type's stripe, the name in the
--              game's font, the PP; under it the type, the category's
--              mark (with gleaming_split), power and accuracy; a footer
--              with the picked move's description and the held item.  A
--              (or SELECT) puts a cursor on the rows, A there picks a move
--              up and A again swaps, as Crystal's move screen
--   the egg    no tabs: the Egg's picture, "Egg", the hatch line
--
-- The picture is a { call = "pic" } entry the screen draws.  Ported from
-- Gleaming Crystal's own (gpicart/gleaming-crystal,
-- cart/runtime/ui/SummaryView.lua), with Crystal's numbers in place of
-- Polished's nature, ability and IVs.  Pure: `kit` is gleaming_ui's
-- exports.
local here = (...):gsub("SummaryView$", "")
local PartyView = require(here .. "PartyView")

local SummaryView = {}

SummaryView.W, SummaryView.H, SummaryView.BAR_H = 160, 144, 20
SummaryView.COLUMN, SummaryView.RIGHT = 68, 156
SummaryView.PORTRAIT = { x = 4, y = 24, size = 60, pic = 2 }

-- The tabs, in their order on the bar, and the engine's page each is
-- (SummaryMenu's PINK_PAGE 1, GREEN_PAGE 2, BLUE_PAGE 3).
SummaryView.TABS = {
  { label = "Info", page = 1, colour = { 240, 112, 144 } },
  { label = "Stats", page = 3, colour = { 88, 144, 232 } },
  { label = "Moves", page = 2, colour = { 88, 176, 96 } },
}
SummaryView.TAB_X, SummaryView.TAB_Y, SummaryView.TAB_W, SummaryView.OPEN_W, SummaryView.TAB_H = 3, 3, 14, 40, 13

SummaryView.LABELS = {
  stat = "Stat", dv = "DV", iv = "IV", ev = "EV", exp = "Exp", evTotal = "EV total", ot = "OT", id = "ID", no = "No.",
  hiddenPower = "H.Power", noItem = "No item", expPoints = "Exp. points", toLv = "to Lv", lv = "Lv",
  pokerus = "PKRS", egg = "Egg", unknown = "?????",
  met = "Met in the %s", metAt = " at Lv%d", hatched = "Hatched in the %s", hatchedNoTime = "Hatched from an Egg",
  metNoTime = "Met at Lv%d", trade = "Came by trade",
  pp = "PP", pow = "Pow", acc = "Acc", none = "--", pick = "A Choose", swap = "A Swap", where = "Swap with?",
  hidden = "Hidden", notYet = "Not yet", dex = "START Dex",
}
local TEXT = SummaryView.LABELS

SummaryView.STAT_ROWS = {
  { key = "hp", name = "HP" }, { key = "attack", name = "Attack" }, { key = "defense", name = "Defense" },
  { key = "specialAttack", name = "Sp.Atk" }, { key = "specialDefense", name = "Sp.Def" },
  { key = "speed", name = "Speed" },
}
-- The columns' right edges on Stats.
SummaryView.STAT_X, SummaryView.DV_X = 116, 130

SummaryView.POKERUS = { 168, 64, 168 }

-- Gleaming Natures: the stat a nature raises in red, the one it lowers in
-- blue (Gleaming Crystal's colours), on Info's nature line and on Stats'
-- values.  The short names on Info's line.
SummaryView.UP, SummaryView.DOWN = { 224, 72, 56 }, { 64, 136, 232 }
SummaryView.NATURE_SHORT = { attack = "Atk", defense = "Def", speed = "Spe", specialAttack = "SpA",
  specialDefense = "SpD" }
-- With a nature, OT and ID go up a few pixels and the nature takes the row
-- under them (Info's right column).
SummaryView.INFO_Y = { ot = 63, id = 72 }
SummaryView.INFO_Y_NATURE = { ot = 59, id = 68, nature = 77 }

local function right(kit, out, text, x, y, colour)
  out[#out + 1] = { small = text, x = x - kit.SmallFont.width(text), y = y, colour = colour }
end

-- The tabs' places: { tab, x, w, open }.
function SummaryView.tabs(page)
  local out, x = {}, SummaryView.TAB_X
  for _, tab in ipairs(SummaryView.TABS) do
    local open = tab.page == page
    local w = open and SummaryView.OPEN_W or SummaryView.TAB_W
    out[#out + 1] = { tab = tab, x = x, w = w, open = open }
    x = x + w + 2
  end
  return out
end

function SummaryView.bar(kit, out, view)
  local C = kit.Palette.COL
  out[#out + 1] = { rect = C.bar, x = 0, y = 0, w = SummaryView.W, h = SummaryView.BAR_H }
  out[#out + 1] = { rect = C.barRule, x = 0, y = SummaryView.BAR_H - 1, w = SummaryView.W, h = 1 }
  local left = SummaryView.TAB_X
  if not view.egg then
    for _, t in ipairs(SummaryView.tabs(view.page)) do
      local colour = t.tab.colour
      if not t.open then colour = kit.Palette.tint(colour, 1) end
      out[#out + 1] = { rect = colour, x = t.x, y = SummaryView.TAB_Y, w = t.w, h = SummaryView.TAB_H, r = 4,
        tab = t.tab.label, open = t.open }
      if t.open then
        out[#out + 1] = { small = t.tab.label, x = t.x + 5, y = SummaryView.TAB_Y + 3, colour = C.white }
      end
      left = t.x + t.w + 2
    end
  end
  local name = kit.Draw.fit(view.egg and TEXT.egg or view.nickname or "", SummaryView.RIGHT - left - 4)
  right(kit, out, name, SummaryView.RIGHT, 3, C.white)
  if not view.egg then right(kit, out, TEXT.lv .. tostring(view.level or 1), SummaryView.RIGHT, 11, C.barNote) end
end

-- The picture's box, the picture, and the badges on it.
function SummaryView.portrait(kit, out, view)
  local C, Draw = kit.Palette.COL, kit.Draw
  local p = SummaryView.PORTRAIT
  out[#out + 1] = { rect = C.rule, x = p.x, y = p.y, w = p.size, h = p.size, r = 4 }
  out[#out + 1] = { rect = C.paper, x = p.x + 1, y = p.y + 1, w = p.size - 2, h = p.size - 2, r = 3 }
  out[#out + 1] = { call = "pic", x = p.x + p.pic, y = p.y + p.pic, egg = view.egg }
  if view.egg then return end
  local bottom = p.y + p.size - Draw.BADGE_H - 2
  local status = Draw.statusKey(view.status, view.hp)
  if status then Draw.badge(out, status, p.x + 3 + Draw.badgeWidth(status), bottom) end
  if view.pokerus then
    Draw.badge(out, TEXT.pokerus, p.x + p.size - 3, bottom,
      view.pokerus == "immune" and C.grey or SummaryView.POKERUS)
  end
end

-- The met lines: "Met in the morning at Lv5," / "Route 29."
function SummaryView.metLines(met)
  if not met then return {} end
  local first
  if met.trade then
    first = TEXT.trade
  elseif met.egg then
    first = met.time and TEXT.hatched:format(met.time) or TEXT.hatchedNoTime
  elseif met.time then
    first = TEXT.met:format(met.time) .. (met.level and TEXT.metAt:format(met.level) or "")
  elseif met.level then
    first = TEXT.metNoTime:format(met.level)
  end
  if not first then return met.place and { met.place .. "." } or {} end
  if not met.place then return { first .. "." } end
  return { first .. ",", met.place .. "." }
end

function SummaryView.info(kit, out, view)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  SummaryView.portrait(kit, out, view)
  local x, R = SummaryView.COLUMN, SummaryView.RIGHT
  local mark, markColour = Draw.gender(view.gender)
  local room = R - x - (mark and SmallFont.width(mark) + 1 or 0) - (view.shiny and 9 or 0)
  local name = Draw.fit(view.nickname or "", room)
  out[#out + 1] = { small = name, x = x, y = 25, colour = C.ink }
  local nx = x + SmallFont.width(name) + 1
  if mark then
    out[#out + 1] = { small = mark, x = nx, y = 25, colour = markColour }
    nx = nx + SmallFont.width(mark) + 1
  end
  if view.shiny then out[#out + 1] = { glyph = PartyView.STAR, x = nx + 1, y = 25, colour = C.gold } end
  local no = TEXT.no .. ("%03d"):format(view.dex or 0)
  out[#out + 1] = { small = Draw.fit(view.speciesName or "", R - x - SmallFont.width(no) - 4), x = x, y = 35,
    colour = C.grey }
  right(kit, out, no, R, 35, C.grey)
  PartyView.typePills(kit, out, view.types, x, 45, R)
  local Y = view.nature and SummaryView.INFO_Y_NATURE or SummaryView.INFO_Y
  out[#out + 1] = { small = TEXT.ot, x = x, y = Y.ot, colour = C.grey }
  out[#out + 1] = { small = Draw.fit(view.ot or "", R - x - 16), x = x + 16, y = Y.ot, colour = C.ink }
  out[#out + 1] = { small = TEXT.id, x = x, y = Y.id, colour = C.grey }
  out[#out + 1] = { small = ("%05d"):format(view.id or 0), x = x + 16, y = Y.id, colour = C.ink }
  if view.nature then SummaryView.natureLine(kit, out, view.nature, x, Y.nature) end
  out[#out + 1] = { rect = C.rule, x = 4, y = 88, w = 152, h = 1 }
  for j, line in ipairs(SummaryView.metLines(view.met)) do
    out[#out + 1] = { small = Draw.fit(line, 150), x = 6, y = 92 + (j - 1) * 9, colour = C.ink }
  end
  -- With START's hint at the foot the experience goes up a few pixels.
  local up = view.dexHint and SummaryView.HINT_LIFT or 0
  out[#out + 1] = { small = TEXT.expPoints, x = 6, y = 115 - up, colour = C.grey }
  right(kit, out, tostring(view.experience or 0), R, 115 - up, C.ink)
  if (view.level or 1) < 100 then
    local barW = 80
    out[#out + 1] = { rect = C.rule, x = 6, y = 128 - up, w = barW, h = 4, r = 1 }
    local fill = math.floor(barW * math.max(0, math.min(1, view.expFraction or 0)))
    if fill > 0 then out[#out + 1] = { rect = C.exp, x = 6, y = 128 - up, w = fill, h = 4 } end
    right(kit, out, ("%d %s%d"):format(view.expToNext or 0, TEXT.toLv, view.nextLevel or 2), R, 126 - up, C.ink)
  end
  SummaryView.dexHint(kit, out, view)
end

-- Info's nature line: "Adamant +Atk -SpA", the name in ink, the stat it
-- raises in red and the one it lowers in blue (nothing more for a neutral
-- nature).
function SummaryView.natureLine(kit, out, nature, x, y)
  local C, SmallFont = kit.Palette.COL, kit.SmallFont
  out[#out + 1] = { small = nature.name, x = x, y = y, colour = C.ink }
  local nx = x + SmallFont.width(nature.name) + 4
  if nature.up then
    local s = "+" .. SummaryView.NATURE_SHORT[nature.up]
    out[#out + 1] = { small = s, x = nx, y = y, colour = SummaryView.UP }
    nx = nx + SmallFont.width(s) + 3
  end
  if nature.down then
    out[#out + 1] = { small = "-" .. SummaryView.NATURE_SHORT[nature.down], x = nx, y = y, colour = SummaryView.DOWN }
  end
end

-- The colour of a stat's value: the nature's red or blue, else `ink`.
function SummaryView.natureColour(view, key, ink)
  local n = view.nature
  if not n then return ink end
  if n.up == key then return SummaryView.UP end
  if n.down == key then return SummaryView.DOWN end
  return ink
end

-- START's hint at the foot's right, under the page (Gleaming Dex's START
-- on the summary opens the species' Pokedex entry), while view.dexHint.
SummaryView.HINT_Y, SummaryView.HINT_LIFT = 135, 4
function SummaryView.dexHint(kit, out, view)
  if view.dexHint then right(kit, out, TEXT.dex, SummaryView.RIGHT, SummaryView.HINT_Y, kit.Palette.COL.grey) end
end

-- One stat's row: its name, value (in the nature's colour, with Gleaming
-- Natures), DV and the last column (stat experience or EV).
function SummaryView.statRow(kit, out, view, row, y)
  local C = kit.Palette.COL
  out[#out + 1] = { small = row.name, x = SummaryView.COLUMN, y = y, colour = C.ink }
  local value = row.key == "hp" and ("%d/%d"):format(view.hp or 0, view.maxHp or 0)
    or tostring((view.stats or {})[row.key] or 0)
  -- Without Gleaming Unlocks' STAT SCOPE (view.statsHidden): the stats
  -- alone, at the right edge, no DV/IV and EV columns.
  local colour = SummaryView.natureColour(view, row.key, C.ink)
  if view.statsHidden then return right(kit, out, value, SummaryView.RIGHT, y, colour) end
  right(kit, out, value, SummaryView.STAT_X, y, colour)
  local dv = (view.dvs or {})[row.key] or 0
  local best = view.dvMode == "ivs" and 31 or 15
  right(kit, out, tostring(dv), SummaryView.DV_X, y, dv >= best and C.gold or C.grey)
  local extra = (view.extra or {})[row.key] or 0
  right(kit, out, tostring(extra), SummaryView.RIGHT, y, extra == 0 and C.grey or C.ink)
end

-- Wraps `text` to lines of `max` pixels, `count` lines at most (the last
-- cut with "..").
function SummaryView.lines(kit, text, max, count)
  local words = PartyView.wrap(kit, tostring(text or ""):gsub("[\n\v\f]", " "), max)
  if #words <= count then return words end
  local out = {}
  for i = 1, count do out[i] = words[i] end
  out[count] = kit.Draw.fit(out[count] .. " " .. words[count + 1], max)
  if out[count]:sub(-2) ~= ".." then out[count] = kit.Draw.fit(out[count] .. "....", max) end
  return out
end

-- The ability block under the stats (Gleaming Abilities installed and ON):
-- the name in the game's font, a Hidden pill for the hidden slot and a
-- grey "Not yet" one while its rule is to come, its line in up to two
-- rows.  The held item is left to the Moves page's footer, which shows it
-- too, so the block has room.
SummaryView.HIDDEN = { 144, 96, 200 }
SummaryView.ABILITY_Y = { hp = 88, rule = 100, name = 106, pill = 105, lines = 118 }

function SummaryView.ability(kit, out, view)
  local C, Draw = kit.Palette.COL, kit.Draw
  local A, R = SummaryView.ABILITY_Y, SummaryView.RIGHT
  local ab = view.ability
  out[#out + 1] = { rect = C.rule, x = 4, y = A.rule, w = 152, h = 1 }
  out[#out + 1] = { call = "text", text = ab.name or "", x = 6, y = A.name, paper = C.paper, ink = C.ink }
  local px = R
  if ab.hidden then
    px = px - Draw.pillWidth(TEXT.hidden)
    Draw.pill(out, TEXT.hidden, px, A.pill, SummaryView.HIDDEN)
    px = px - 2
  end
  if not ab.works then
    px = px - Draw.pillWidth(TEXT.notYet)
    Draw.pill(out, TEXT.notYet, px, A.pill, C.grey)
  end
  for j, line in ipairs(SummaryView.lines(kit, ab.text, 150, 2)) do
    out[#out + 1] = { small = line, x = 6, y = A.lines + (j - 1) * 10, colour = C.grey }
  end
end

-- The columns' heads: Stat, then DV/IV and EV/Exp. unless Gleaming
-- Unlocks keeps them back (view.statsHidden: Stat alone, at the right edge).
function SummaryView.statHeads(kit, out, view)
  local C, R = kit.Palette.COL, SummaryView.RIGHT
  if view.statsHidden then return right(kit, out, TEXT.stat, R, 24, C.grey) end
  right(kit, out, TEXT.stat, SummaryView.STAT_X, 24, C.grey)
  right(kit, out, view.dvMode == "ivs" and TEXT.iv or TEXT.dv, SummaryView.DV_X, 24, C.grey)
  right(kit, out, view.extraMode == "evs" and TEXT.ev or TEXT.exp, R, 24, C.grey)
end

-- Hidden Power's line at `y`: its type's pill, or a grey "???" one while
-- Gleaming Unlocks keeps the type back (view.hiddenPowerHidden).
SummaryView.UNKNOWN_TYPE = "???"
function SummaryView.hiddenPower(kit, out, view, y)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  if not view.hiddenPower then return end
  out[#out + 1] = { small = TEXT.hiddenPower, x = 6, y = y, colour = C.grey }
  local x = 6 + SmallFont.width(TEXT.hiddenPower) + 3
  if view.hiddenPowerHidden then
    Draw.pill(out, SummaryView.UNKNOWN_TYPE, x, y - 2, C.grey)
  else
    Draw.typePill(out, view.hiddenPower, x, y - 2)
  end
end

function SummaryView.stats(kit, out, view)
  local C, Draw = kit.Palette.COL, kit.Draw
  if view.ability then
    SummaryView.portrait(kit, out, view)
    return SummaryView.statsWithAbility(kit, out, view)
  end
  SummaryView.portrait(kit, out, view)
  local R = SummaryView.RIGHT
  SummaryView.statHeads(kit, out, view)
  for i, row in ipairs(SummaryView.STAT_ROWS) do SummaryView.statRow(kit, out, view, row, 33 + (i - 1) * 9) end
  if view.extraMode == "evs" and not view.statsHidden then
    right(kit, out, ("%s %d/510"):format(TEXT.evTotal, view.evTotal or 0), R, 88, C.grey)
  end
  SummaryView.hiddenPower(kit, out, view, 88)
  out[#out + 1] = { rect = C.rule, x = 4, y = 100, w = 152, h = 1 }
  if not view.itemName then
    out[#out + 1] = { small = TEXT.noItem, x = 6, y = 105, colour = C.grey }
    SummaryView.dexHint(kit, out, view)
    return
  end
  out[#out + 1] = { glyph = PartyView.POUCH, x = 6, y = 105, colour = C.ink }
  out[#out + 1] = { small = Draw.fit(view.itemName, 140), x = 13, y = 105, colour = C.ink }
  -- Two lines leave the foot to START's hint.
  for j, line in ipairs(SummaryView.lines(kit, view.itemDesc, 150, view.dexHint and 2 or 3)) do
    out[#out + 1] = { small = line, x = 6, y = 115 + (j - 1) * 9, colour = C.grey }
  end
  SummaryView.dexHint(kit, out, view)
end

function SummaryView.statsWithAbility(kit, out, view)
  local C = kit.Palette.COL
  local R, y = SummaryView.RIGHT, SummaryView.ABILITY_Y.hp
  SummaryView.statHeads(kit, out, view)
  for i, row in ipairs(SummaryView.STAT_ROWS) do SummaryView.statRow(kit, out, view, row, 33 + (i - 1) * 9) end
  if view.extraMode == "evs" and not view.statsHidden then
    right(kit, out, ("%s %d/510"):format(TEXT.evTotal, view.evTotal or 0), R, y, C.grey)
  end
  SummaryView.hiddenPower(kit, out, view, y)
  SummaryView.ability(kit, out, view)
  SummaryView.dexHint(kit, out, view)
end

function SummaryView.egg(kit, out, view)
  local C = kit.Palette.COL
  SummaryView.portrait(kit, out, view)
  local x = SummaryView.COLUMN
  out[#out + 1] = { small = TEXT.egg, x = x, y = 25, colour = C.ink }
  out[#out + 1] = { small = TEXT.ot, x = x, y = 63, colour = C.grey }
  out[#out + 1] = { small = TEXT.unknown, x = x + 16, y = 63, colour = C.ink }
  out[#out + 1] = { small = TEXT.id, x = x, y = 72, colour = C.grey }
  out[#out + 1] = { small = TEXT.unknown, x = x + 16, y = 72, colour = C.ink }
  out[#out + 1] = { rect = C.rule, x = 4, y = 88, w = 152, h = 1 }
  for j, line in ipairs(PartyView.wrap(kit, view.eggText, 150)) do
    if j > 4 then break end
    out[#out + 1] = { small = line, x = 6, y = 93 + (j - 1) * 9, colour = C.ink }
  end
end

-- ------------------------------------------------------------ Moves

SummaryView.MOVE_Y, SummaryView.MOVE_H, SummaryView.FOOT_Y = 21, 20, 101

-- "Pow 60  Acc 100"; "--" for no power (under 2) or a move that never misses.
function SummaryView.powAcc(move)
  local power = tonumber(move.power) or 0
  local pow = power < 2 and TEXT.none or tostring(math.floor(power))
  local acc = move.accuracy == nil and TEXT.none or tostring(math.floor(tonumber(move.accuracy) or 0))
  return ("%s %s  %s %s"):format(TEXT.pow, pow, TEXT.acc, acc)
end

-- Darker, for a type's name on the highlight.
local function darker(c)
  return { math.floor(c[1] * 2 / 3), math.floor(c[2] * 2 / 3), math.floor(c[3] * 2 / 3) }
end

-- The "+" on the tab of a move being learned.
SummaryView.PLUS = { "..##..", "..##..", "######", "######", "..##..", "..##.." }
SummaryView.NEW_TAB, SummaryView.NEW_DX = 10, 6
SummaryView.NEW_ROW, SummaryView.NEW_COLOUR = { 226, 244, 232 }, { 40, 152, 96 }

-- A move row's paper (lit, the new move's green, or white with a rule over
-- it) and the outline of a held move; answers the paper's colour.
function SummaryView.rowPaper(kit, out, n, y, picked, held, new)
  local C = kit.Palette.COL
  local paper = (picked and C.picked) or (new and SummaryView.NEW_ROW) or C.paper
  if picked or new then
    out[#out + 1] = { rect = paper, x = 0, y = y, w = SummaryView.W, h = SummaryView.MOVE_H, row = picked and n or nil,
      new = new or nil }
  elseif n > 1 then
    out[#out + 1] = { rect = C.rule, x = 8, y = y, w = 144, h = 1 }
  end
  if held then
    out[#out + 1] = { outline = C.moving, x = 0, y = y, w = SummaryView.W, h = SummaryView.MOVE_H, held = n }
  end
  return paper
end

-- One move's row, the n-th from MOVE_Y: `picked` under the cursor, `held`
-- picked up for a swap.  `opts`: `new` paints the move being learned (a
-- green row, a green tab with a "+" in place of the type's stripe), `pp`
-- replaces the PP text, `y` the row's top.
function SummaryView.moveRow(kit, out, move, n, picked, held, opts)
  opts = opts or {}
  local C, SmallFont = kit.Palette.COL, kit.SmallFont
  local y = opts.y or (SummaryView.MOVE_Y + (n - 1) * SummaryView.MOVE_H)
  local paper = SummaryView.rowPaper(kit, out, n, y, picked, held, opts.new)
  if not move then
    out[#out + 1] = { call = "text", text = "-", x = 8, y = y + 2, paper = paper, ink = C.grey }
    return
  end
  local colour = kit.Palette.type(move.type)
  local x = 8
  if opts.new then
    out[#out + 1] = { rect = SummaryView.NEW_COLOUR, x = 0, y = y, w = SummaryView.NEW_TAB, h = SummaryView.MOVE_H }
    out[#out + 1] = { glyph = SummaryView.PLUS, x = 2, y = y + 7, colour = C.white, plus = true }
    x = x + SummaryView.NEW_DX
  else
    out[#out + 1] = { rect = colour, x = 0, y = y + 1, w = 4, h = SummaryView.MOVE_H - 1, stripe = n }
  end
  out[#out + 1] = { call = "text", text = move.name or "?", x = x, y = y + 2, paper = paper, ink = C.ink }
  local pp = opts.pp or ("%s %d/%d"):format(TEXT.pp, move.pp or 0, move.maxPp or 0)
  right(kit, out, pp, SummaryView.RIGHT, y + 3, (move.pp or 0) <= 0 and not opts.pp and C.red or C.ink)
  local tname = kit.Draw.typeName(move.type or "NORMAL")
  out[#out + 1] = { small = tname, x = x, y = y + 11, colour = picked and darker(colour) or colour }
  if move.mark then
    out[#out + 1] = { glyph = move.mark.rows, inks = move.mark.inks, x = x + SmallFont.width(tname) + 4, y = y + 11,
      category = move.category }
  end
  right(kit, out, SummaryView.powAcc(move), SummaryView.RIGHT, y + 11, C.grey)
end

function SummaryView.moves(kit, out, view)
  local C, Draw = kit.Palette.COL, kit.Draw
  local moves = view.moves or {}
  for n = 1, 4 do
    SummaryView.moveRow(kit, out, moves[n] or nil, n, view.cursor == n, view.swap == n and view.swap ~= view.cursor)
  end
  local fy = SummaryView.FOOT_Y
  out[#out + 1] = { rect = C.panel, x = 0, y = fy, w = SummaryView.W, h = SummaryView.H - fy }
  out[#out + 1] = { rect = C.grey, x = 0, y = fy, w = SummaryView.W, h = 1 }
  local move = moves[view.cursor or 1]
  if view.swap and view.cursor == view.swap then
    out[#out + 1] = { small = TEXT.where, x = 6, y = fy + 6, colour = C.ink }
  elseif move and move.desc ~= "" then
    for j, line in ipairs(SummaryView.lines(kit, move.desc, 148, 2)) do
      out[#out + 1] = { small = line, x = 6, y = fy + 6 + (j - 1) * 9, colour = C.ink }
    end
  end
  out[#out + 1] = { rect = C.rule, x = 4, y = 127, w = 152, h = 1 }
  local hint = view.picking and TEXT.swap or TEXT.pick
  local hintW = kit.SmallFont.width(hint)
  if view.itemName then
    out[#out + 1] = { glyph = PartyView.POUCH, x = 6, y = 131, colour = C.ink }
    out[#out + 1] = { small = Draw.fit(view.itemName, SummaryView.RIGHT - hintW - 20), x = 13, y = 131, colour = C.ink }
  else
    out[#out + 1] = { small = TEXT.noItem, x = 6, y = 131, colour = C.grey }
  end
  right(kit, out, hint, SummaryView.RIGHT, 131, C.pickedOutline)
end

-- The whole screen.  `view` = Summary.view's.
function SummaryView.layout(kit, view)
  local out = { { rect = kit.Palette.COL.paper, x = 0, y = 0, w = SummaryView.W, h = SummaryView.H } }
  SummaryView.bar(kit, out, view)
  if view.egg then
    SummaryView.egg(kit, out, view)
  elseif view.picking or view.page == 2 then
    SummaryView.moves(kit, out, view)
  elseif view.page == 3 then
    SummaryView.stats(kit, out, view)
  else
    SummaryView.info(kit, out, view)
  end
  return out
end

return SummaryView
