-- The evolution (docs/dev/screens-rest-plan.md, decisions 2, 12 and 15).
--
-- The engine's EvolutionAnim keeps everything it does: its phases and
-- timings, the flashing, the balls of light, the new Pokemon's own
-- animation, B, the sounds, the music, the moves it learns and what it
-- writes.  This mod:
--
--   * draws it on the stage under the "Evolution" bar, "B Stop" at the
--     bar's right while B can still stop it (never on a stone's), the
--     picture moved from the engine's (56,16) to (52,30) and Crystal's text
--     box under it as the engine prints it;
--   * closes it on a card, after its lines and after any move it learns:
--     the new picture and name, the old icon beside "evolved!", the types,
--     the level, the six stats with what each gained and the moves it
--     learned.  With Gleaming Abilities the ability, with Gleaming Natures
--     the nature (its raised stat red, its lowered one blue), with Gleaming
--     IVs the IVs.  A or B closes it.  A stopped evolution ends as before,
--     with no card.
--
-- The stats are read before and after the engine's own `commit`; nothing
-- is changed.  The card goes before Gleaming Dex's new entry (the wraps are
-- put on after that mod's, see main.lua).
local Stage = require((...):gsub("Evolution$", "Stage"))

local Evolution = {}

Evolution.TAG = "gleaming_moments.evolution"
Evolution.TEXT = { evolved = "evolved!", lv = "Lv", learned = "Learned %s", stop = "B Stop" }
local TEXT = Evolution.TEXT
Evolution.STATS = {
  { key = "hp", name = "HP" }, { key = "attack", name = "Attack" }, { key = "defense", name = "Defense" },
  { key = "specialAttack", name = "Sp.Atk" }, { key = "specialDefense", name = "Sp.Def" },
  { key = "speed", name = "Speed" },
}
-- From the engine's picture box to the stage's.
Evolution.SHIFT_X, Evolution.SHIFT_Y = -4, 14

-- The phases B can still stop (the engine reads B in the flash; the two
-- before it lead there).
Evolution.STOPPABLE = { evolving = true, cry = true, flash = true }

function Evolution.stopHint(phase, force)
  return (not force) and Evolution.STOPPABLE[phase] == true
end

-- How many times the card and the stage were drawn, and the last card's
-- view (the driver's: a mod's love.graphics is its own copy).
Evolution.drawn = { stage = 0, card = 0 }
Evolution.last = nil

-- The six rows: { key, name, value, gain } from the stats before and after.
function Evolution.statRows(before, after)
  local out = {}
  before, after = before or {}, after or {}
  for _, s in ipairs(Evolution.STATS) do
    local v = tonumber(after[s.key]) or 0
    out[#out + 1] = { key = s.key, name = s.name, value = v, gain = v - (tonumber(before[s.key]) or v) }
  end
  return out
end

-- "+20", "-3", "+0".
function Evolution.gainText(gain)
  return (gain < 0 and "-" or "+") .. tostring(math.abs(gain))
end

-- The card's draw list.  view: name, types, level, ability, nature = {
-- name, up, down } or nil, ivs (a table) or nil, stats (rows), learned
-- (names).
function Evolution.card(kit, view)
  local out = {}
  local C, R = kit.Palette.COL, Stage.CARD
  local SF = kit.SmallFont
  Stage.card(kit, out, "evolve")
  local x = R.textX
  out[#out + 1] = { call = "text", text = view.name or "", x = x, y = 24, paper = C.paper, ink = C.ink }
  out[#out + 1] = { call = "mini", x = x - 2, y = 33 }
  out[#out + 1] = { small = TEXT.evolved, x = x + 16, y = 38, colour = C.grey }
  Stage.types(kit, out, view.types, x, 50, R.right)
  local lv = TEXT.lv .. tostring(view.level or 1)
  out[#out + 1] = { small = lv, x = x, y = 65, colour = C.ink }
  if view.ability then
    local ax = x + SF.width(lv) + 6
    out[#out + 1] = { small = kit.Draw.fit(view.ability, R.right - ax), x = ax, y = 65, colour = C.grey }
  end
  if view.nature then
    out[#out + 1] = { small = kit.Draw.fit(view.nature.name .. " nature", R.right - x), x = x, y = 75, colour = C.grey }
  end
  local up = view.nature and view.nature.up
  local down = view.nature and view.nature.down
  for i, row in ipairs(view.stats or {}) do
    local sx, sy = 6 + ((i - 1) % 2) * 78, 91 + math.floor((i - 1) / 2) * 8
    local nameColour = (row.key == up and C.red) or (row.key == down and C.blue) or C.grey
    out[#out + 1] = { small = row.name, x = sx, y = sy, colour = nameColour }
    local v = tostring(row.value)
    out[#out + 1] = { small = v, x = sx + 48 - SF.width(v), y = sy, colour = C.ink }
    out[#out + 1] = { small = Evolution.gainText(row.gain), x = sx + 52, y = sy,
      colour = row.gain < 0 and C.red or C.green }
  end
  local ivs = Stage.ivLine(view.ivs)
  if ivs then out[#out + 1] = { small = ivs, x = 6, y = 116, colour = C.grey } end
  if view.learned and #view.learned > 0 then
    local line = TEXT.learned:format(table.concat(view.learned, ", "))
    local max = R.right - SF.width(Stage.NEXT) - 6 - 6
    out[#out + 1] = { small = kit.Draw.fit(line, max), x = 6, y = R.footY, colour = C.ink }
  end
  return out
end

-- The card's view from the screen after its commit.  `extras` = {
-- ability(mon) -> name or nil, nature(mon) -> { name, up, down } or nil,
-- ivs(mon) -> table or nil }.
function Evolution.view(anim, extras)
  local mon = anim.evolved or {}
  local data = anim.data or {}
  local def = data.pokemon and data.pokemon[mon.species] or {}
  local view = { name = Stage.mixed(anim.newName or def.name or mon.species), level = mon.level or 1 }
  view.types = Stage.typesOf(def.types or mon.types)
  Stage.extras(view, extras, mon)
  local after = {}
  for k, v in pairs(mon.stats or {}) do after[k] = v end
  after.hp = mon.maxHp or after.hp
  view.stats = Evolution.statRows(anim.gleamingBefore, after)
  view.learned = {}
  for _, id in ipairs(anim.learned or {}) do
    local m = (data.moves or {})[id] or {}
    view.learned[#view.learned + 1] = Stage.mixed(m.name or id)
  end
  return view
end

-- deps: Patch, EvolutionAnim, Chrome, kit, paint = src/Paint.lua, on(),
-- extras (as Evolution.view), log(fmt, ...).
function Evolution.install(deps)
  local Patch, EvolutionAnim, Chrome, kit = deps.Patch, deps.EvolutionAnim, deps.Chrome, deps.kit
  local Paint = deps.paint
  local broken = false
  local function on() return not broken and deps.on() end
  local function fail(what, err)
    broken = true
    if deps.log then
      deps.log("evolution: the %s failed, Crystal's screen for this session: %s", what, tostring(err))
    end
  end

  -- The stats before the engine writes the new Pokemon.
  Patch.wrap(EvolutionAnim, "commit", Evolution.TAG, function(original, self, ...)
    local before = {}
    for k, v in pairs(self.mon and self.mon.stats or {}) do before[k] = v end
    before.hp = (self.mon and self.mon.maxHp) or before.hp
    self.gleamingBefore = before
    return original(self, ...)
  end)

  -- "done" after an evolution that happened: the card first.
  Patch.wrap(EvolutionAnim, "setPhase", Evolution.TAG, function(original, self, phase, ...)
    if phase == "done" and self.evolved and not self.canceled and not self.gleamingCarded and on() then
      self.gleamingCarded = true
      local ok, view = pcall(Evolution.view, self, deps.extras)
      if ok then
        self.gleamingCard = view
        self.phase, self.timer, self.lines = "gleamingCard", 0, nil
        return
      end
      fail("card", view)
    end
    return original(self, phase, ...)
  end)

  Patch.wrap(EvolutionAnim, "update", Evolution.TAG, function(original, self, ...)
    if self.phase == "gleamingCard" then
      if not self.gleamingCard then return self:setPhase("done") end
      local input = self.game and self.game.input
      if input and (input:wasPressed("a") or input:wasPressed("b")) then self:setPhase("done") end
      return
    end
    return original(self, ...)
  end)

  local function drawCard(self)
    local G = love.graphics
    Chrome.clear()
    Evolution.last = self.gleamingCard
    Stage.draw(kit, Evolution.card(kit, self.gleamingCard), {
      text = Paint.text,
      pic = function(d)
        local image, trueColor = self:pic(self.newSpecies)
        local shiny = self.evolved and self.evolved.shiny
        Paint.pic(image, trueColor, Paint.monColors(self.palettes, self.newSpecies, shiny), d.x, d.y)
      end,
      mini = function(d) if self.mon then Paint.icon(self.game, self.mon, d.x, d.y) end end,
    })
    G.setColor(1, 1, 1, 1)
    Evolution.drawn.card = Evolution.drawn.card + 1
  end

  local function drawStage(self)
    local G = love.graphics
    Chrome.clear()
    local note = Evolution.stopHint(self.phase, self.force) and TEXT.stop or nil
    Stage.draw(kit, Stage.backdrop(kit, "evolve", note))
    if self.phase ~= "evolving" and self.phase ~= "learn" then
      G.push()
      G.translate(Evolution.SHIFT_X, Evolution.SHIFT_Y)
      self:drawPic()
      self:drawBalls()
      G.pop()
    end
    if self.lines then
      Chrome.box(0, 12, 20, 6)
      for index, line in ipairs(self.lines) do Chrome.print(line, 1, 14 + (index - 1) * 2) end
    end
    G.setColor(1, 1, 1, 1)
    Evolution.drawn.stage = Evolution.drawn.stage + 1
  end

  Patch.wrap(EvolutionAnim, "drawPanel", Evolution.TAG, function(original, self, ...)
    if self.phase == "gleamingCard" then
      if not self.gleamingCard then return original(self, ...) end
      local ok, err = pcall(drawCard, self)
      if ok then return end
      -- No card to fall back on: the evolution goes on as Crystal's.
      fail("card", err)
      self.gleamingCard = nil
      love.graphics.setColor(1, 1, 1, 1)
      return original(self, ...)
    end
    if not on() then return original(self, ...) end
    local ok, err = pcall(drawStage, self)
    if ok then return end
    fail("stage", err)
    return original(self, ...)
  end)
end

return Evolution
