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

EntryView.LABELS = {
  pokemon = " Pok\195\169mon", height = "Height", weight = "Weight", unknown = "?????", new = "New",
  cry = "A Cry", back = "B Back", unknownArea = "Area unknown", johto = "Johto", kanto = "Kanto",
  select = "SEL %s",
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
    out[#out + 1] = { page = tab.page, label = t.label, colour = t.colour, x = x, w = w, open = open }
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
function EntryView.info(kit, view)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local out = {}
  EntryView.bar(kit, out, view)
  out[#out + 1] = { rect = C.paper, x = 0, y = EntryView.BAR_H, w = EntryView.W, h = EntryView.H - EntryView.BAR_H }
  local p = EntryView.PORTRAIT
  out[#out + 1] = { rect = C.rule, x = p.x, y = p.y, w = p.size, h = p.size, r = 4 }
  out[#out + 1] = { rect = C.paper, x = p.x + 1, y = p.y + 1, w = p.size - 2, h = p.size - 2, r = 3 }
  out[#out + 1] = { call = "pic", species = view.species, seen = view.seen, x = p.x + p.pic, y = p.y + p.pic }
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
