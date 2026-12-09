-- Gleaming Comforts PR 7 (docs/dev/options-plan.md, wave 2): CATCH RATE and
-- CAN EVOLVE.  The rules on the engine's own Catching and Evolution, then the
-- mod loaded by gen1recomp's loader with the menus' draw steps patched.
-- What is drawn, and where, is the driver's (tests/drivers/menu_marks.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Catching = require("src.battle.gen2.Catching")
local CatchRate = require("mods.gleaming_comforts.src.CatchRate")
local CanEvolve = require("mods.gleaming_comforts.src.CanEvolve")

local MOD = "mods/gleaming_comforts"

-- --------------------------------------------------------------- CATCH RATE

T.eq(CatchRate.text(6.25), "  6", "6.25%: three tiles, right-aligned")
T.eq(CatchRate.text(23.83), " 24", "rounded")
T.eq(CatchRate.text(100), "100", "a sure catch: 100")
T.eq(CatchRate.text(99.7), " 99", "never 100 for a ball that can miss")
T.eq(CatchRate.text(0.39), "  1", "Crystal's lowest rate, 1 in 256: 1, never 0")
T.eq(CatchRate.text(nil), nil, "no preview (another mod hooks catch.rate): nothing")
T.eq(CatchRate.text(0 / 0), nil, "not a number: nothing")

-- The engine's own preview, for a wild Dratini 20 (catch rate 45) at full HP
-- faced by a level 40.
do
  local function chance(ball, extra)
    local opts = { ball = ball, catchRate = 45, maxHp = 50, hp = 50, level = 20, playerLevel = 40 }
    for k, v in pairs(extra or {}) do opts[k] = v end
    return CatchRate.text(Catching.chance(opts))
  end
  T.eq(chance("POKE_BALL"), "  6", "POKE BALL: 16 in 256")
  T.eq(chance("GREAT_BALL"), "  9", "GREAT BALL")
  T.eq(chance("ULTRA_BALL"), " 12", "ULTRA BALL")
  T.eq(chance("LEVEL_BALL"), " 12", "LEVEL BALL at exactly half the level: x2 (Crystal wants strictly below)")
  T.eq(chance("LEVEL_BALL", { level = 19 }), " 23", "LEVEL BALL below half: x4 (60 in 256)")
  T.eq(chance("MASTER_BALL"), "100", "MASTER BALL")
  T.eq(chance("POKE_BALL", { hp = 1 }), " 17", "at 1 HP the chance goes up")
end

-- --------------------------------------------------------------- CAN EVOLVE

local function species(id, evolutions)
  return { id = id, name = id, evolutions = evolutions }
end
local data = {
  pokemon = {
    PIKACHU = species("PIKACHU", { { method = "EVOLVE_ITEM", item = "THUNDERSTONE", into = "RAICHU" } }),
    EEVEE = species("EEVEE", {
      { method = "EVOLVE_ITEM", item = "THUNDERSTONE", into = "JOLTEON" },
      { method = "EVOLVE_ITEM", item = "WATER_STONE", into = "VAPOREON" },
      { method = "EVOLVE_HAPPINESS", time = "MORNDAY", into = "ESPEON" },
      { method = "EVOLVE_HAPPINESS", time = "NITE", into = "UMBREON" },
    }),
    PICHU = species("PICHU", { { method = "EVOLVE_HAPPINESS", into = "PIKACHU" } }),
    BAYLEEF = species("BAYLEEF", { { method = "EVOLVE_LEVEL", level = 32, into = "MEGANIUM" } }),
    KADABRA = species("KADABRA", { { method = "EVOLVE_TRADE", into = "ALAKAZAM" } }),
    TYROGUE = species("TYROGUE",
      { { method = "EVOLVE_STAT", level = 20, comparison = "ATK_GT_DEF", into = "HITMONLEE" } }),
    RAICHU = species("RAICHU", {}),
  },
}
local function mon(sp, level, extra)
  local m = { species = sp, level = level or 20, happiness = 70, stats = { attack = 50, defense = 40 } }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end
local bag = { THUNDERSTONE = 1, POTION = 3 }
T.eq(CanEvolve.now(data, mon("PIKACHU"), bag, "DAY"), "stone", "PIKACHU with a THUNDERSTONE in the bag")
T.eq(CanEvolve.now(data, mon("PIKACHU"), { THUNDERSTONE = 0 }, "DAY"), nil, "a count of 0 is no stone")
T.eq(CanEvolve.now(data, mon("PIKACHU"), {}, "DAY"), nil, "no stone: no mark")
T.eq(CanEvolve.now(data, mon("PIKACHU", 20, { item = "EVERSTONE" }), bag, "DAY"), nil,
  "holding an EVERSTONE: Crystal refuses the stone")
T.eq(CanEvolve.now(data, mon("EEVEE"), { WATER_STONE = 2 }, "DAY"), "stone", "EEVEE with a WATER STONE")
T.eq(CanEvolve.now(data, mon("EEVEE", 20, { happiness = 220 }), {}, "DAY"), "level", "a happy EEVEE by day: Espeon")
T.eq(CanEvolve.now(data, mon("EEVEE", 20, { happiness = 220 }), {}, "NITE"), "level", "and by night: Umbreon")
T.eq(CanEvolve.now(data, mon("PICHU", 10, { happiness = 219 }), {}, "DAY"), nil, "PICHU one short of 220")
T.eq(CanEvolve.now(data, mon("PICHU", 10, { happiness = 220 }), {}, "DAY"), "level", "PICHU at 220")
T.eq(CanEvolve.now(data, mon("BAYLEEF", 31), {}, "DAY"), nil, "BAYLEEF 31: not yet")
T.eq(CanEvolve.now(data, mon("BAYLEEF", 33), {}, "DAY"), "level", "BAYLEEF 33 (evolution cancelled): the next level")
T.eq(CanEvolve.now(data, mon("BAYLEEF", 33, { item = "EVERSTONE" }), {}, "DAY"), nil, "but not with an EVERSTONE")
T.eq(CanEvolve.now(data, mon("KADABRA", 50), bag, "DAY"), nil, "a trade evolution: no mark")
T.eq(CanEvolve.now(data, mon("TYROGUE", 20), {}, "DAY"), "level", "TYROGUE 20 with more Attack: Hitmonlee")
T.eq(CanEvolve.now(data, mon("RAICHU"), bag, "DAY"), nil, "a last stage: no mark")
T.eq(CanEvolve.now(data, mon("PIKACHU", 5, { isEgg = true }), bag, "DAY"), nil, "an Egg: no mark")

-- ------------------------------------------ CAN EVOLVE on Gleaming Party's rows

do
  local MenuMarks = require("mods.gleaming_comforts.src.MenuMarks")
  local menu = { game = { data = data } }
  local function place(m, room) return { mon = m, menu = menu, x = 50, y = 23, room = room } end
  local mark = MenuMarks.partyMark(place(mon("PIKACHU", 10), 30), bag, "DAY")
  T.check(mark and mark.glyph == MenuMarks.EVOLVE and mark.x == 50 and mark.y == 25,
    "a Pokemon that can evolve: the arrow on the row's free place")
  T.eq(MenuMarks.partyMark(place(mon("PIKACHU", 10), 5), bag, "DAY"), nil, "no room after the name: no arrow")
  T.eq(MenuMarks.partyMark(place(mon("RAICHU"), 30), bag, "DAY"), nil, "a last stage: no arrow")
  T.eq(MenuMarks.partyOn(), false, "without Gleaming Party the tile mark is drawn")
  local marks, drawn = {}, {}
  local party = { on = function() return true end, addRowMark = function(fn) marks[#marks + 1] = fn end }
  local enabled = true
  T.check(MenuMarks.useParty(party, function(list) drawn[#drawn + 1] = list end,
    function() return enabled end), "Gleaming Party's place taken")
  T.eq(#marks, 1, "one drawer registered")
  T.check(MenuMarks.partyOn(), "with Gleaming Party on, the tile mark is not drawn")
  local p = place(mon("PIKACHU", 10), 30)
  p.menu = { game = { data = data }, save = { inventory = bag } }
  marks[1](p)
  T.eq(#drawn, 1, "the arrow drawn through gleaming_ui's Draw.list")
  enabled = false
  marks[1](p)
  T.eq(#drawn, 1, "CAN EVOLVE off: no arrow")
  T.eq(MenuMarks.useParty({}, function() end, function() return true end), false, "an old Gleaming Party: nothing")
  local tags = {}
  local menus = { addTag = function(fn) tags[#tags + 1] = fn end }
  local catchOn = true
  T.check(MenuMarks.useBag(menus, function() return catchOn end), "Gleaming Menus' tag taken")
  T.eq(#tags, 1, "one tag registered")
  local pocketId = "ITEM"
  local pack = { pocket = function() return { id = pocketId } end }
  T.eq(tags[1]("POKE_BALL", pack), nil, "not the BALL pocket: no tag")
  pocketId = "BALL"
  T.eq(tags[1]("POKE_BALL", pack), nil, "no wild battle under the pack: no tag")
  catchOn = false
  T.eq(tags[1]("POKE_BALL", pack), nil, "CATCH RATE off: no tag")
  T.eq(MenuMarks.useBag({}, function() return true end), false, "an old Gleaming Menus: nothing")
end

-- ----------------------------------------------------------- the mod loaded

do
  local PackMenu = require("src.ui.gen2.PackMenu")
  local PartyMenu = require("src.ui.gen2.PartyMenu")
  local BattleState = require("src.ui.gen2.BattleState")
  local before = { PackMenu.drawList, PartyMenu.drawPanel, BattleState.openPack }
  local run = T.sdk.loadMods({ MOD }, { data = { pokemon = {}, moves = {} }, generation = 2 })
  local entry = run.mods.gleaming_comforts
  T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
  T.check(PackMenu.drawList ~= before[1] and PartyMenu.drawPanel ~= before[2] and BattleState.openPack ~= before[3],
    "the pack's list, the party list and the battle's PACK are wrapped")
  local exports = run.loader.exports.gleaming_comforts
  T.check(exports.CatchRate ~= nil and exports.CanEvolve ~= nil, "the rules are exported")
end

T.finish("gleaming_comforts menu marks")
