-- Gleaming Dex PR 3 (docs/dev/dex-dexnav-box-plan.md): the facts of the
-- Stats and Bio tabs (src/Facts.lua), their views (src/Entry.lua), their
-- draw lists (src/EntryView.lua) and their keys (src/Screen.lua).
--
-- gleaming_ui's kit is a small fake here (tests/FakeKit.lua).  The real kit,
-- Crystal's data and the real screen are the driver's
-- (tests/drivers/stats.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_dex.tests.FakeKit")
local Facts = require("mods.gleaming_dex.src.Facts")
local Entry = require("mods.gleaming_dex.src.Entry")
local EntryView = require("mods.gleaming_dex.src.EntryView")
local Screen = require("mods.gleaming_dex.src.Screen")
local Patch = require("mods.gleaming_dex.src.Patch")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end
local function count(list, pred)
  local n = 0
  for _, d in ipairs(list) do if pred(d) then n = n + 1 end end
  return n
end
local width = kit.SmallFont.width

-- ------------------------------------------------------------ the facts

local BULBA = { hp = 45, attack = 49, defense = 49, speed = 45, specialAttack = 65, specialDefense = 65 }
local POKEMON = {
  BULBASAUR = { name = "BULBASAUR", dex = 1, types = { "GRASS", "POISON" }, baseStats = BULBA, catchRate = 45,
    baseExp = 64, genderRatio = 31, eggSteps = 20, growthRate = "GROWTH_MEDIUM_SLOW",
    eggGroups = { "EGG_MONSTER", "EGG_PLANT" }, items = {},
    evolutions = { { method = "EVOLVE_LEVEL", level = 16, into = "IVYSAUR" } } },
  IVYSAUR = { name = "IVYSAUR", dex = 2, types = { "GRASS", "POISON" }, baseStats = BULBA,
    evolutions = { { method = "EVOLVE_LEVEL", level = 32, into = "VENUSAUR" } } },
  VENUSAUR = { name = "VENUSAUR", dex = 3, types = { "GRASS", "POISON" }, baseStats = BULBA, evolutions = {} },
  EEVEE = { name = "EEVEE", dex = 133, types = { "NORMAL", "NORMAL" }, baseStats = BULBA, genderRatio = 31,
    evolutions = {
      { method = "EVOLVE_ITEM", item = "THUNDERSTONE", into = "JOLTEON" },
      { method = "EVOLVE_ITEM", item = "WATER_STONE", into = "VAPOREON" },
      { method = "EVOLVE_ITEM", item = "FIRE_STONE", into = "FLAREON" },
      { method = "EVOLVE_HAPPINESS", time = "MORNDAY", into = "ESPEON" },
      { method = "EVOLVE_HAPPINESS", time = "NITE", into = "UMBREON" },
    } },
  JOLTEON = { name = "JOLTEON", dex = 135, evolutions = {} },
  VAPOREON = { name = "VAPOREON", dex = 134, evolutions = {} },
  FLAREON = { name = "FLAREON", dex = 136, evolutions = {} },
  ESPEON = { name = "ESPEON", dex = 196, evolutions = {} },
  UMBREON = { name = "UMBREON", dex = 197, evolutions = {} },
  SNORLAX = { name = "SNORLAX", dex = 143, baseStats = BULBA, genderRatio = 31, eggSteps = 40,
    eggGroups = { "EGG_MONSTER", "EGG_MONSTER" }, items = { "LEFTOVERS", "LEFTOVERS" }, evolutions = {} },
  MEWTWO = { name = "MEWTWO", dex = 150, baseStats = BULBA, genderRatio = 255, eggSteps = 120,
    eggGroups = { "EGG_NONE", "EGG_NONE" }, items = { nil, "BERSERK_GENE" }, evolutions = {} },
  TYROGUE = { name = "TYROGUE", dex = 236, evolutions = {
    { method = "EVOLVE_STAT", level = 20, comparison = "ATK_LT_DEF", into = "HITMONCHAN" },
  } },
  HITMONCHAN = { name = "HITMONCHAN", dex = 107, evolutions = {} },
}
local ITEMS = { THUNDERSTONE = "Thunderstone", WATER_STONE = "Water Stone", FIRE_STONE = "Fire Stone",
  LEFTOVERS = "Leftovers", BERSERK_GENE = "Berserk Gene", METAL_COAT = "Metal Coat" }
local function itemName(id) return ITEMS[id] or id end

do
  local rows, total = Facts.stats(POKEMON.BULBASAUR)
  T.eq(#rows .. "/" .. total, "6/318", "six stats, total 318")
  T.eq(rows[4].name .. " " .. rows[4].value, "Sp.Atk 65", "the summary's order: Sp.Atk fourth")
  T.eq(rows[6].key, "speed", "Speed last")
  T.eq(Facts.growth("GROWTH_MEDIUM_SLOW"), "Medium Slow", "growth by name")
  T.eq(Facts.growth(nil), "---", "no growth")
  T.eq(Facts.eggGroups({ "EGG_MONSTER", "EGG_PLANT" }), "Monster, Grass", "the egg groups' names")
  T.eq(Facts.eggGroups({ "EGG_GROUND", "EGG_GROUND" }), "Field", "one group once")
  T.eq(Facts.hatch(POKEMON.BULBASAUR), 5120, "20 cycles: 5120 steps")
  T.eq(Facts.hatch(POKEMON.MEWTWO), nil, "Undiscovered: no egg")
  T.eq(Facts.femaleShare(0), 0, "0: all male")
  T.eq(Facts.femaleShare(31), 0.125, "31: 12.5% female")
  T.eq(Facts.femaleShare(127), 0.5, "127: half")
  T.eq(Facts.femaleShare(191), 0.75, "191: 75% female")
  T.eq(Facts.femaleShare(254), 1, "254: all female")
  T.eq(Facts.femaleShare(255), nil, "255: genderless")
  T.eq(Facts.percent(0.875) .. " " .. Facts.percent(0.5), "87.5% 50%", "percentages")
end

do
  T.eq(Facts.how({ method = "EVOLVE_LEVEL", level = 16 }), "Lv16", "by level")
  T.eq(Facts.how({ method = "EVOLVE_ITEM", item = "FIRE_STONE" }, itemName), "Fire Stone", "by item")
  T.eq(Facts.how({ method = "EVOLVE_TRADE" }), "Trade", "by trade")
  local on = true
  Facts.tradeLevel = function() return on and 37 or nil end
  T.eq(Facts.how({ method = "EVOLVE_TRADE" }), "Lv37", "TRADE EVOS on: the level")
  T.eq(Facts.how({ method = "EVOLVE_TRADE", item = "METAL_COAT" }, itemName), "Metal Coat",
    "TRADE EVOS on: the item, like a stone")
  on = false
  T.eq(Facts.how({ method = "EVOLVE_TRADE" }), "Trade", "TRADE EVOS off: by trade")
  Facts.tradeLevel = nil
  T.eq(Facts.how({ method = "EVOLVE_TRADE", item = "METAL_COAT" }, itemName), "Trade, Metal Coat",
    "by trade with an item")
  T.eq(Facts.how({ method = "EVOLVE_HAPPINESS", time = "ANYTIME" }), "Happiness", "by happiness")
  T.eq(Facts.how({ method = "EVOLVE_HAPPINESS", time = "NITE" }), "Happiness, night", "by happiness at night")
  T.eq(Facts.how({ method = "EVOLVE_STAT", level = 20, comparison = "ATK_GT_DEF" }), "Lv20, more Atk",
    "by stats")
end

do
  local function seen(sp) return sp ~= "VENUSAUR" and sp ~= "JOLTEON" end
  local line = Facts.line(POKEMON, "IVYSAUR", seen, itemName)
  T.check(line.stages ~= nil and #line.stages == 3, "Bulbasaur's line: three stages")
  T.eq(line.stages[1].species .. "/" .. tostring(line.stages[2].current), "BULBASAUR/true",
    "from the first, the one open marked")
  T.eq(tostring(line.stages[1].how) .. "/" .. line.stages[2].how .. "/" .. line.stages[3].how, "nil/Lv16/Lv32",
    "what evolves each stage")
  T.eq(line.stages[3].seen, false, "a stage not seen")
  local eevee = Facts.line(POKEMON, "UMBREON", seen, itemName)
  T.check(eevee.links ~= nil and #eevee.links == 5, "Eevee: five links")
  T.eq(eevee.links[1].how .. "/" .. tostring(eevee.links[1].intoSeen), "Thunderstone/false",
    "a link to one not seen")
  T.eq(count(eevee.links, function(l) return l.current end), 1, "only the link to the one open marked")
  T.eq(eevee.links[5].into .. "/" .. eevee.links[5].how, "UMBREON/Happiness, night", "the last link")
  local alone = Facts.line(POKEMON, "SNORLAX", seen, itemName)
  T.eq(#alone.stages, 1, "Snorlax: a line of one")
  T.eq(Facts.root(POKEMON, "VENUSAUR"), "BULBASAUR", "the root of the line")
  T.eq(Facts.line(POKEMON, "HITMONCHAN", nil, itemName).stages[2].how, "Lv20, more Def", "Tyrogue's line")
  local same = Facts.wildItems(POKEMON.SNORLAX, itemName)
  T.eq(#same .. " " .. same[1].name .. " " .. same[1].odds, "1 Leftovers 25%", "the same item twice: 25%")
  local rare = Facts.wildItems(POKEMON.MEWTWO, itemName)
  T.eq(#rare .. " " .. rare[1].name .. " " .. rare[1].odds, "1 Berserk Gene 2%", "only the rare slot: 2%")
  T.eq(#Facts.wildItems(POKEMON.BULBASAUR, itemName), 0, "no items")
end

-- ------------------------------------------------------------ the views

local DEX = { newOrder = {}, entries = {} }
local ORDER = { "BULBASAUR", "IVYSAUR", "VENUSAUR", "EEVEE", "SNORLAX", "MEWTWO" }
for i, s in ipairs(ORDER) do
  DEX.entries[s] = { dex = POKEMON[s].dex, kind = "SEED", height = 204, weight = 150, text = "Text." }
  DEX.newOrder[i] = s
end
local SEEN = { BULBASAUR = true, IVYSAUR = true, EEVEE = true, SNORLAX = true, MEWTWO = true }
local CAUGHT = { BULBASAUR = true, EEVEE = true, SNORLAX = true, MEWTWO = true }

local function menuOf(index, view, extra)
  local rows = {}
  for _, s in ipairs(ORDER) do rows[#rows + 1] = { species = s, seen = SEEN[s] == true, caught = CAUGHT[s] == true } end
  local m = { dex = DEX, pokemon = POKEMON, rows = rows, index = index, scroll = 0, view = view or "gleaming_stats",
    save = { pokedex = { seen = SEEN, caught = CAUGHT } }, mode = function() return "OLD" end }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end
local ABILITIES = {
  BULBASAUR = { { name = "Overgrow", text = "Grass moves up; low HP." }, { name = "Chlorophyll", hidden = true,
    text = "Speed doubles in sun." } },
}
local function opts(extra)
  local o = { width = width, textW = 148, itemName = itemName,
    seen = function(sp) return SEEN[sp] == true end,
    nests = function() return {} end }
  for k, v in pairs(extra or {}) do o[k] = v end
  return o
end

do
  local v = Entry.view(menuOf(1), opts())
  T.eq(v.page .. "/" .. v.total .. "/" .. #v.stats, "stats/318/6", "Stats: the six and the total")
  T.eq(v.evs, nil, "without Gleaming EVs: no EVs")
  T.eq(v.abilities, nil, "without Gleaming Abilities: no abilities")
  local both = Entry.view(menuOf(1, "gleaming_stats", { gleamingAbility = 1 }), opts({
    evYield = function() return { specialAttack = 1 } end,
    abilities = function(sp) return ABILITIES[sp] end,
  }))
  T.eq(both.evs.specialAttack, 1, "Gleaming EVs' yield")
  T.eq(both.ability .. "/" .. both.abilityLines[1], "2/Speed doubles in sun.", "A picked the second ability")
  local first = Entry.view(menuOf(1, "gleaming_stats", { gleamingAbility = 2 }), opts({
    abilities = function(sp) return ABILITIES[sp] end }))
  T.eq(first.ability, 1, "A goes round the abilities")
  T.eq(Entry.view(menuOf(1, "gleaming_stats"), opts({ abilities = function(sp) return ABILITIES[sp] end }))
    .abilityLines[1], "Grass moves up, low HP.", "no semicolon in the small font")
  local seenOnly = Entry.view(menuOf(2), opts())
  T.eq(seenOnly.stats, nil, "only seen: no stats")
  T.eq(tostring(seenOnly.locked.stats) .. "/" .. tostring(seenOnly.locked.bio), "true/true",
    "only seen: Stats and Bio locked")
end

do
  local v = Entry.view(menuOf(1, "gleaming_bio"), opts())
  T.eq(v.page .. "/" .. v.catchRate .. "/" .. v.baseExp, "bio/45/64", "Bio: catch rate, base exp")
  T.eq(v.growth .. "/" .. v.eggGroups .. "/" .. v.hatch, "Medium Slow/Monster, Grass/5120", "growth, eggs, hatch")
  T.eq(v.female .. "/" .. v.maleText, "0.125/87.5% \226\153\130", "the gender")
  T.eq(#v.evolution.stages .. "/" .. v.evolution.stages[2].name, "3/Ivysaur", "the line's names")
  local eevee = Entry.view(menuOf(4, "gleaming_bio"), opts())
  T.eq(#eevee.evolution.shown .. "/" .. eevee.evoPages .. "/" .. eevee.evoPage, "4/2/0", "Eevee: four of five")
  T.eq(eevee.evolution.shown[1].fromName .. "/" .. tostring(eevee.evolution.shown[1].intoName), "Eevee/nil",
    "a name not seen is hidden")
  local next = Entry.view(menuOf(4, "gleaming_bio", { gleamingEvoPage = 1 }), opts())
  T.eq(#next.evolution.shown .. "/" .. next.evolution.shown[1].into, "1/UMBREON", "A: the fifth")
  local mew = Entry.view(menuOf(6, "gleaming_bio"), opts())
  T.eq(tostring(mew.female) .. "/" .. tostring(mew.hatch), "nil/nil", "Mewtwo: genderless, no egg")
end

-- ------------------------------------------------------------ the draw lists

local function onScreen(list)
  return find(list, function(d)
    return d.x and (d.x < 0 or d.x >= EntryView.W or d.y < 0 or d.y >= EntryView.H)
  end) == nil
end

do
  local list = EntryView.stats(kit, Entry.view(menuOf(1, "gleaming_stats"), opts({
    evYield = function() return { specialAttack = 1 } end,
    abilities = function(sp) return ABILITIES[sp] end })))
  local tabs = {}
  for _, d in ipairs(list) do if d.tab then tabs[#tabs + 1] = d.tab .. (d.open and "*" or "") end end
  T.eq(table.concat(tabs, ","), "Info,Stats*,Bio,Moves,Area", "Stats open")
  T.check(find(list, function(d) return d.small == "Total 318" end) ~= nil, "the total")
  T.check(find(list, function(d) return d.small == "Sp.Atk" end) ~= nil, "a stat's name")
  T.check(find(list, function(d) return d.small == "+1" end) ~= nil, "the EV it gives")
  T.check(find(list, function(d) return d.small == "Overgrow" end) ~= nil, "the first ability's pill")
  T.check(find(list, function(d) return d.small == EntryView.LABELS.hidden end) ~= nil, "the Hidden tag")
  T.check(find(list, function(d) return d.small == EntryView.LABELS.nextAbility end) ~= nil, "A Next ability")
  T.check(find(list, function(d) return d.small == EntryView.LABELS.evGives end) ~= nil, "the EVs' legend")
  T.check(onScreen(list), "Stats: nothing off the screen")
  local plain = EntryView.stats(kit, Entry.view(menuOf(1, "gleaming_stats"), opts()))
  T.eq(find(plain, function(d) return d.small == EntryView.LABELS.evGives end), nil, "no EVs: no legend")
  T.eq(find(plain, function(d) return d.small == EntryView.LABELS.nextAbility end), nil, "no abilities: no A")
  T.eq(EntryView.statColour(kit, 80), kit.Palette.COL.green, "80: green")
  T.eq(EntryView.statColour(kit, 59), EntryView.ORANGE, "59: orange")
end

do
  local list = EntryView.bio(kit, Entry.view(menuOf(1, "gleaming_bio"), opts()))
  T.check(find(list, function(d) return d.small == "5120 steps" end) ~= nil, "the hatch")
  T.check(find(list, function(d) return d.small == "Monster, Grass" end) ~= nil, "the egg groups")
  T.check(find(list, function(d) return d.rect == kit.Palette.COL.male end) ~= nil, "the gender bar")
  T.eq(count(list, function(d) return d.call == "icon" end), 3, "the bar's icon and two stages seen")
  T.check(find(list, function(d) return d.small == "Lv16" end) ~= nil, "what evolves it")
  T.check(onScreen(list), "Bio: nothing off the screen")
  local eevee = EntryView.bio(kit, Entry.view(menuOf(4, "gleaming_bio"), opts()))
  T.check(find(eevee, function(d) return d.small == EntryView.LABELS.more end) ~= nil, "Eevee: A More")
  T.check(find(eevee, function(d) return d.small == "Water Stone" end) ~= nil, "a link's condition")
  local snorlax = EntryView.bio(kit, Entry.view(menuOf(5, "gleaming_bio"), opts()))
  T.check(find(snorlax, function(d) return d.small == EntryView.LABELS.noEvolution end) ~= nil, "Does not evolve.")
  T.check(find(snorlax, function(d) return d.small == "Leftovers 25%" end) ~= nil, "the wild item")
  local mew = EntryView.bio(kit, Entry.view(menuOf(6, "gleaming_bio"), opts()))
  T.check(find(mew, function(d) return d.small == EntryView.LABELS.genderless end) ~= nil, "Unknown gender")
  local info = EntryView.info(kit, Entry.view(menuOf(2, "entry"), opts()))
  T.eq(count(info, function(d) return d.rect == EntryView.DIM_TAB end), 3, "only seen: three dim tabs")
end

-- ------------------------------------------------------------ the keys

do
  local pressed = {}
  local input = { wasPressed = function(_, b) return pressed[b] == true end }
  local m = menuOf(1, "entry", { game = { input = input, save = {} }, ensureVisible = function() end,
    playCry = function() end })
  local function press(b)
    pressed = { [b] = true }
    Screen.update(m)
    pressed = {}
  end
  press("right")
  T.eq(m.view, "gleaming_stats", "right: Stats")
  press("a")
  T.eq(m.gleamingAbility, 1, "A on Stats: the next ability")
  press("right")
  T.eq(m.view, "gleaming_bio", "right: Bio")
  press("a")
  T.eq(m.gleamingEvoPage, 1, "A on Bio: the next links")
  press("down")
  T.eq(m.index .. "/" .. m.view, "2/entry", "down: Ivysaur, only seen: back to Info")
  T.eq(m.gleamingEvoPage, 0, "a new species starts on the first links")
  press("down")
  T.eq(m.index, 4, "down skips the one not seen")
  press("up")
  T.eq(m.index, 2, "up")
  m.index = 1
  press("up")
  T.eq(m.index, 1, "up on the first stays")
  m.index = 2
  press("right")
  T.eq(m.view, "area", "only seen: right skips Stats and Bio")
end

-- ------------------------------------------------------------ the dispatch

do
  local PokedexMenu = setmetatable({}, { __index = require("src.ui.gen2.PokedexMenu") })
  local engineView
  PokedexMenu.drawPanel = function(self) engineView = self.view end
  PokedexMenu.update = function(self) engineView = self.view end
  local saved = { Screen.drawStats, Screen.drawBio }
  local drew = {}
  Screen.drawStats = function() drew[#drew + 1] = "stats" end
  Screen.drawBio = function() drew[#drew + 1] = "bio" end
  local on = true
  Screen.install(Patch, PokedexMenu, kit, function() return on end)
  local m = setmetatable({ view = "gleaming_stats" }, { __index = PokedexMenu })
  m:drawPanel()
  m.view = "gleaming_bio"
  m:drawPanel()
  T.eq(table.concat(drew, ","), "stats,bio", "Stats and Bio are the mod's")
  on = false
  m:drawPanel()
  T.eq(engineView .. "/" .. m.view, "entry/entry", "CRYSTAL on Bio: the engine's entry")
  m.view = "gleaming_stats"
  m:update()
  T.eq(engineView, "entry", "CRYSTAL: the engine never sees Stats")
  Screen.drawStats, Screen.drawBio = saved[1], saved[2]
end

-- Gleaming Unlocks: without the EVO CHIP every condition reads ???.
do
  local o = opts()
  o.has = function(id) return id ~= "EVO_CHIP" end
  local eevee = Entry.view(menuOf(4, "gleaming_bio"), o)
  local all = true
  for _, link in ipairs(eevee.evolution.links) do all = all and link.how == Entry.UNKNOWN end
  T.check(all, "no EVO CHIP: Eevee's conditions read ???")
  o.has = function() return true end
  T.check(Entry.view(menuOf(4, "gleaming_bio"), o).evolution.links[1].how ~= Entry.UNKNOWN,
    "with the EVO CHIP: the conditions")
end

T.finish("gleaming_dex stats")
