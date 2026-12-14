-- Gleaming Moments PR 8 (docs/dev/screens-rest-plan.md): the stage's
-- pieces, the evolution's and the hatching's cards and their views, and the
-- wraps' order of phases over stand-ins for the engine's screens (the card
-- before "done", none for a stopped evolution or with MOMENTS CRYSTAL).
--
-- The real screens are the drivers' (tests/drivers/*.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_moments.tests.FakeKit")
local Stage = require("mods.gleaming_moments.src.Stage")
local Evolution = require("mods.gleaming_moments.src.Evolution")
local Hatch = require("mods.gleaming_moments.src.Hatch")
local Patch = require("mods.gleaming_moments.src.Patch")

local function find(list, key, value)
  for _, d in ipairs(list) do if d[key] == value then return d end end
  return nil
end
local function count(list, key)
  local n = 0
  for _, d in ipairs(list) do if d[key] ~= nil then n = n + 1 end end
  return n
end

-- ------------------------------------------------------------ the stage

do
  T.eq(Stage.mixed("DOUBLE-EDGE"), "Double-Edge", "mixed case after a hyphen")
  T.eq(Stage.mixed("MR.MIME"), "Mr.Mime", "mixed case after a dot")
  T.eq(Stage.mixed("ROUTE 34"), "Route 34", "mixed case after a space")
  T.eq(Stage.mixed("Bayleef"), "Bayleef", "a name in mixed case is kept")
  T.eq(Stage.ivLine(nil), nil, "no IVs: no line")
  T.eq(Stage.ivLine({ hp = 31, attack = 12, defense = 5, speed = 22, specialAttack = 30, specialDefense = 18 }),
    "IVs 31 12 5 30 18 22", "the IVs in the summary's order")
  local t = Stage.tint({ 144, 96, 216 }, 5)
  T.check(t[1] > 144 and t[1] < 255, "the tint is lighter than the colour")
  local b = Stage.backdrop(kit, "evolve", "B Stop")
  T.eq(b[#b].bar, "Evolution", "the bar is drawn over the stage")
  T.eq(b[#b].note, "B Stop", "with its note")
  T.eq(count(b, "call"), 2, "the spotlight and the shadow")
  local card = {}
  Stage.card(kit, card, "egg")
  T.check(find(card, "bar", "Egg") ~= nil, "the card's bar")
  T.check(find(card, "call", "pic") ~= nil, "the card's picture")
  T.check(find(card, "small", Stage.NEXT) ~= nil, "A Next")
  local types = {}
  local x = Stage.types(kit, types, { "GRASS", "POISON" }, 68, 50, 156)
  T.eq(#types, 2, "two type pills")
  T.check(x <= 156, "the pills fit")
end

-- ------------------------------------------------------------ evolution

do
  T.check(Evolution.stopHint("flash", false), "B Stop while flashing")
  T.check(not Evolution.stopHint("flash", true), "no B Stop on a stone's")
  T.check(not Evolution.stopHint("congrats", false), "no B Stop once it evolved")
  local rows = Evolution.statRows({ hp = 45, attack = 49, speed = 45 }, { hp = 60, attack = 62, speed = 40 })
  T.eq(#rows, 6, "six rows")
  T.eq(rows[1].value .. " " .. rows[1].gain, "60 15", "HP gained 15")
  T.eq(Evolution.gainText(rows[6].gain), "-5", "a stat that went down")
  T.eq(Evolution.gainText(0), "+0", "+0")

  local anim = {
    data = {
      pokemon = { BAYLEEF = { name = "BAYLEEF", types = { "GRASS", "GRASS" } } },
      moves = { RAZOR_LEAF = { name = "RAZOR LEAF" } },
    },
    newName = "BAYLEEF",
    evolved = { species = "BAYLEEF", level = 16, maxHp = 50, stats = { attack = 40, defense = 50 } },
    gleamingBefore = { hp = 41, attack = 30, defense = 38 },
    learned = { "RAZOR_LEAF" },
  }
  local view = Evolution.view(anim, {})
  T.eq(view.name, "Bayleef", "the new name in mixed case")
  T.eq(#view.types, 1, "a single type once")
  T.eq(view.stats[1].gain, 9, "HP from maxHp")
  T.eq(view.learned[1], "Razor Leaf", "the move learned")
  T.eq(view.ability, nil, "no ability without Gleaming Abilities")
  local list = Evolution.card(kit, view)
  T.check(find(list, "text", "Bayleef") ~= nil, "the name in the game's font")
  T.check(find(list, "call", "mini") ~= nil, "the old icon")
  T.check(find(list, "small", "evolved!") ~= nil, "evolved!")
  T.check(find(list, "small", "Lv16") ~= nil, "the level")
  T.check(find(list, "small", "Learned Razor Leaf") ~= nil, "the moves learned")
  T.check(find(list, "small", "Sp.Atk") ~= nil, "the stats")
  T.eq(count(list, "pill"), 1, "one type pill")

  local full = Evolution.view(anim, {
    ability = function() return "Overgrow" end,
    nature = function() return { name = "Adamant", up = "attack", down = "specialAttack" } end,
    ivs = function() return { hp = 31, attack = 31 } end,
  })
  local l2 = Evolution.card(kit, full)
  T.check(find(l2, "small", "Overgrow") ~= nil, "the ability with Gleaming Abilities")
  T.check(find(l2, "small", "Adamant nature") ~= nil, "the nature with Gleaming Natures")
  T.eq(find(l2, "small", "Attack").colour, kit.Palette.COL.red, "the raised stat red")
  T.eq(find(l2, "small", "Sp.Atk").colour, kit.Palette.COL.blue, "the lowered stat blue")
  T.check(find(l2, "small", "IVs 31 31 0 0 0 0") ~= nil, "the IVs with Gleaming IVs")
  for _, d in ipairs(l2) do
    if d.small and d.y then T.check(d.y + 7 <= 144, "every line on the screen: " .. d.small) end
  end
end

-- ------------------------------------------------------------ hatching

do
  T.eq(Hatch.eggMoveCount({ "A", "B", "C" }, { "C", "A", "Z" }), 2, "two egg moves")
  T.eq(Hatch.eggMoveCount({ "A" }, nil), 0, "no egg list")
  local data = {
    pokemon = { TOGEPI = { name = "TOGEPI", types = { "NORMAL", "NORMAL" }, eggMoves = { "PRESENT", "MIRROR_MOVE" } } },
    moves = { GROWL = { name = "GROWL" }, CHARM = { name = "CHARM" }, PRESENT = { name = "PRESENT" } },
  }
  local mon = { species = "TOGEPI", level = 5, gender = "female", shiny = true,
    moves = { { id = "GROWL" }, { id = "CHARM" }, { id = "PRESENT" } } }
  local view = Hatch.view(mon, data, { place = function() return "Route 34" end })
  T.eq(view.name, "Togepi", "the species' name")
  T.eq(#view.moves, 3, "its three moves")
  T.eq(view.eggMoves, 1, "one of them an egg move")
  T.eq(view.place, "Route 34", "where it hatched")
  local list = Hatch.card(kit, view)
  T.check(find(list, "small", "Hatched at Route 34") ~= nil, "Hatched at")
  T.check(find(list, "small", "F") ~= nil, "the gender's mark")
  T.check(find(list, "glyph", Hatch.STAR) ~= nil, "the shiny star")
  T.check(find(list, "small", "Egg moves: 1") ~= nil, "the egg moves' count")
  T.check(find(list, "small", "Present") ~= nil, "its moves")
  T.eq(find(list, "small", "Moves").y, 91, "no nature: the moves come up")

  local plain = Hatch.view({ species = "TOGEPI", level = 5, moves = { { id = "GROWL" } } }, data, {
    nature = function() return { name = "Bold", up = "defense", down = "attack" } end,
    ivs = function() return { hp = 1 } end,
  })
  local l2 = Hatch.card(kit, plain)
  T.check(find(l2, "small", "Hatched from an Egg") ~= nil, "no caught data: from an Egg")
  T.check(find(l2, "small", "Bold nature") ~= nil, "the nature")
  T.check(find(l2, "small", "+Def") ~= nil and find(l2, "small", "-Atk") ~= nil, "what it raises and lowers")
  T.eq(find(l2, "small", "Moves").y, 99, "under the nature")
  T.check(find(l2, "small", "IVs 1 0 0 0 0 0") ~= nil, "the IVs")
  T.eq(find(l2, "glyph", Hatch.STAR), nil, "no star when not shiny")
  T.eq(find(l2, "small", "Egg moves: 0"), nil, "no egg moves: no line")
end

-- ------------------------------------------------------------ the wraps

-- A stand-in for the engine's EvolutionAnim: setPhase("done") calls onDone.
local function fakeEvolution()
  local E = {}
  E.__index = E
  function E:commit() self.evolved = { species = "BAYLEEF", level = 16, maxHp = 50, stats = {} } end
  function E:setPhase(phase)
    self.phase = phase
    if phase == "done" then self.doneCount = (self.doneCount or 0) + 1 end
  end
  function E:update() self.updated = (self.updated or 0) + 1 end
  function E:drawPanel() self.crystal = (self.crystal or 0) + 1 end
  return E
end

do
  local moments = "gleaming"
  local input = { pressed = {} }
  function input:wasPressed(b) return self.pressed[b] == true end
  local E = fakeEvolution()
  Evolution.install({ Patch = Patch, EvolutionAnim = E, Chrome = {}, kit = kit, paint = {},
    on = function() return moments ~= "crystal" end, extras = {} })
  local function new()
    return setmetatable({ game = { input = input }, data = {}, newName = "BAYLEEF",
      mon = { species = "CHIKORITA", maxHp = 41, stats = {} } }, E)
  end

  local a = new()
  a:commit()
  T.eq(a.gleamingBefore.hp, 41, "the stats before are kept")
  a:setPhase("done")
  T.eq(a.phase, "gleamingCard", "the card before done")
  T.eq(a.doneCount, nil, "done waits")
  a:update()
  T.eq(a.updated, nil, "the engine's update waits under the card")
  input.pressed.a = true
  a:update()
  input.pressed.a = nil
  T.eq(a.doneCount, 1, "A closes the card: done")

  local b = new()
  b:commit()
  b.canceled = true
  b:setPhase("done")
  T.eq(b.doneCount, 1, "a stopped evolution: no card")

  moments = "crystal"
  local c = new()
  c:commit()
  c:setPhase("done")
  T.eq(c.doneCount, 1, "MOMENTS CRYSTAL: no card")
  c:drawPanel()
  T.eq(c.crystal, 1, "MOMENTS CRYSTAL: Crystal's screen")
  T.check(not Patch.wrap(E, "update", Evolution.TAG, function() end), "the wraps go on once")
end

do
  local input = { pressed = {} }
  function input:wasPressed(b) return self.pressed[b] == true end
  local H = {}
  H.__index = H
  function H:finish()
    self.done = true
    self.finished = (self.finished or 0) + 1
  end
  function H:update() self.updated = (self.updated or 0) + 1 end
  function H.drawPanel() end
  Hatch.install({ Patch = Patch, EggHatchAnim = H, Chrome = {}, kit = kit, paint = {},
    on = function() return true end, extras = {} })
  local h = setmetatable({ game = { input = input }, data = {}, mon = { species = "TOGEPI", moves = {} } }, H)
  h:finish()
  T.check(h.gleamingCard ~= nil and h.finished == nil, "the card before the engine's finish")
  h:update()
  T.eq(h.updated, nil, "the engine waits under the card")
  input.pressed.b = true
  h:update()
  T.eq(h.finished, 1, "B closes it: the engine's finish, once")
end

T.finish("gleaming_moments")
