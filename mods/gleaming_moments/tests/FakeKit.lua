-- A stand-in for gleaming_ui's kit (its exports), for the unit tests: the
-- same functions, entries that say what was asked for.  The small font is
-- four pixels a character.  Draw.list records each list it is given in
-- FakeKit.drawn.
local K = {}

local function c(n) return { n, n, n } end
K.Palette = {
  COL = {
    paper = c(255), ink = c(24), grey = c(120), rule = c(200), white = c(248), panel = c(236),
    picked = { 255, 232, 160 }, pickedOutline = { 248, 128, 16 },
    moving = { 88, 160, 248 }, bar = { 32, 36, 56 }, gold = { 255, 200, 64 },
    green = { 48, 184, 72 }, blue = { 64, 144, 248 },
    barRule = c(72), barNote = c(176), exp = { 64, 144, 248 },
    male = { 64, 136, 232 }, female = { 232, 88, 112 }, red = { 224, 72, 56 }, outline = { 32, 36, 56 },
  },
}

K.Palette.tint = function(col) return col end
K.Palette.type = function() return c(150) end
K.Palette.inkOn = function() return c(248) end

K.SmallFont = { width = function(text) return #tostring(text) * 4 end }

local STATUS = { psn = "PSN", poison = "PSN", tox = "TOX", brn = "BRN", frz = "FRZ", par = "PAR", slp = "SLP" }

K.Draw = {
  PILL_H = 11,
  BADGE_H = 9,
  badgeWidth = function(key) return #key * 4 + 4 end,
  fit = function(text, max)
    text = tostring(text or "")
    if #text * 4 <= max then return text end
    return text:sub(1, math.max(0, math.floor(max / 4) - 2)) .. ".."
  end,
  typeName = function(t) return (tostring(t):gsub("_TYPE$", "")) end,
  pillWidth = function(label) return #label * 4 + 8 end,
  pill = function(out, label, x, y, colour)
    out[#out + 1] = { pill = label, x = x, y = y, colour = colour }
    return #label * 4 + 8
  end,
  typePill = function(out, t, x, y)
    out[#out + 1] = { pill = t, x = x, y = y }
    return #t * 4 + 8
  end,
  bar = function(out, label, _, icon, note)
    out[#out + 1] = { bar = label, note = note, icon = icon }
  end,
  hpBar = function(out, x, y, w, hp, maxHp)
    out[#out + 1] = { hp = true, x = x, y = y, w = w, frac = (hp or 0) / maxHp }
  end,
  badge = function(out, key, right, y)
    out[#out + 1] = { badge = key, x = right - (#key * 4 + 4), y = y }
    return right - (#key * 4 + 4)
  end,
  gender = function(g)
    if g == "male" then return "M", K.Palette.COL.male end
    if g == "female" then return "F", K.Palette.COL.female end
    return nil
  end,
  statusKey = function(status, hp)
    if hp ~= nil and hp <= 0 then return "FNT" end
    return status and STATUS[tostring(status):lower()] or nil
  end,
  card = function(out, x, y, w, h, fill, outline)
    out[#out + 1] = { card = true, x = x, y = y, w = w, h = h, fill = fill, outline = outline }
  end,
  list = function(list) K.drawn[#K.drawn + 1] = list end,
}

K.drawn = {}

return K
