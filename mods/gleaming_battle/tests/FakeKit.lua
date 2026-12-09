-- A stand-in for gleaming_ui's kit (its exports), for the unit tests: the
-- same functions, entries that say what was asked for.  The small font is
-- four pixels a character.  Draw.list records each list it is given in
-- FakeKit.drawn.
local K = {}

K.Palette = {
  COL = {
    paper = { 255, 255, 255 }, outline = { 32, 36, 56 }, ink = { 24, 24, 32 }, white = { 248, 248, 248 },
    gold = { 255, 200, 64 }, red = { 224, 72, 56 }, rule = { 200, 208, 220 }, exp = { 64, 144, 248 },
    male = { 64, 136, 232 }, female = { 232, 88, 112 },
    picked = { 255, 232, 160 }, grey = { 120, 128, 144 }, shadow = { 150, 156, 176 },
  },
  type = function(t) return { t = tostring(t) } end,
}

K.SmallFont = { width = function(text) return #tostring(text) * 4 end }

local STATUS = { psn = "PSN", poison = "PSN", toxic = "TOX", burn = "BRN", freeze = "FRZ", paralyze = "PAR",
  sleep = "SLP" }

K.Draw = {
  BADGE_H = 9,
  card = function(out, x, y, w, h) out[#out + 1] = { card = true, x = x, y = y, w = w, h = h } end,
  hpBar = function(out, x, y, w, hp, maxHp)
    out[#out + 1] = { hp = true, x = x, y = y, w = w, frac = (hp or 0) / maxHp }
  end,
  badgeWidth = function(key) return #key * 4 + 4 end,
  pill = function(out, label, x, y, colour)
    out[#out + 1] = { rect = colour, x = x, y = y, w = #label * 4 + 8, h = 11 }
    out[#out + 1] = { small = label, x = x + 4, y = y + 2 }
    return #label * 4 + 8
  end,
  badge = function(out, key, right, y)
    out[#out + 1] = { badge = true, key = key, x = right - (#key * 4 + 4), y = y }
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
  typePill = function(out, t, x, y)
    out[#out + 1] = { pill = tostring(t), x = x, y = y }
    return #tostring(t) * 4 + 8
  end,
  list = function(list) K.drawn[#K.drawn + 1] = list end,
}

K.drawn = {}

return K
