-- The CANDY JAR used from the bag with Crystal's own boxes
-- (docs/dev/candy-plan.md, pull request 1; the owner's mock
-- candy/maqueta/maqueta-candy-jar.png):
--
--   1. Crystal's party menu, "Use on which PKMN?".
--   2. "Which candy for <MON>? (LvN)" with the five sizes and their counts
--      in a box on the right (src/ListBox.lua); B goes back to the party, a
--      size with none says "You don't have any.".
--   3. How many: Crystal's quantity box (×01) over a text box with the
--      level reached ("Lv12 → Lv20"); up and down one, left and right ten,
--      at most what the jar has and what the Pokemon can use before Lv 100
--      or the level cap.  B goes back to the sizes.
--   4. "×5 EXP.CANDY S: Lv12 → Lv20. Use?" YES / NO.
--   5. The points go in through the engine's Mon.gainExperience (the
--      level, the stats; Gleaming Moveset's line moves wrap it), "<MON> grew
--      to level N!" in the party menu, then the moves of every level passed
--      and a level evolution, as the Rare Candy's (Game2:afterRareCandy).
--
-- An Egg and a Pokemon at Lv 100 are refused with Crystal's "It won't have
-- any effect."; one at the level cap with the cap's line.
--
-- With Gleaming UI installed and its FRAME on GLEAMING, steps 2 to 4 are
-- one screen in Gleaming's look instead (src/JarScreen.lua).
--
--   Jar.open(game, deps)   deps: Candy, ListBox, Mon, ItemEffects, Happiness,
--                          counts() -> the five counts, setCounts(list),
--                          cap() -> the level cap or nil, capText(name),
--                          kit() -> Gleaming UI's exports or nil, JarScreen
local Jar = {}

-- The text box's rows and the quantity box, in tiles (Crystal's toss box
-- sits right above the text box, on the right).
Jar.QTY = { x = 15, y = 9, w = 5, h = 3 }

-- The experience a Pokemon may reach and the level that is: Lv 100, or the
-- cap's first point when the cap is lower.
function Jar.ceiling(Mon, data, mon, cap)
  local def = data and data.pokemon and data.pokemon[Mon.partySpecies(mon)]
  local growth = Mon.growthFor(data, def and def.growthRate)
  local top = Jar.MAX_LEVEL or 100
  if cap and cap < top then top = cap end
  return Mon.experienceForLevel(growth, top), top, growth
end

-- The level `exp` is at for `growth`.
function Jar.levelAt(Mon, growth, exp)
  return Mon.levelForExperience(growth, exp)
end

local function stackTop(game)
  return game and game.stack and game.stack:top()
end

local function popTo(game, state)
  while game.stack and game.stack:top() and game.stack:top() ~= state do game.stack:pop() end
end

-- The quantity box: a state over the party menu that draws the text box
-- and the ×NN box itself, so the level shown follows the number.
local Quantity = {}
Quantity.__index = Quantity
Quantity.isOpaque = false

function Quantity.new(game, opts)
  return setmetatable({ game = game, n = 1, max = opts.max, line = opts.line, onDone = opts.onDone }, Quantity)
end

function Quantity.wantsFillScale() return true end

function Quantity:playSfx(name)
  local data = self.game and self.game.data
  pcall(function() require("src.core.Sound").play(data, name) end)
end

function Quantity:finish(n)
  if self.done then return end
  self.done = true
  self:playSfx("Sfx_ReadText2")
  if stackTop(self.game) == self then self.game.stack:pop() end
  if self.onDone then self.onDone(n) end
end

function Quantity:step(pressed)
  if pressed("a") then return self:finish(self.n) end
  if pressed("b") then return self:finish(0) end
  local n = self.n
  if pressed("up") then n = n >= self.max and 1 or n + 1 end
  if pressed("down") then n = n <= 1 and self.max or n - 1 end
  if pressed("right") then n = math.min(self.max, n + 10) end
  if pressed("left") then n = math.max(1, n - 10) end
  self.n = n
end

function Quantity:update(_dt)
  if self.done then return end
  local input = self.game and self.game.input
  if input then self:step(function(k) return input:wasPressed(k) end) end
end

function Quantity:draw()
  local Chrome = require("src.ui.gen2.Chrome")
  Chrome.box(0, 12, 20, 6)
  local first, second = self.line(self.n)
  Chrome.print(first, 1, 14)
  Chrome.print(second, 1, 16)
  local q = Jar.QTY
  Chrome.box(q.x, q.y, q.w, q.h)
  Chrome.print(("×%02d"):format(self.n), q.x + 1, q.y + 1)
  love.graphics.setColor(1, 1, 1, 1)
end

Jar.Quantity = Quantity

function Jar.open(game, deps)
  local Candy, ListBox, Mon = deps.Candy, deps.ListBox, deps.Mon
  local ItemEffects = deps.ItemEffects
  local Screens = require("src.ui.Screens")
  local TextBox = require("src.render.TextBox")
  local data = game.data
  local party = (game.save and game.save.party) or {}
  if #party == 0 then
    game.stack:push(TextBox.new(game, "You don't have a\n#MON!"))
    return
  end

  local menu
  local function noEffect(slot, text)
    menu:showItemResult(slot, { text = text or ItemEffects.text(data, ItemEffects.TEXT_NO_EFFECT) })
  end

  local pickSize
  local function use(slot, mon, i, n)
    local counts = deps.counts()
    if (counts[i] or 0) < n then return noEffect(slot) end
    local size = Candy.SIZES[i]
    local ceiling = Jar.ceiling(Mon, data, mon, deps.cap())
    local before = mon.experience or 0
    local gain = Candy.after(before, ceiling, size.points, n) - before
    counts[i] = counts[i] - n
    deps.setCounts(counts)
    local result = Mon.gainExperience(mon, gain, data) or {}
    local name = Mon.displayName(mon)
    local text, sfx
    if (result.levels or 0) > 0 then
      if deps.Happiness then pcall(deps.Happiness.change, mon, "GAINLEVEL") end
      text = ItemEffects.text(data, "_GrewToLevelText", name, mon.level)
      sfx = "Sfx_DexFanfare5079"
    else
      text = ("%s gained\n%d EXP. Points!"):format(name, gain)
    end
    menu:showItemResult(slot, {
      text = text, sfx = sfx,
      onDone = function()
        if (result.levels or 0) == 0 then return end
        popTo(game, menu)
        if stackTop(game) == menu then game.stack:pop() end
        game:afterRareCandy(mon, { learned = result.learned or {} })
      end,
    })
  end

  local function confirm(slot, mon, i, n)
    local size = Candy.SIZES[i]
    local ceiling, _, growth = Jar.ceiling(Mon, data, mon, deps.cap())
    local to = Jar.levelAt(Mon, growth, Candy.after(mon.experience or 0, ceiling, size.points, n))
    local text = to > mon.level and Candy.TEXT.confirm:format(n, size.name, mon.level, to)
      or Candy.TEXT.noLevel:format(n, size.name)
    game.stack:push(TextBox.new(game, text, nil, {
      choice = function(yes)
        if yes then use(slot, mon, i, n) else pickSize(slot, mon) end
      end,
    }))
  end

  local function howMany(slot, mon, i)
    local size = Candy.SIZES[i]
    local ceiling, _, growth = Jar.ceiling(Mon, data, mon, deps.cap())
    local max = Candy.usable(mon.experience or 0, ceiling, size.points, deps.counts()[i])
    if max <= 0 then return noEffect(slot) end
    game.stack:push(Quantity.new(game, {
      max = max,
      line = function(n)
        local to = Jar.levelAt(Mon, growth, Candy.after(mon.experience or 0, ceiling, size.points, n))
        return "How many?", ("Lv%d → Lv%d"):format(mon.level, to)
      end,
      onDone = function(n)
        if n <= 0 then return pickSize(slot, mon) end
        confirm(slot, mon, i, n)
      end,
    }))
  end

  pickSize = function(slot, mon)
    local counts = deps.counts()
    local labels = {}
    for i = 1, #Candy.SIZES do labels[i] = Candy.label(i, counts[i]) end
    local question = TextBox.new(game, Candy.TEXT.which:format(Mon.displayName(mon), mon.level or 1), nil,
      { instant = true, stay = {} })
    game.stack:push(question)
    game.stack:push(ListBox.new(game, {
      labels = labels, start = Candy.first(counts), visible = #labels,
      onDone = function(i)
        if stackTop(game) == question then game.stack:pop() end
        if i == 0 then return end
        if (counts[i] or 0) <= 0 then
          game.stack:push(TextBox.new(game, Candy.TEXT.none, function() pickSize(slot, mon) end))
          return
        end
        howMany(slot, mon, i)
      end,
    }))
  end

  local function chosen(slot, mon)
    if not mon or mon.isEgg or (mon.level or 1) >= (Jar.MAX_LEVEL or 100) then return noEffect(slot) end
    local cap = deps.cap()
    if cap and (mon.level or 1) >= cap then
      return noEffect(slot, deps.capText(Mon.displayName(mon)))
    end
    local kit = deps.kit and deps.kit()
    if kit and deps.JarScreen and (not kit.frameOn or kit.frameOn()) then
      game.stack:push(deps.JarScreen.new(game, {
        kit = kit, Candy = Candy, Mon = Mon, mon = mon, menu = menu, counts = deps.counts,
        ceiling = function(m) return Jar.ceiling(Mon, data, m, deps.cap()) end,
        onUse = function(i, n) use(slot, mon, i, n) end,
      }))
      return
    end
    pickSize(slot, mon)
  end

  Screens.push(game, "Gen2PartyMenu", {
    prompt = "useItem",
    onCancel = function() game.stack:pop() end,
    onChoose = function(slot, mon) chosen(slot, mon) end,
  })
  menu = stackTop(game)
end

Jar.MAX_LEVEL = 100

return Jar
