-- The Pokedex entry as draw lists (docs/dev/dex-dexnav-box-plan.md,
-- gleaming_dex PR 2), in gleaming_ui's format (its src/Draw.lua):
--
--   the bar    20 px, dark: the tabs (Info pink, Area teal; the open one
--              40 px with its name), the species' number and Crystal's icon
--              at the right ("New" on a red pill in place of the number for
--              the new entry after a catch)
--   Info       the picture in a white box, the name and the ball once
--              caught, the kind ("Leaf Pokémon"), the type pills and the
--              footprint, Height and Weight ("?????" until caught); under a
--              rule the entry's text on one page (once caught); a footer
--              with "A Cry" and "B Back"
--   Stats      the picture; the six base stats with a bar each and their
--              total, the EVs it gives as a gold "+n" (with Gleaming EVs);
--              under a rule the abilities as pills, the picked one navy and
--              its line (with Gleaming Abilities, A the next one)
--   Bio        catch rate, base experience, growth, egg groups, hatch and
--              the gender ratio as a bar; under a rule the evolution line
--              (Crystal's icons and what evolves each stage, or the links
--              of a branched line, four a page, A the next ones); the items
--              wild ones hold
--   Moves      the level-up moves or the TMs and HMs (SELECT), eleven a
--              page (A the next ones): level or number, name, type,
--              category, power, with the type's stripe
--   Area       drawn over Crystal's own map and its nests: the bar, a navy
--              footer with the region on a teal pill and "SEL Kanto" (or
--              Johto) once the Hall of Fame is entered, "Area unknown" on a
--              card when the region has no nest for the species
--
-- The picture, the icon and the footprint are { call = ... } entries the
-- screen draws.  Ported from Gleaming Crystal's own (gpicart/gleaming-
-- crystal, cart/runtime/ui/pokedex/EntryView.lua and AreaView.lua).
-- Pure: `kit` is gleaming_ui's exports.
local EntryView = {}

EntryView.W, EntryView.H, EntryView.BAR_H = 160, 144, 20
EntryView.TAB_X, EntryView.TAB_Y, EntryView.TAB_W, EntryView.OPEN_W, EntryView.TAB_H = 3, 3, 14, 40, 13
EntryView.TAB = {
  info = { label = "Info", colour = { 240, 112, 144 } },
  stats = { label = "Stats", colour = { 88, 144, 232 } },
  bio = { label = "Bio", colour = { 240, 144, 48 } },
  moves = { label = "Moves", colour = { 88, 176, 96 } },
  area = { label = "Area", colour = { 64, 168, 176 } },
}
EntryView.ICON_X, EntryView.ICON_Y = 141, 2
EntryView.NUMBER_RIGHT = 139
EntryView.NEW_COLOUR = { 216, 56, 48 }

EntryView.PORTRAIT = { x = 4, y = 24, size = 60, pic = 2 }
EntryView.COLUMN, EntryView.RIGHT, EntryView.LEFT = 68, 156, 6
EntryView.NAME_Y, EntryView.KIND_Y, EntryView.TYPES_Y = 25, 35, 45
EntryView.FOOTPRINT_X, EntryView.FOOTPRINT_Y = 140, 43
EntryView.HEIGHT_Y, EntryView.HEIGHT_Y_LOW = 61, 69
EntryView.RULE_Y, EntryView.TEXT_Y, EntryView.TEXT_H, EntryView.TEXT_LINES = 88, 93, 9, 4
EntryView.TEXT_W = 148
EntryView.FOOT_RULE, EntryView.FOOT_Y = 129, 133

EntryView.AREA_FOOT_Y, EntryView.AREA_FOOT_H = 134, 10
EntryView.UNKNOWN_Y = 70

EntryView.STATS_Y, EntryView.STAT_H = 24, 8
EntryView.VALUE_RIGHT, EntryView.STAT_BAR_X, EntryView.STAT_BAR_W, EntryView.EV_X = 116, 120, 28, 150
EntryView.BAR_FULL = 130
EntryView.PILLS_Y = 91
EntryView.FACTS_Y, EntryView.FACT_H, EntryView.GENDER_Y = 24, 9, 69
EntryView.EVO_RULE, EntryView.EVO_Y, EntryView.EVO_H, EntryView.ITEMS_RULE, EntryView.ITEMS_Y = 80, 83, 8, 118, 122
EntryView.DIM_TAB = { 56, 62, 86 }
EntryView.HIDDEN_COLOUR = { 112, 88, 152 }
EntryView.ORANGE = { 232, 120, 32 }

EntryView.LABELS = {
  pokemon = " Pok\195\169mon", height = "Height", weight = "Weight", unknown = "?????", new = "New",
  cry = "A Cry", back = "B Back", unknownArea = "Area unknown", johto = "Johto", kanto = "Kanto",
  select = "SEL %s",
  baseStats = "Base stats", total = "Total %d", evGives = "+n: EVs it gives", nextAbility = "A Next ability",
  hidden = "Hidden", catchRate = "Catch rate", baseExp = "Base Exp", growth = "Growth", eggGroups = "Egg groups",
  hatch = "Hatch", steps = "%d steps", none = "---", gender = "Gender", genderless = "Unknown",
  noEvolution = "Does not evolve.", more = "A More", wildItems = "Wild items",
  link = " \226\128\186 ", arrow = "\226\128\186",
  levelOf = "Level %d-%d/%d", cap = " to Lv%d", tmOf = "TMs %d-%d/%d", noLevel = "No level-up moves", noTm = "No TMs",
  toTm = "SEL TMs", toLevel = "SEL Level", phys = "Phys", spec = "Spec", stat = "Stat",
}
local TEXT = EntryView.LABELS

EntryView.BALL = { "..###..", ".#rrr#.", "#rrrrr#", "###w###", "#ww#ww#", ".#www#.", "..###.." }

local function right(kit, out, text, x, y, colour)
  out[#out + 1] = { small = text, x = x - kit.SmallFont.width(text), y = y, colour = colour }
end

local function rule(kit, out, y)
  out[#out + 1] = { rect = kit.Palette.COL.rule, x = 4, y = y, w = 152, h = 1 }
end

-- The tabs' places: { page, label, colour, x, w, open }.
function EntryView.tabs(view)
  local out, x = {}, EntryView.TAB_X
  for _, tab in ipairs(view.tabs or {}) do
    local open = tab.page == view.page
    local w = open and EntryView.OPEN_W or EntryView.TAB_W
    local t = EntryView.TAB[tab.page]
    local locked = (view.locked or {})[tab.page] == true
    out[#out + 1] = { page = tab.page, label = t.label, colour = t.colour, x = x, w = w, open = open,
      locked = locked }
    x = x + w + 2
  end
  return out
end

function EntryView.bar(kit, out, view)
  local C, SmallFont = kit.Palette.COL, kit.SmallFont
  out[#out + 1] = { rect = C.bar, x = 0, y = 0, w = EntryView.W, h = EntryView.BAR_H }
  out[#out + 1] = { rect = C.barRule, x = 0, y = EntryView.BAR_H - 1, w = EntryView.W, h = 1 }
  for _, t in ipairs(EntryView.tabs(view)) do
    local colour = t.open and t.colour or kit.Palette.tint(t.colour, 1)
    if t.locked then colour = EntryView.DIM_TAB end
    out[#out + 1] = { rect = colour, x = t.x, y = EntryView.TAB_Y, w = t.w, h = EntryView.TAB_H, r = 4,
      tab = t.label, open = t.open }
    if t.open then
      out[#out + 1] = { small = t.label, x = t.x + 5, y = EntryView.TAB_Y + 3, colour = C.white }
    end
  end
  if view.seen then
    out[#out + 1] = { call = "icon", species = view.species, x = EntryView.ICON_X, y = EntryView.ICON_Y }
  end
  if view.newEntry then
    local w = SmallFont.width(TEXT.new) + 8
    out[#out + 1] = { rect = EntryView.NEW_COLOUR, x = EntryView.NUMBER_RIGHT - w, y = 4, w = w, h = 11, r = 4 }
    out[#out + 1] = { small = TEXT.new, x = EntryView.NUMBER_RIGHT - w + 4, y = 6, colour = C.white }
  else
    right(kit, out, ("%03d"):format((tonumber(view.number) or 0) % 1000), EntryView.NUMBER_RIGHT, 6, C.barNote)
  end
end

-- The types' pills from (x, y), wrapping before `right`.  Returns the y
-- under the last line.
function EntryView.typePills(kit, out, types, x, y, rightX)
  local Draw = kit.Draw
  local cx, cy = x, y
  for i, t in ipairs(types or {}) do
    local w = Draw.pillWidth(Draw.typeName(t))
    if i > 1 and cx + w > rightX then cx, cy = x, cy + Draw.PILL_H + 2 end
    Draw.typePill(out, t, cx, cy)
    cx = cx + w + 2
  end
  return cy + Draw.PILL_H
end

-- The Info page.
-- The bar and the page's white.
function EntryView.page(kit, out, view)
  EntryView.bar(kit, out, view)
  local C = kit.Palette.COL
  out[#out + 1] = { rect = C.paper, x = 0, y = EntryView.BAR_H, w = EntryView.W, h = EntryView.H - EntryView.BAR_H }
end

-- The picture in its white box.
function EntryView.portrait(kit, out, view)
  local C = kit.Palette.COL
  local p = EntryView.PORTRAIT
  out[#out + 1] = { rect = C.rule, x = p.x, y = p.y, w = p.size, h = p.size, r = 4 }
  out[#out + 1] = { rect = C.paper, x = p.x + 1, y = p.y + 1, w = p.size - 2, h = p.size - 2, r = 3 }
  out[#out + 1] = { call = "pic", species = view.species, seen = view.seen, x = p.x + p.pic, y = p.y + p.pic }
end

function EntryView.info(kit, view)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local out = {}
  EntryView.page(kit, out, view)
  EntryView.portrait(kit, out, view)
  local x = EntryView.COLUMN
  local nameRight = EntryView.RIGHT
  if view.caught then
    nameRight = EntryView.RIGHT - #EntryView.BALL[1] - 2
    out[#out + 1] = { glyph = EntryView.BALL, x = EntryView.RIGHT - #EntryView.BALL[1], y = EntryView.NAME_Y,
      colour = C.ink, inks = { r = C.red, w = C.white } }
  end
  out[#out + 1] = { small = Draw.fit(view.name or TEXT.unknown, nameRight - x), x = x, y = EntryView.NAME_Y,
    colour = C.ink }
  local kind = TEXT.unknown
  if view.kind then
    kind = view.kind .. TEXT.pokemon
    if SmallFont.width(kind) > EntryView.RIGHT - x then kind = Draw.fit(view.kind, EntryView.RIGHT - x) end
  end
  out[#out + 1] = { small = kind, x = x, y = EntryView.KIND_Y, colour = C.grey }
  local hy = EntryView.HEIGHT_Y
  if view.caught then
    local under = EntryView.typePills(kit, out, view.types, x, EntryView.TYPES_Y, EntryView.FOOTPRINT_X - 2)
    if under > EntryView.TYPES_Y + Draw.PILL_H then hy = EntryView.HEIGHT_Y_LOW end
  end
  if view.seen then
    out[#out + 1] = { call = "footprint", species = view.species, x = EntryView.FOOTPRINT_X,
      y = EntryView.FOOTPRINT_Y }
  end
  out[#out + 1] = { small = TEXT.height, x = x, y = hy, colour = C.grey }
  right(kit, out, view.height or TEXT.unknown, EntryView.RIGHT, hy, C.ink)
  out[#out + 1] = { small = TEXT.weight, x = x, y = hy + 9, colour = C.grey }
  right(kit, out, view.weight or TEXT.unknown, EntryView.RIGHT, hy + 9, C.ink)
  rule(kit, out, EntryView.RULE_Y)
  for i, line in ipairs(view.lines or {}) do
    if i > EntryView.TEXT_LINES then break end
    out[#out + 1] = { small = line, x = EntryView.LEFT, y = EntryView.TEXT_Y + (i - 1) * EntryView.TEXT_H,
      colour = C.ink }
  end
  rule(kit, out, EntryView.FOOT_RULE)
  out[#out + 1] = { small = TEXT.cry, x = EntryView.LEFT, y = EntryView.FOOT_Y, colour = C.grey }
  if not view.newEntry then right(kit, out, TEXT.back, EntryView.RIGHT, EntryView.FOOT_Y, C.grey) end
  return out
end

-- ------------------------------------------------------------ Stats

-- A base stat's bar colour: green from 80, yellow from 60, orange under.
function EntryView.statColour(kit, value)
  local C = kit.Palette.COL
  if value >= 80 then return C.green end
  if value >= 60 then return C.yellow end
  return EntryView.ORANGE
end

-- The abilities' pills from (6, 91), on a second line when they do not
-- fit one: { label, colour, ink, x, y, w, tag }.  The picked one navy, the
-- others grey; the hidden one followed by a "Hidden" tag.  Returns the
-- pills and the y under them.
function EntryView.abilityPills(kit, view)
  local C, Draw = kit.Palette.COL, kit.Draw
  local out, x, y = {}, EntryView.LEFT, EntryView.PILLS_Y
  for i, a in ipairs(view.abilities or {}) do
    local label = Draw.fit(a.name or "", EntryView.RIGHT - EntryView.LEFT - 8)
    local w = Draw.pillWidth(label)
    local tagW = Draw.pillWidth(TEXT.hidden)
    local need = w + (a.hidden and (2 + tagW) or 0)
    if x > EntryView.LEFT and x + need > EntryView.RIGHT then x, y = EntryView.LEFT, y + Draw.PILL_H + 1 end
    local colour, ink = C.rule, C.grey
    if i == view.ability then colour, ink = C.bar, C.white end
    out[#out + 1] = { label = label, colour = colour, ink = ink, x = x, y = y, w = w }
    x = x + w + 3
    if a.hidden then
      out[#out + 1] = { label = TEXT.hidden, colour = EntryView.HIDDEN_COLOUR, ink = C.white, x = x - 1, y = y,
        w = tagW, tag = true }
      x = x + tagW + 2
    end
  end
  return out, y + Draw.PILL_H
end

function EntryView.footer(kit, out, leftText, leftColour, rightText, rightColour)
  local C = kit.Palette.COL
  rule(kit, out, EntryView.FOOT_RULE)
  if leftText then
    out[#out + 1] = { small = leftText, x = EntryView.LEFT, y = EntryView.FOOT_Y, colour = leftColour or C.grey }
  end
  if rightText then right(kit, out, rightText, EntryView.RIGHT, EntryView.FOOT_Y, rightColour or C.grey) end
end

function EntryView.stats(kit, view)
  local C, Draw = kit.Palette.COL, kit.Draw
  local out = {}
  EntryView.page(kit, out, view)
  EntryView.portrait(kit, out, view)
  local x = EntryView.COLUMN
  out[#out + 1] = { small = TEXT.baseStats, x = x, y = EntryView.STATS_Y, colour = C.grey }
  right(kit, out, TEXT.total:format(view.total or 0), EntryView.RIGHT, EntryView.STATS_Y, C.grey)
  local anyEv = false
  for i, row in ipairs(view.stats or {}) do
    local y = EntryView.STATS_Y + 10 + (i - 1) * EntryView.STAT_H
    out[#out + 1] = { small = row.name, x = x, y = y, colour = C.ink }
    right(kit, out, tostring(row.value), EntryView.VALUE_RIGHT, y, C.ink)
    local bx, bw = EntryView.STAT_BAR_X, EntryView.STAT_BAR_W
    out[#out + 1] = { rect = C.rule, x = bx, y = y + 2, w = bw, h = 3 }
    local fill = math.max(1, math.floor(bw * math.min(row.value, EntryView.BAR_FULL) / EntryView.BAR_FULL + 0.5))
    out[#out + 1] = { rect = EntryView.statColour(kit, row.value), x = bx, y = y + 2, w = fill, h = 3 }
    local ev = tonumber((view.evs or {})[row.key]) or 0
    if ev > 0 then
      anyEv = true
      out[#out + 1] = { small = "+" .. ev, x = EntryView.EV_X, y = y, colour = C.gold }
    end
  end
  rule(kit, out, EntryView.RULE_Y)
  local several = false
  if view.abilities then
    local pills, under = EntryView.abilityPills(kit, view)
    for _, p in ipairs(pills) do
      out[#out + 1] = { rect = p.colour, x = p.x, y = p.y, w = p.w, h = Draw.PILL_H, r = 4 }
      out[#out + 1] = { small = p.label, x = p.x + 4, y = p.y + 2, colour = p.ink }
    end
    several = #view.abilities > 1
    local two = under > EntryView.PILLS_Y + Draw.PILL_H
    local step, top = two and 8 or 9, under + (two and 2 or 4)
    for i, line in ipairs(view.abilityLines or {}) do
      if i > 2 then break end
      out[#out + 1] = { small = line, x = EntryView.LEFT, y = top + (i - 1) * step, colour = C.ink }
    end
  end
  EntryView.footer(kit, out, anyEv and TEXT.evGives or nil, C.gold,
    several and TEXT.nextAbility or nil, EntryView.ORANGE)
  return out
end

-- ------------------------------------------------------------ Bio

EntryView.FACTS = {
  { key = "catchRate", label = "catchRate" }, { key = "baseExp", label = "baseExp" },
  { key = "growth", label = "growth" }, { key = "eggGroups", label = "eggGroups" }, { key = "hatch", label = "hatch" },
}

-- The straight line's cells: the centre x of each of up to three stages.
function EntryView.stageX(n, i)
  if n == 1 then return 28 end
  if n == 2 then return 28 + (i - 1) * 104 end
  return 28 + (i - 1) * 52
end

-- One stage's cell: the highlight of the species open, Crystal's icon (or
-- a "?" not seen) and the name under it.
local function stageCell(kit, out, st, cx)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local y = EntryView.EVO_Y
  if st.current then out[#out + 1] = { rect = C.picked, x = cx - 22, y = y, w = 45, h = 25, r = 4 } end
  local label = TEXT.unknown
  if st.seen then
    out[#out + 1] = { call = "icon", species = st.species, x = cx - 8, y = y + 1 }
    label = Draw.fit(st.name or "", 44)
  else
    out[#out + 1] = { small = "?", x = cx - 2, y = y + 5, colour = C.faint }
  end
  out[#out + 1] = { small = label, x = cx - math.floor(SmallFont.width(label) / 2), y = y + 16,
    colour = st.seen and C.ink or C.grey }
end

-- The straight line: the stages' cells, an arrow between each two and what
-- evolves it under the arrow, on the row under the names.
function EntryView.stages(kit, out, stages)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local n = #stages
  for i, st in ipairs(stages) do
    local cx = EntryView.stageX(n, i)
    stageCell(kit, out, st, cx)
    if i > 1 then
      local prev = EntryView.stageX(n, i - 1)
      local mid = math.floor((prev + cx) / 2)
      out[#out + 1] = { small = TEXT.arrow, x = mid - 1, y = EntryView.EVO_Y + 5, colour = EntryView.ORANGE }
      local how = Draw.fit(st.how or "", cx - prev + 6)
      out[#out + 1] = { small = how, x = mid - math.floor(SmallFont.width(how) / 2), y = EntryView.EVO_Y + 26,
        colour = EntryView.ORANGE }
    end
  end
  if n == 1 then
    out[#out + 1] = { small = TEXT.noEvolution, x = 60, y = EntryView.EVO_Y + 9, colour = C.grey }
  end
end

function EntryView.evolution(kit, out, view)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local evo = view.evolution or {}
  if evo.stages then return EntryView.stages(kit, out, evo.stages) end
  for i, link in ipairs(evo.shown or {}) do
    local y = EntryView.EVO_Y + (i - 1) * EntryView.EVO_H
    if link.current then out[#out + 1] = { rect = C.picked, x = 4, y = y - 1, w = 152, h = 8 } end
    local how = Draw.fit(link.how or "", 64)
    local text = (link.fromName or TEXT.unknown) .. TEXT.link .. (link.intoName or TEXT.unknown)
    out[#out + 1] = { small = Draw.fit(text, EntryView.RIGHT - EntryView.LEFT - SmallFont.width(how) - 4),
      x = EntryView.LEFT, y = y, colour = C.ink }
    right(kit, out, how, EntryView.RIGHT, y, EntryView.ORANGE)
  end
end

function EntryView.bio(kit, view)
  local C, Draw = kit.Palette.COL, kit.Draw
  local out = {}
  EntryView.page(kit, out, view)
  for i, f in ipairs(EntryView.FACTS) do
    local y = EntryView.FACTS_Y + (i - 1) * EntryView.FACT_H
    out[#out + 1] = { small = TEXT[f.label], x = EntryView.LEFT, y = y, colour = C.grey }
    local value = view[f.key]
    if f.key == "hatch" then value = value and TEXT.steps:format(value) or TEXT.none end
    right(kit, out, Draw.fit(tostring(value or TEXT.none), 96), EntryView.RIGHT, y, C.ink)
  end
  local gy = EntryView.GENDER_Y
  out[#out + 1] = { small = TEXT.gender, x = EntryView.LEFT, y = gy, colour = C.grey }
  local female = view.female
  if female == nil then
    right(kit, out, TEXT.genderless, EntryView.RIGHT, gy, C.grey)
  else
    local male = 1 - female
    out[#out + 1] = { rect = C.female, x = 60, y = gy + 2, w = 60, h = 4 }
    if male > 0 then out[#out + 1] = { rect = C.male, x = 60, y = gy + 2, w = math.floor(60 * male + 0.5), h = 4 } end
    if male > 0 then
      right(kit, out, view.maleText or "", EntryView.RIGHT, gy, C.male)
    else
      right(kit, out, view.femaleText or "", EntryView.RIGHT, gy, C.female)
    end
  end
  rule(kit, out, EntryView.EVO_RULE)
  EntryView.evolution(kit, out, view)
  rule(kit, out, EntryView.ITEMS_RULE)
  out[#out + 1] = { small = TEXT.wildItems, x = EntryView.LEFT, y = EntryView.ITEMS_Y, colour = C.grey }
  local items = {}
  for _, it in ipairs(view.wildItems or {}) do items[#items + 1] = it.name .. " " .. it.odds end
  local text = #items > 0 and table.concat(items, ", ") or TEXT.none
  right(kit, out, Draw.fit(text, EntryView.RIGHT - 52), EntryView.RIGHT, EntryView.ITEMS_Y, C.ink)
  if (view.evoPages or 1) > 1 then right(kit, out, TEXT.more, EntryView.RIGHT, EntryView.FOOT_Y, EntryView.ORANGE) end
  return out
end

-- ------------------------------------------------------------ Moves

EntryView.MOVE_Y, EntryView.MOVE_H, EntryView.MOVE_FOOT = 21, 10, 131

function EntryView.categoryShort(category)
  if category == "special" then return TEXT.spec end
  if category == "status" then return TEXT.stat end
  return TEXT.phys
end

function EntryView.moves(kit, view)
  local C, Draw, Palette = kit.Palette.COL, kit.Draw, kit.Palette
  local out = {}
  EntryView.page(kit, out, view)
  local rows = view.moves or {}
  for i, m in ipairs(rows) do
    local y = EntryView.MOVE_Y + (i - 1) * EntryView.MOVE_H
    if i > 1 then out[#out + 1] = { rect = C.rule, x = 8, y = y, w = 144, h = 1 } end
    local tc = m.type and Palette.type(m.type) or C.grey
    out[#out + 1] = { rect = tc, x = 0, y = y + (i > 1 and 1 or 0), w = 4, h = i > 1 and 9 or 10 }
    right(kit, out, m.label or "", 27, y + 2, C.grey)
    out[#out + 1] = { small = Draw.fit(m.name or "", 51), x = 30, y = y + 2, colour = C.ink }
    out[#out + 1] = { small = Draw.fit(Draw.typeName(m.type or ""), 36), x = 83, y = y + 2, colour = tc }
    right(kit, out, EntryView.categoryShort(m.category), 140, y + 2, C.grey)
    right(kit, out, m.power < 2 and TEXT.none or tostring(m.power), EntryView.RIGHT, y + 2, C.ink)
  end
  EntryView.movesFoot(kit, out, view, #rows)
  return out
end

-- The Moves page's foot: which list, which rows of how many, the keys.
function EntryView.movesFoot(kit, out, view, shown)
  local C = kit.Palette.COL
  local fy = EntryView.MOVE_FOOT
  out[#out + 1] = { rect = C.panel, x = 0, y = fy, w = EntryView.W, h = EntryView.H - fy }
  out[#out + 1] = { rect = C.rule, x = 0, y = fy, w = EntryView.W, h = 1 }
  local tm = view.moveList == "tm"
  local label
  if (view.moveCount or 0) == 0 then
    label = tm and TEXT.noTm or TEXT.noLevel
  else
    local first = view.moveFirst or 1
    label = (tm and TEXT.tmOf or TEXT.levelOf):format(first, first + shown - 1, view.moveCount)
  end
  -- Gleaming Unlocks without the MOVE CHIP: the list stops at a level.
  if view.moveCap and not tm then label = label .. TEXT.cap:format(view.moveCap) end
  out[#out + 1] = { small = label, x = EntryView.LEFT, y = fy + 3, colour = C.grey }
  local keys = tm and TEXT.toLevel or TEXT.toTm
  if (view.movePages or 1) > 1 then keys = TEXT.more .. "  " .. keys end
  right(kit, out, keys, EntryView.RIGHT, fy + 3, EntryView.ORANGE)
end

EntryView.PAGES = { info = EntryView.info, stats = EntryView.stats, bio = EntryView.bio, moves = EntryView.moves }

-- The Area page's frame, drawn over Crystal's map.
function EntryView.area(kit, view)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local out = {}
  if (view.nests or 0) == 0 then
    local w = SmallFont.width(TEXT.unknownArea) + 12
    local x = math.floor((EntryView.W - w) / 2)
    local y = EntryView.UNKNOWN_Y
    out[#out + 1] = { rect = C.ink, x = x - 1, y = y - 1, w = w + 2, h = 15, r = 4 }
    out[#out + 1] = { rect = C.paper, x = x, y = y, w = w, h = 13, r = 3 }
    out[#out + 1] = { small = TEXT.unknownArea, x = x + 6, y = y + 3, colour = C.ink }
  end
  local y = EntryView.AREA_FOOT_Y
  out[#out + 1] = { rect = C.bar, x = 0, y = y, w = EntryView.W, h = EntryView.AREA_FOOT_H }
  out[#out + 1] = { rect = C.barRule, x = 0, y = y, w = EntryView.W, h = 1 }
  local label = TEXT[view.region or "johto"] or TEXT.johto
  local teal = EntryView.TAB.area.colour
  local w = Draw.pillWidth(label)
  out[#out + 1] = { rect = teal, x = 3, y = y + 1, w = w, h = 9, r = 3 }
  out[#out + 1] = { small = label, x = 7, y = y + 2, colour = C.white }
  if view.otherRegion then
    right(kit, out, TEXT.select:format(TEXT[view.otherRegion] or ""), EntryView.W - 4, y + 2, C.barNote)
  end
  EntryView.bar(kit, out, view)
  return out
end

return EntryView
