-- The pieces every moment shares (docs/dev/screens-rest-plan.md, decision
-- 2): the bar over the screen, the stage the animation plays on, and the
-- frame of the card the moment closes on.
--
--   the bar     gleaming_ui's dark bar, the moment's chip (its drawing and
--               its name) and a note at the right ("B Stop", "1/6")
--   the stage   the moment's colour mixed with white, a white spotlight and
--               a shadow under the picture's feet; the animation is
--               Crystal's, drawn over it
--   the card    paper, the bar, the picture's box at the left, two rules
--               and "A Next"
--
-- Each piece adds entries to a draw list in gleaming_ui's format
-- (kit.Draw.list), plus two of this mod's own calls: { call = "ellipse" }
-- and { call = "pic" }.  Pure: tested without LOVE.
--
-- Ported from Gleaming Crystal's MomentView (gpicart/gleaming-crystal,
-- cart/runtime/ui/MomentView.lua).
local Stage = {}

Stage.W, Stage.H = 160, 144
Stage.BAR_H = 20

-- Each moment's colour, name and drawing for the bar's chip.
Stage.MOMENTS = {
  evolve = { label = "Evolution", colour = { 144, 96, 216 }, icon = {
    "....#.....", "...###....", "..#####...", ".#######..", "....#.....",
    "...###....", "..#####...", ".#######..", "...###....", "...###....",
  } },
  egg = { label = "Egg", colour = { 40, 152, 96 }, icon = {
    "...###....", "..#####...", ".#######..", ".#######..", "#########.",
    "###.#####.", "##.#.#.##.", "#########.", ".#######..", "..#####...",
  } },
  hall = { label = "Hall of Fame", colour = { 200, 148, 32 }, icon = {
    "..........", "#...#...#.", "#...#...#.", "##.###.##.", "#########.",
    "#########.", "#########.", "..........", "#########.", "..........",
  } },
}

-- `c` mixed with white: `parts` of white to one of `c`.
function Stage.tint(c, parts)
  local function mix(v) return math.floor((v + 255 * parts) / (parts + 1)) end
  return { mix(c[1]), mix(c[2]), mix(c[3]) }
end

-- The bar of `moment` (a key of MOMENTS), with `note` at its right.
function Stage.bar(kit, out, moment, note)
  local m = Stage.MOMENTS[moment]
  kit.Draw.bar(out, m.label, m.colour, m.icon, note)
end

-- The stage behind an animation, from y 20 to `bottom` (97 by default):
-- the moment's tint, a white spotlight cut at the stage's edges, the shadow
-- under the picture's feet (the picture's box ends at y 86).
Stage.TOP, Stage.BOTTOM = 20, 97

function Stage.stage(kit, out, moment, bottom)
  local c = Stage.MOMENTS[moment].colour
  local y0, y1 = Stage.TOP, bottom or Stage.BOTTOM
  out[#out + 1] = { rect = Stage.tint(c, 5), x = 0, y = y0, w = Stage.W, h = y1 - y0 }
  out[#out + 1] = { call = "ellipse", colour = kit.Palette.COL.white, x = 34, y = y0 + 6, w = 92,
    h = Stage.BOTTOM - y0 + 2, clip = { 0, y0, Stage.W, y1 - y0 } }
  out[#out + 1] = { call = "ellipse", colour = Stage.tint(c, 2), x = 48, y = 81, w = 64, h = 11 }
end

-- A whole animation's backdrop: the bar over the stage.
function Stage.backdrop(kit, moment, note, bottom)
  local out = {}
  Stage.stage(kit, out, moment, bottom)
  Stage.bar(kit, out, moment, note)
  return out
end

-- ------------------------------------------------------------ the card

Stage.CARD = { picX = 4, picY = 24, picBox = 60, textX = 68, right = 156, rule1 = 88, rule2 = 125, footY = 129 }
Stage.NEXT = "A Next"

-- The card's frame: the paper, the bar, the picture's box (a { call =
-- "pic" } inside it), the two rules and "A Next".
function Stage.card(kit, out, moment, note)
  local C, R = kit.Palette.COL, Stage.CARD
  out[#out + 1] = { rect = C.paper, x = 0, y = 0, w = Stage.W, h = Stage.H }
  Stage.bar(kit, out, moment, note)
  out[#out + 1] = { rect = C.rule, x = R.picX, y = R.picY, w = R.picBox, h = R.picBox, r = 4 }
  out[#out + 1] = { rect = C.panel, x = R.picX + 1, y = R.picY + 1, w = R.picBox - 2, h = R.picBox - 2, r = 3 }
  out[#out + 1] = { call = "pic", x = R.picX + 2, y = R.picY + 2, w = 56, h = 56 }
  out[#out + 1] = { rect = C.rule, x = 4, y = R.rule1, w = 152, h = 1 }
  out[#out + 1] = { rect = C.rule, x = 4, y = R.rule2, w = 152, h = 1 }
  out[#out + 1] = { small = Stage.NEXT, x = R.right - kit.SmallFont.width(Stage.NEXT), y = R.footY,
    colour = C.pickedOutline or C.ink }
end

-- Type pills from `x` on one line, stopping before `right`.  Returns the
-- x after the last.
function Stage.types(kit, out, types, x, y, right)
  for _, t in ipairs(types or {}) do
    local w = kit.Draw.pillWidth(kit.Draw.typeName(t))
    if x + w > right then break end
    kit.Draw.typePill(out, t, x, y)
    x = x + w + 3
  end
  return x
end

-- The IVs' line ("IVs 31 12 5 30 18 22", in the summary's order: HP,
-- Attack, Defense, Sp.Atk, Sp.Def, Speed) or nil.
Stage.IV_ORDER = { "hp", "attack", "defense", "specialAttack", "specialDefense", "speed" }

function Stage.ivLine(ivs)
  if type(ivs) ~= "table" then return nil end
  local parts = {}
  for _, key in ipairs(Stage.IV_ORDER) do parts[#parts + 1] = tostring(tonumber(ivs[key]) or 0) end
  return "IVs " .. table.concat(parts, " ")
end

-- A name in mixed case: "DOUBLE-EDGE" -> "Double-Edge", "MR.MIME" ->
-- "Mr.Mime"; a name already in mixed case is kept.
function Stage.mixed(s)
  s = tostring(s or "")
  if s:upper() ~= s then return s end
  return (s:lower():gsub("^%l", string.upper):gsub("([%s%-%.])(%l)", function(a, b) return a .. b:upper() end))
end

-- A species' types, the second only when it differs.
function Stage.typesOf(types)
  local out = {}
  for _, t in ipairs(types or {}) do
    if t ~= out[1] then out[#out + 1] = t end
  end
  return out
end

-- The other mods' lines on a card: `extras` = { ability(mon) -> name or nil,
-- nature(mon) -> { name, up, down } or nil, ivs(mon) -> table or nil }.
function Stage.extras(view, extras, mon)
  extras = extras or {}
  view.ability = extras.ability and extras.ability(mon) or nil
  view.nature = extras.nature and extras.nature(mon) or nil
  view.ivs = extras.ivs and extras.ivs(mon) or nil
  return view
end

-- A shiny star, drawn in gold.
Stage.STAR = { "...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", "##...##" }

-- ------------------------------------------------------------ drawing

-- Runs `fn` with drawing cut to the rectangle (x, y, w, h) of the current
-- transform.
function Stage.clipped(x, y, w, h, fn)
  local G = love.graphics
  G.push("all")
  local x1, y1 = G.transformPoint(x, y)
  local x2, y2 = G.transformPoint(x + w, y + h)
  G.intersectScissor(math.floor(x1), math.floor(y1), math.max(0, math.ceil(x2 - x1)), math.max(0, math.ceil(y2 - y1)))
  local ok, err = pcall(fn)
  G.pop()
  if not ok then error(err, 0) end
end

-- Draws a list with the kit, `ctx`'s calls and the ellipse.
function Stage.draw(kit, list, ctx)
  local G = love.graphics
  local all = {}
  for k, v in pairs(ctx or {}) do all[k] = v end
  all.ellipse = function(d)
    local c = d.colour
    G.push("all")
    if d.clip then
      local x1, y1 = G.transformPoint(d.clip[1], d.clip[2])
      local x2, y2 = G.transformPoint(d.clip[1] + d.clip[3], d.clip[2] + d.clip[4])
      G.intersectScissor(math.floor(x1), math.floor(y1), math.max(0, math.ceil(x2 - x1)),
        math.max(0, math.ceil(y2 - y1)))
    end
    G.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
    G.ellipse("fill", d.x + d.w / 2, d.y + d.h / 2, d.w / 2, d.h / 2)
    G.pop()
  end
  kit.Draw.list(list, all)
  G.setColor(1, 1, 1, 1)
end

return Stage
