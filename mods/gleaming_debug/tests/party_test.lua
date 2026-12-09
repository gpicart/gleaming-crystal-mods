-- The party and the bag (plan, PR 2) on the engine's own Mon and Bag, with a
-- small hand-made dataset (no ROM data): the edits, the lists, and the pages
-- as the menu opens them.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. package.path
local Mon = require("src.battle.gen2.Mon")
local Bag = require("src.inventory.Bag")
local Names = require("mods.gleaming_debug.src.Names")
local Party = require("mods.gleaming_debug.src.Party")
local Items = require("mods.gleaming_debug.src.Items")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end

local function stats(n) return { hp = n, attack = n, defense = n, speed = n, specialAttack = n, specialDefense = n } end
local data = {
  pokemon = {
    growthRates = { GROWTH_MEDIUM_FAST = { numerator = 1, denominator = 1 } },
    CYNDAQUIL = { name = "CYNDAQUIL", dex = 155, baseStats = stats(50), growthRate = "GROWTH_MEDIUM_FAST",
      types = { "FIRE", "FIRE" }, genderRatio = 31,
      levelMoves = { { level = 1, move = "TACKLE" }, { level = 1, move = "LEER" }, { level = 6, move = "SMOKESCREEN" },
        { level = 12, move = "EMBER" }, { level = 19, move = "QUICK_ATTACK" } },
      tmhm = { "CURSE", "TACKLE" }, eggMoves = { "THRASH" } },
    MR__MIME = { name = "MR.MIME", dex = 122, baseStats = stats(60), growthRate = "GROWTH_MEDIUM_FAST",
      types = { "PSYCHIC_TYPE", "PSYCHIC_TYPE" }, genderRatio = 127,
      levelMoves = { { level = 1, move = "BARRIER" } } },
  },
  moves = {
    TACKLE = { name = "TACKLE", pp = 35, power = 35, type = "NORMAL" },
    LEER = { name = "LEER", pp = 30, power = 0, type = "NORMAL" },
    SMOKESCREEN = { name = "SMOKESCREEN", pp = 20, power = 0, type = "NORMAL" },
    EMBER = { name = "EMBER", pp = 25, power = 40, type = "FIRE" },
    QUICK_ATTACK = { name = "QUICK ATTACK", pp = 30, power = 40, type = "NORMAL" },
    CURSE = { name = "CURSE", pp = 10, power = 0, type = "CURSE_T" },
    THRASH = { name = "THRASH", pp = 20, power = 90, type = "NORMAL" },
    BARRIER = { name = "BARRIER", pp = 30, power = 0, type = "PSYCHIC_TYPE" },
    WAVE_CRASH = { name = "WAVE CRASH", pp = 10, power = 120, type = "WATER" },
    STRUGGLE = { name = "STRUGGLE", pp = 1, power = 50, type = "NORMAL" },
  },
  items = {
    POTION = { name = "POTION", pocket = "ITEM", heldEffect = "HELD_NONE" },
    LEFTOVERS = { name = "LEFTOVERS", pocket = "ITEM", heldEffect = "HELD_LEFTOVERS" },
    POKE_BALL = { name = "POK\xc3\xa9 BALL", pocket = "BALL", heldEffect = "HELD_NONE" },
    BICYCLE = { name = "BICYCLE", pocket = "KEY_ITEM", heldEffect = "HELD_NONE" },
    TM_CURSE = { name = "TM03", tmLabel = "TM03", teaches = "CURSE", pocket = "TM_HM" },
    TM_EMBER = { name = "TM51", tmLabel = "TM51", teaches = "EMBER", pocket = "TM_HM" },
    HM_CUT = { name = "HM01", tmLabel = "HM01", teaches = "TACKLE", pocket = "TM_HM" },
    ITEM_5A = { name = "TERU-SAMA", pocket = "ITEM" },
  },
}

-- Names.
check(Names.species(data, "MR__MIME") == "Mr.Mime", "species names in mixed case")
check(Names.item(data, "TM_CURSE") == "TM03 Curse", "a TM shows its move (%s)", Names.item(data, "TM_CURSE"))
check(Names.item(data, nil) == "None", "no item")

-- Lists.
local species = Party.speciesRows(data.pokemon, Names)
check(#species == 2 and species[1].species == "MR__MIME", "species by Pokedex number, growth rates left out")
local pool = Party.movePool(data.pokemon.CYNDAQUIL, data.moves, Names)
check(#pool == 7, "level-up, TM and egg moves, once each (%d)", #pool)
local all = Party.allMoves(data.moves, Names)
local hasNew, hasStruggle = false, false
for _, id in ipairs(all) do
  if id == "WAVE_CRASH" then hasNew = true end
  if id == "STRUGGLE" then hasStruggle = true end
end
check(hasNew and not hasStruggle, "All: every move, another mod's too, not Struggle")
local tms = Items.ids(data.items, "TM_HM", Names)
check(table.concat(tms, ",") == "TM_CURSE,TM_EMBER,HM_CUT", "TMs by number, HMs last (%s)", table.concat(tms, ","))
check(#Items.ids(data.items, "ITEM", Names) == 2, "the ROM's unused slots are left out")
check(#Items.ids(data.items, "held", Names) == 1, "Held: the items with a held effect")

-- A party.
local save = { party = {}, player = { name = "GOLD", id = 1234, money = 3000 }, inventory = {} }
local mon = Party.add(save, "CYNDAQUIL", 5, data, Mon)
check(mon and #save.party == 1 and mon.ot == "GOLD", "Add: the player is its trainer")
check(#mon.moves == 2 and mon.moves[1].id == "TACKLE", "a new Pokemon knows its level-up moves")
Party.setLevel(mon, 20, data, Mon)
check(mon.level == 20 and mon.experience == 8000 and mon.hp == mon.maxHp, "Level 20: experience and stats follow")
check(#mon.moves == 2, "the moves stay on a level change")
Party.resetMoves(mon, data, Mon)
check(#mon.moves == 4 and mon.moves[4].id == "QUICK_ATTACK", "Level-up moves: the four at Lv 20")
check(Party.setMove(mon, 1, "WAVE_CRASH", data.moves) and mon.moves[1].pp == 10, "a slot takes any move")
check(not Party.setMove(mon, 2, "WAVE_CRASH", data.moves), "not a move it knows in another slot")
check(Party.setMove(mon, 1, nil, data.moves) and #mon.moves == 3 and mon.moves[1].id == "SMOKESCREEN",
  "Remove: the ones under move up")
Party.setMove(mon, 1, nil, data.moves) Party.setMove(mon, 1, nil, data.moves)
check(not Party.setMove(mon, 1, nil, data.moves), "the last move stays")
check(Party.setMove(mon, 2, "EMBER", data.moves) and #mon.moves == 2, "the slot after the last adds one")
Party.setSpecies(mon, "MR__MIME", data, Mon)
check(mon.species == "MR__MIME" and mon.name == "MR.MIME" and mon.level == 20, "Species: the level stays")
check(#mon.moves == 1 and mon.moves[1].id == "BARRIER", "the new species' moves")
local before = mon.stats.attack
Party.setDv(mon, "attack", 15, data, Mon)
Party.setDv(mon, "defense", 15, data, Mon)
check(mon.dvs.attack == 15 and mon.stats.attack >= before, "a DV changes the stat")
check(mon.dvs.hp == Mon.hpDV(mon.dvs), "the HP DV follows the other four")
Party.setShiny(mon, true, data, Mon)
check(mon.shiny == true and Mon.vanillaShiny(mon.dvs), "Shiny on: shiny DVs")
Party.setShiny(mon, false, data, Mon)
check(mon.shiny == false and not Mon.vanillaShiny(mon.dvs), "Shiny off")
Party.setStatExp(mon, "speed", 70000, data, Mon)
check(mon.statExp.speed == 65535, "stat exp stops at 65535")
Party.add(save, "CYNDAQUIL", 5, data, Mon)
Party.first(save, 2)
check(save.party[1].species == "CYNDAQUIL", "Move to first")
check(Party.remove(save, 2) and #save.party == 1, "Remove")
check(not Party.remove(save, 1), "the last Pokemon stays")
for _ = 1, 5 do Party.add(save, "CYNDAQUIL", 5, data, Mon) end
local none, why = Party.add(save, "CYNDAQUIL", 5, data, Mon)
check(none == nil and why, "a full party takes no more")

-- The bag, money, badges.
check(Items.setCount(save, "POTION", 5, data, Bag) and Items.count(save, "POTION") == 5, "5 Potions")
check(Items.setCount(save, "POTION", 2, data, Bag) and Items.count(save, "POTION") == 2, "down to 2")
Items.setCount(save, "POTION", 0, data, Bag)
check(Items.count(save, "POTION") == 0 and save.inventory.POTION == nil, "0 takes them out")
check(Items.giveAllTms(save, data, Bag, Names) == 3 and Items.count(save, "TM_EMBER") == 1,
  "every TM and HM, the new ones too")
check(Items.giveAllTms(save, data, Bag, Names) == 0, "and none twice")
Items.setBadge(save, "badges", "ZEPHYR", true)
Items.setBadge(save, "kantoBadges", "EARTH", true)
check(Items.badgeCount(save) == 2 and save.player.badges.ZEPHYR == true, "badges where the engine keeps them")
Items.setBadge(save, "badges", "ZEPHYR", false)
check(Items.badgeCount(save) == 1 and save.player.badges.ZEPHYR == nil, "a badge off")

-- The pages, through the menu's API, as the player opens them.
local Debug = require("mods.gleaming_debug.src.Debug")
local List = require("mods.gleaming_debug.src.List")
local Backup = require("mods.gleaming_debug.src.Backup")
Backup.slot = function() return nil end
Debug.reset()
local api = Debug.api()
local deps = { Names = Names, List = List, Items = Items, Mon = Mon, Bag = Bag }
Party.register(api, deps)
Items.register(api, deps)
local stack = { items = {} }
function stack.push(_, x) stack.items[#stack.items + 1] = x end
function stack.pop(_) stack.items[#stack.items] = nil end
function stack.top(_) return stack.items[#stack.items] end
save.party = { Mon.new(data, "CYNDAQUIL", 12) }
local game = { stack = stack, save = save, data = data, mods = { status = function() return {} end } }
Debug.open(game)
local function top() return stack:top() end
local function press(key) top():step(function(k) return k == key end) end
local function find(label)
  for i, r in ipairs(top().rows) do if r.label == label then top().index = i return r end end
end
check(find("Party") and find("Items") and find("Money") and find("Badges"), "the root has the four rows")
find("Party") press("a")
check(top().title == "Party" and top().rows[1].label == "Cyndaquil" and top().rows[1].value == "Lv 12",
  "the party's page")
press("a")
check(top().title == "Cyndaquil", "a Pokemon's page")
find("Level") press("a")
press("right") press("a")
check(save.party[1].level == 22 and find("Level").value == "22", "Level from its number page, the page shows it")
find("Move 1") press("a")
check(top().title == "Move 1" and top().rows[1].label == "Remove", "a move's list")
press("select")
for i, r in ipairs(top().rows) do if r.label == "Wave Crash" then top().index = i end end
press("a")
check(save.party[1].moves[1].id == "WAVE_CRASH" and top().title == "Cyndaquil", "taught; back on its page")
find("Species") press("a")
check(top().tabs[1] == "Kanto", "species by region")
top().index = 1 press("a")
check(save.party[1].species == "MR__MIME", "species picked (%s)", tostring(save.party[1].species))
press("b") press("b")
find("Items") press("a")
press("select") press("select") press("select")
check(top().rows[1].label == "Give every TM and HM", "TM/HM starts with every TM")
save.inventory = {}
save.bagOrder = nil
press("a")
check(Items.count(save, "TM_CURSE") == 1 and Items.count(save, "HM_CUT") == 1, "given")
press("select")
find("Potion")
press("a") press("up") press("up") press("a")
check(Items.count(save, "POTION") == 3, "a count from the number page (%d)", Items.count(save, "POTION"))
press("b")
find("Badges") press("a")
find("All badges") press("a")
check(Items.badgeCount(save) == 16, "All badges")
press("b")
check(find("Badges").value == "16 badges", "the root shows them")
find("Money") press("a")
press("right") press("a")
check(save.player.money == 103000, "Money (%s)", tostring(save.player.money))

-- A mod's row in place of the menu's own (the API's monRow).
do
  local rows = { { label = "DVs", value = "x" }, { label = "Stat exp", value = "0" } }
  local seen
  local given = { ["Stat exp"] = { label = "EVs", value = function(m) return m.level .. "/510" end,
    action = function(m, c) seen = { m, c } end } }
  local pmon = { level = 7 }
  Party.giveRows(rows, given, pmon)
  check(rows[1].label == "DVs", "a row nobody gives stays")
  check(rows[2].label == "EVs" and rows[2].value("ctx") == "7/510", "the given row, its value on the Pokemon")
  rows[2].action("ctx")
  check(seen and seen[1] == pmon and seen[2] == "ctx", "its action gets the Pokemon and the page")
  check(#Party.giveRows({ { label = "A" } }, nil, pmon) == 1, "no rows given: as before")
  -- New rows (`after`).
  local added = { { after = "Shiny", label = "Ability", value = function(m) return "L" .. m.level end },
    { after = "Nowhere", label = "Last" } }
  local r2 = Party.giveRows({ { label = "Shiny" }, { label = "DVs" } }, nil, pmon, added)
  check(#r2 == 4 and r2[2].label == "Ability" and r2[3].label == "DVs", "a new row after the one it names")
  check(r2[2].value("ctx") == "L7", "its value on the Pokemon")
  check(r2[4].label == "Last", "after a row the page lacks: at the end")
end

if failures > 0 then
  io.stderr:write(("%d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("party: %d checks passed"):format(checks))
