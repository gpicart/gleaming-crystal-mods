-- The egg hatching (docs/dev/screens-rest-plan.md, decisions 2, 13 and 15).
--
-- The engine's EggHatchAnim keeps the wobble, the cracks, the shell pieces,
-- the music, the cry and its timings.  This mod:
--
--   * draws it on the stage under the green "Egg" bar, the egg and the
--     newborn moved by the same offset, so the cracks stay on the shell;
--   * closes it on the newborn's card, before "came out of its EGG!" and
--     the nickname question, which stay Crystal's: its picture, name,
--     gender and shiny star, where it hatched (Crystal's caught data), its
--     types and level, its moves and how many of them are egg moves.  With
--     Gleaming Abilities its ability, with Gleaming Natures its nature and
--     the stats it raises and lowers, with Gleaming IVs its IVs.  A or B
--     closes it.
local Stage = require((...):gsub("Hatch$", "Stage"))

local Hatch = {}

Hatch.TAG = "gleaming_moments.hatch"
Hatch.TEXT = {
  hatchedAt = "Hatched at %s", hatched = "Hatched from an Egg", lv = "Lv", nature = "nature",
  moves = "Moves", eggMoves = "Egg moves: %d",
}
local TEXT = Hatch.TEXT
Hatch.SHIFT_X, Hatch.SHIFT_Y = -4, 6
Hatch.SHORT = { attack = "Atk", defense = "Def", specialAttack = "SpA", specialDefense = "SpD", speed = "Spe" }
Hatch.STAR = { "...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", "##...##" }

-- How many times the card and the stage were drawn, and the last card's
-- view (the driver's).
Hatch.drawn = { stage = 0, card = 0 }
Hatch.last = nil

-- How many of `moves` (ids) are in `eggMoves` (ids).
function Hatch.eggMoveCount(moves, eggMoves)
  local set, n = {}, 0
  for _, id in ipairs(eggMoves or {}) do set[id] = true end
  for _, id in ipairs(moves or {}) do if set[id] then n = n + 1 end end
  return n
end

-- The card's draw list.  view: name, gender, shiny, place, types, level,
-- ability, nature = { name, up, down } or nil, ivs or nil, moves (names),
-- eggMoves (a count).
function Hatch.card(kit, view)
  local out = {}
  local C, R = kit.Palette.COL, Stage.CARD
  local SF = kit.SmallFont
  Stage.card(kit, out, "egg")
  local x = R.textX
  out[#out + 1] = { call = "text", text = view.name or "", x = x, y = 24, paper = C.paper, ink = C.ink }
  local nx = x + 8 * #tostring(view.name or "") + 1
  local mark, markColour = kit.Draw.gender(view.gender)
  if mark then
    out[#out + 1] = { small = mark, x = nx, y = 25, colour = markColour }
    nx = nx + SF.width(mark) + 2
  end
  if view.shiny then out[#out + 1] = { glyph = Hatch.STAR, x = nx, y = 24, colour = C.gold } end
  local where = view.place and TEXT.hatchedAt:format(view.place) or TEXT.hatched
  out[#out + 1] = { small = kit.Draw.fit(where, R.right - x), x = x, y = 35, colour = C.grey }
  Stage.types(kit, out, view.types, x, 46, R.right)
  out[#out + 1] = { small = TEXT.lv .. tostring(view.level or 1), x = x, y = 61, colour = C.ink }
  if view.ability then
    out[#out + 1] = { small = kit.Draw.fit(view.ability, R.right - x), x = x, y = 71, colour = C.grey }
  end
  local y = 91
  if view.nature then
    local nature = view.nature.name .. " " .. TEXT.nature
    out[#out + 1] = { small = nature, x = 6, y = y, colour = C.ink }
    local nxt = 6 + SF.width(nature) + 6
    if view.nature.up then
      local s = "+" .. (Hatch.SHORT[view.nature.up] or view.nature.up)
      out[#out + 1] = { small = s, x = nxt, y = y, colour = C.red }
      nxt = nxt + SF.width(s) + 4
    end
    if view.nature.down then
      out[#out + 1] = { small = "-" .. (Hatch.SHORT[view.nature.down] or view.nature.down), x = nxt, y = y,
        colour = C.blue }
    end
    y = y + 8
  end
  out[#out + 1] = { small = TEXT.moves, x = 6, y = y, colour = C.grey }
  for i, name in ipairs(view.moves or {}) do
    if i > 4 then break end
    out[#out + 1] = { small = kit.Draw.fit(name, 56), x = 34 + ((i - 1) % 2) * 60,
      y = y + math.floor((i - 1) / 2) * 8, colour = C.ink }
  end
  local ivs = Stage.ivLine(view.ivs)
  if ivs then out[#out + 1] = { small = ivs, x = 6, y = 116, colour = C.grey } end
  if (view.eggMoves or 0) > 0 then
    out[#out + 1] = { small = TEXT.eggMoves:format(view.eggMoves), x = 6, y = R.footY, colour = C.grey }
  end
  return out
end

-- A Pokemon's moves: their names in mixed case and their ids.
function Hatch.moveNames(mon, data)
  local names, ids = {}, {}
  for _, entry in ipairs(mon.moves or {}) do
    local id = type(entry) == "table" and entry.id or entry
    if type(id) == "string" and id ~= "" and id ~= "NO_MOVE" then
      ids[#ids + 1] = id
      local m = (data.moves or {})[id] or {}
      names[#names + 1] = Stage.mixed(m.name or id)
    end
  end
  return names, ids
end

-- The card's view from the newborn's record.  extras: ability, nature, ivs
-- (as Evolution.view), place(mon) -> where it hatched or nil.
function Hatch.view(mon, data, extras)
  extras = extras or {}
  data = data or {}
  local def = data.pokemon and data.pokemon[mon.species] or {}
  -- The species: the nickname question comes after the card.
  local name = def.name or mon.species
  local view = {
    name = Stage.mixed(name), gender = mon.gender, shiny = mon.shiny and true or false,
    level = mon.level or 1,
  }
  view.types = Stage.typesOf(def.types)
  view.place = extras.place and extras.place(mon) or nil
  Stage.extras(view, extras, mon)
  local ids
  view.moves, ids = Hatch.moveNames(mon, data)
  view.eggMoves = Hatch.eggMoveCount(ids, def.eggMoves)
  return view
end

-- deps: Patch, EggHatchAnim, Chrome, kit, paint, on(), extras, log.
function Hatch.install(deps)
  local Patch, EggHatchAnim, Chrome, kit, Paint = deps.Patch, deps.EggHatchAnim, deps.Chrome, deps.kit, deps.paint
  local broken = false
  local function on() return not broken and deps.on() end
  local function fail(what, err)
    broken = true
    if deps.log then deps.log("hatching: the %s failed, Crystal's screen for this session: %s", what, tostring(err)) end
  end

  -- The engine's last beat: the card first, then the engine's own finish
  -- (its onDone: "came out of its EGG!").
  Patch.wrap(EggHatchAnim, "finish", Hatch.TAG, function(original, self, ...)
    if not self.gleamingCarded and type(self.mon) == "table" and on() then
      self.gleamingCarded = true
      local ok, view = pcall(Hatch.view, self.mon, self.data, deps.extras)
      if ok then
        self.gleamingCard = view
        self.done = true
        return
      end
      fail("card", view)
    end
    return original(self, ...)
  end)

  Patch.wrap(EggHatchAnim, "update", Hatch.TAG, function(original, self, ...)
    if self.gleamingCard and not self.gleamingClosed then
      local input = self.game and self.game.input
      if broken or (input and (input:wasPressed("a") or input:wasPressed("b"))) then
        self.gleamingClosed = true
        return self:finish()
      end
      return
    end
    return original(self, ...)
  end)

  local function drawCard(self)
    Chrome.clear()
    Hatch.last = self.gleamingCard
    Stage.draw(kit, Hatch.card(kit, self.gleamingCard), {
      text = Paint.text,
      pic = function(d)
        local image, trueColor = self:pic()
        Paint.pic(image, trueColor, self:picColors(), d.x, d.y)
      end,
    })
    Hatch.drawn.card = Hatch.drawn.card + 1
  end

  local function drawStage(self)
    local G = love.graphics
    Chrome.clear()
    Stage.draw(kit, Stage.backdrop(kit, "egg", nil, Stage.H))
    G.push()
    G.translate(Hatch.SHIFT_X - (self.shakeX or 0), Hatch.SHIFT_Y)
    self:drawPic()
    self:drawSprites()
    G.pop()
    G.setColor(1, 1, 1, 1)
    Hatch.drawn.stage = Hatch.drawn.stage + 1
  end

  Patch.wrap(EggHatchAnim, "drawPanel", Hatch.TAG, function(original, self, ...)
    if self.gleamingCard and not self.gleamingClosed then
      if broken then return original(self, ...) end
      local ok, err = pcall(drawCard, self)
      if ok then return end
      fail("card", err)
      return original(self, ...)
    end
    if not on() then return original(self, ...) end
    local ok, err = pcall(drawStage, self)
    if ok then return end
    fail("stage", err)
    return original(self, ...)
  end)
end

return Hatch
