-- Gleaming Moveset, PR 12 (docs/dev/moveset-plan.md, "The lists"): the new
-- TMs (TM51 to TM105) and who learns every TM, HM and tutor move, checked
-- as a table, as items of the game through gen1recomp's own loader, bag and
-- pack, and as species lists switched with MOVESETS.
--
-- No ROM: the few Crystal records the mod reads are stand-ins.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Machines = require("mods.gleaming_moveset.src.Machines")
local TmItems = require("mods.gleaming_moveset.src.TmItems")
local Moves = require("mods.gleaming_moveset.src.Moves")

local MOD = "mods/gleaming_moveset"
local SPLIT = "mods/gleaming_moveset/tests/fixtures/gleaming_split"

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalMoves, crystalSpecies = {}, {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end
for i, id in ipairs(manifest.constants.speciesOrder) do crystalSpecies[id] = i end
-- Crystal's TM/HM items, from the manifest's item order (TM_<MOVE>, HM_<MOVE>).
local crystalMachines = {}
for _, id in ipairs(manifest.constants.itemOrder) do
  local move = id:match("^TM_(.+)$") or id:match("^HM_(.+)$")
  if move then crystalMachines[#crystalMachines + 1] = move end
end

local function words(s)
  local out = {}
  for w in (s or ""):gmatch("%S+") do out[#out + 1] = w end
  return out
end
local function has(list, x)
  for _, v in ipairs(list or {}) do if v == x then return true end end
  return false
end

-- ------------------------------------------------------------- the table

T.eq(#Machines.NEW, 55, "55 new TMs")
T.eq(Machines.FIRST, 51, "from TM51")
T.eq(#Machines.CRYSTAL, 57, "Crystal's 50 TMs and 7 HMs")
for i, move in ipairs(crystalMachines) do
  T.eq(Machines.CRYSTAL[i], move, "Crystal's machine " .. i .. " in its order")
end
local seen = {}
for i, move in ipairs(Machines.NEW) do
  T.check(not seen[move], "a move is one TM only: " .. move)
  seen[move] = true
  T.check(not has(crystalMachines, move), move .. " is not one of Crystal's TMs or HMs")
  T.check(crystalMoves[move] ~= nil or Moves.LIST[move] ~= nil, "a move the game has: " .. move)
  local number = Machines.FIRST + i - 1
  if number >= 100 then
    local name = Moves.LIST[move] and Moves.LIST[move].name or move:gsub("_", " ")
    T.check(#name <= 11, ("TM%d's name has room after three digits: %s"):format(number, name))
  end
end
for _, move in ipairs({ "ICE_BEAM", "THUNDERBOLT", "FLAMETHROWER" }) do
  T.check(seen[move], "Crystal's tutor move " .. move .. " is a TM")
end
for move, list in pairs(Machines.WHO) do
  T.check(seen[move] or has(Machines.CRYSTAL, move) or has(Machines.TUTORS, move),
    "WHO only lists the game's machines and tutor moves: " .. move)
  local inList = {}
  local last = 0
  for _, species in ipairs(words(list)) do
    T.check(crystalSpecies[species] ~= nil, move .. ": a Crystal species: " .. species)
    T.check(not inList[species], move .. ": " .. species .. " once")
    T.check((crystalSpecies[species] or 0) > last, move .. ": in Crystal's order at " .. species)
    last = crystalSpecies[species] or last
    inList[species] = true
  end
  T.check(#words(list) >= 1, move .. ": someone learns it")
end
for _, move in ipairs(Machines.CRYSTAL) do T.check(Machines.WHO[move] ~= nil, "a list for " .. move) end
for _, move in ipairs(Machines.NEW) do T.check(Machines.WHO[move] ~= nil, "a list for " .. move) end
-- The new tutor moves: Gleaming's five (PR 13) and Polished's 18
-- (docs/dev/polished-tutors-plan.md), moves of the mod or Crystal's own
-- that Crystal never teaches, never a TM.
local CRYSTAL_ONLY = { PAY_DAY = true, BATON_PASS = true, CHARM = true, AGILITY = true, SEISMIC_TOSS = true,
  COUNTER = true, DOUBLE_EDGE = true, BODY_SLAM = true }
T.eq(#Machines.TUTORS, 23, "23 new tutor moves")
T.check(not has(Machines.TUTORS, "SKILL_SWAP"), "no Skill Swap (the owner's pick)")
for _, move in ipairs(Machines.TUTORS) do
  T.check(Machines.WHO[move] ~= nil, "a list for tutor move " .. move)
  T.check(Moves.LIST[move] ~= nil or CRYSTAL_ONLY[move], move .. " is a move of the mod or of Crystal")
  T.check(not has(Machines.NEW, move) and not has(Machines.CRYSTAL, move), move .. " is not a TM")
end
-- Facts the lists must keep.
local function learns(species, move) return has(words(Machines.WHO[move]), species) end
T.check(learns("MEW", "PLAY_ROUGH") and learns("MEW", "DISCHARGE"), "Mew learns every TM, Discharge too")
T.check(learns("TOTODILE", "SURF") and learns("LAPRAS", "WATERFALL"), "the HMs keep Crystal's")
T.check(learns("PIKACHU", "THUNDERBOLT") and learns("AMPHAROS", "DISCHARGE"), "Electric types")
T.check(not learns("SMEARGLE", "TOXIC") and not learns("DITTO", "TOXIC"), "Smeargle and Ditto learn no TM")
T.check(learns("DRAGONITE", "DRACO_METEOR") and not learns("EXEGGUTOR", "DRACO_METEOR"),
  "Draco Meteor: the Dragons, not Exeggutor (its Alolan form is not in Crystal)")
T.check(learns("PERSIAN", "PAY_DAY") and learns("SNORLAX", "BODY_SLAM") and learns("ALAKAZAM", "TRICK")
  and learns("HERACROSS", "COUNTER") and not learns("MAGIKARP", "BODY_SLAM"), "Polished's tutor lists")
T.check(learns("TYPHLOSION", "LAVA_PLUME") and learns("MACHAMP", "DUAL_CHOP")
  and learns("HITMONCHAN", "VACUUM_WAVE") and learns("AMPHAROS", "SIGNAL_BEAM"), "the tutors' lists")
T.check(learns("UNOWN", "HIDDEN_POWER") and #words(Machines.WHO.HIDDEN_POWER) > 200, "Hidden Power")
T.check(learns("AZUMARILL", "PLAY_ROUGH") and learns("AZUMARILL", "LIQUIDATION"),
  "Azumarill's physical set is reachable")

-- --------------------------------------------------------- the switcher

local function crystalData()
  local data = T.fixtures.fresh()
  data.moves.generation, data.moves.source = 2, "ROM:Moves"
  data.type_chart = data.type_chart or {}
  data.type_chart.types = data.type_chart.types or {}
  for name, index in pairs(manifest.constants.types) do
    data.type_chart.types[name] = data.type_chart.types[name] or { index = index, name = name }
  end
  for _, id in ipairs({ "STAND_IN_TM", "SURF", "ICE_BEAM" }) do
    data.moves[id] = data.moves[id] or { id = id, index = crystalMoves[id] or 0, name = id, type = "WATER",
      power = 90, accuracy = 100, accuracyRaw = 255, pp = 15, effect = "EFFECT_NORMAL_HIT",
      effectChance = 0, effectChanceRaw = 0 }
  end
  data.pokemon = data.pokemon or {}
  local function mon(id, tmhm)
    data.pokemon[id] = { id = id, name = id, levelMoves = {}, eggMoves = {}, tmhm = tmhm }
  end
  -- Stand-ins for Crystal's lists (Crystal's own come from the player's ROM).
  mon("TOTODILE", { "STAND_IN_TM", "SURF", "ICE_BEAM" })
  mon("SMEARGLE", {})
  mon("AZUMARILL", { "SURF" })
  data.items = data.items or {}
  data.items.TM_DYNAMICPUNCH = { id = "TM_DYNAMICPUNCH", name = "TM01", tmLabel = "TM01", tmNumber = 1,
    pocket = "TM_HM", teaches = "DYNAMICPUNCH", price = 3000, canToss = true, canSelect = false,
    fieldMenu = "ITEMMENU_PARTY", battleMenu = "ITEMMENU_NOUSE", index = 191 }
  data.items.TM_NIGHTMARE = { id = "TM_NIGHTMARE", name = "TM50", tmLabel = "TM50", tmNumber = 50,
    pocket = "TM_HM", teaches = "NIGHTMARE", index = 242 }
  data.items.HM_CUT = { id = "HM_CUT", name = "HM01", tmLabel = "HM01", tmNumber = 51,
    pocket = "TM_HM", teaches = "CUT", index = 243 }
  data.gen2BattleAnims = { moves = {}, scripts = {} }
  return data
end

do
  local data = crystalData()
  local m = TmItems.new(data, Machines)
  T.check(m.apply("GLEAMING"), "applies to the game's data")
  local p = data.pokemon
  T.check(has(p.TOTODILE.tmhm, "LIQUIDATION") and has(p.TOTODILE.tmhm, "WATERFALL"),
    "GLEAMING: Totodile's whole list (Liquidation, Waterfall)")
  T.check(not has(p.TOTODILE.tmhm, "STAND_IN_TM"), "GLEAMING: the list is ours, not Crystal's plus")
  T.eq(#p.SMEARGLE.tmhm, 0, "Smeargle learns none")
  T.check(m.apply("CRYSTAL"), "CRYSTAL")
  T.eq(p.TOTODILE.tmhm[1], "STAND_IN_TM", "CRYSTAL: Crystal's list first, as it was")
  T.check(has(p.TOTODILE.tmhm, "LIQUIDATION"), "CRYSTAL: the new TMs keep their lists")
  T.check(not has(p.TOTODILE.tmhm, "WATERFALL"), "CRYSTAL: Crystal's HMs as Crystal had them")
  local n = #p.TOTODILE.tmhm
  m.apply("CRYSTAL")
  T.eq(#p.TOTODILE.tmhm, n, "CRYSTAL twice: nothing doubles")
  local count = 0
  for _, mv in ipairs(p.TOTODILE.tmhm) do if mv == "ICE_BEAM" then count = count + 1 end end
  T.eq(count, 1, "CRYSTAL: a tutor move that is a new TM too is listed once")
  m.apply("GLEAMING")
  T.check(not has(p.TOTODILE.tmhm, "STAND_IN_TM"), "GLEAMING again")
end

-- ------------------------------------------------------ the loader and bag

do
  local data = crystalData()
  local run = T.sdk.loadMods({ SPLIT, MOD }, { data = data, generation = 2 })
  local mod = run.loader.mods.gleaming_moveset
  T.eq(mod and mod.state, "loaded", "the mod loads: " .. tostring(mod and (mod.failure or mod.skipReason)))
  data = run.data
  for i, move in ipairs(Machines.NEW) do
    local id = TmItems.itemId(move)
    local item = data.items[id]
    local label = ("TM%d"):format(Machines.FIRST + i - 1)
    T.check(item ~= nil, "an item for " .. move)
    if item then
      T.eq(item.name, label, id .. "'s name")
      T.eq(item.tmLabel, label, id .. "'s label")
      T.eq(item.pocket, "TM_HM", id .. " in the TM/HM pocket")
      T.eq(item.teaches, move, id .. " teaches " .. move)
      T.eq(item.tmNumber, nil, id .. " has no TM number (the save converter maps 51-57 to HMs)")
      T.check(type(item.index) == "number" and item.index > 250, id .. ": an index of its own")
    end
  end
  local liq = data.items.TM_LIQUIDATION
  T.eq(liq.canSelect, false, "attributes copied from Crystal's TM01")
  T.eq(liq.fieldMenu, "ITEMMENU_PARTY", "used from the field on the party")
  T.eq(liq.price, 4000, "Liquidation (85) costs 4000")

  -- The bag: every Crystal TM and HM and every new one fit.
  require("src.core.GameVersion").generation = function() return 2 end
  local Bag = require("src.inventory.Bag")
  T.eq(Bag.capacity(data, "TM_HM"), 57 + 55, "the TM/HM pocket has room for 112")
  T.eq(Bag.capacity(data, "ITEM"), 20, "the item pocket is untouched")
  local save = { inventory = {}, bagOrder = {} }
  for i = 1, 57 do
    local id = "TM_STAND_IN_" .. i
    data.items[id] = { id = id, name = id, pocket = "TM_HM", tmNumber = i, index = 190 + i }
    Bag.add(save, id, 1, data)
  end
  local all = true
  for _, move in ipairs(Machines.NEW) do
    all = Bag.add(save, TmItems.itemId(move), 1, data) and all
  end
  T.check(all, "all 55 new TMs fit beside Crystal's 57")

  -- The pack: order and the three-digit rows.
  local PackMenu = require("src.ui.gen2.PackMenu")
  local menu = setmetatable({ items = data.items }, PackMenu)
  local k50, kHm = menu:tmhmKey("TM_NIGHTMARE"), menu:tmhmKey("HM_CUT")
  local k51, k105 = menu:tmhmKey("TM_DRAGON_CLAW"), menu:tmhmKey("TM_DISCHARGE")
  T.check(k50 < k51 and k51 < k105 and k105 < kHm, "TM50 < TM51 < TM105 < HM01 in the pocket")

  local Chrome = require("src.ui.gen2.Chrome")
  local printed, cursors = {}, {}
  local realPrint = Chrome.printThrough
  Chrome.printThrough = function(text, x, y) printed[#printed + 1] = { text = text, x = x, y = y } end
  local realCursor = PackMenu.cursorAt
  PackMenu.cursorAt = function(_, x, y) cursors[#cursors + 1] = { x = x, y = y } end
  local draw = setmetatable({ items = data.items, scroll = 0, index = 2,
    rows = {
      { id = "TM_FOUL_PLAY", name = "TM99", teaches = "FOUL PLAY", tmhmLabel = "99", showCount = false },
      { id = "TM_PLAY_ROUGH", name = "TM100", teaches = "PLAY ROUGH", tmhmLabel = "100", showCount = false },
    } }, PackMenu)
  function draw.total(_) return 99 end
  local ok, err = pcall(PackMenu.drawList, draw, 8, 2)
  Chrome.printThrough, PackMenu.cursorAt = realPrint, realCursor
  T.check(ok, "the pack's list draws: " .. tostring(err))
  local at = {}
  for _, p in ipairs(printed) do at[p.text] = p end
  T.eq(at["99"] and at["99"].x, 5, "two digits where Crystal prints them")
  T.eq(at["FOUL PLAY"] and at["FOUL PLAY"].x, 8, "a two-digit row's name where Crystal prints it")
  T.eq(at["100"] and at["100"].x, 5, "three digits from the same place")
  T.eq(at["PLAY ROUGH"] and at["PLAY ROUGH"].x, 9, "a three-digit row's name a tile right")
  T.eq(cursors[1] and cursors[1].x, 8, "and its cursor a tile right")
  T.eq(Chrome.printThrough, realPrint, "Chrome is left as it was")
  T.eq(rawget(draw, "cursorAt"), nil, "and the menu too")

  -- MOVESETS through the loader's own events.
  run.loader.events:emit("game.ready", { game = { data = data } })
  T.check(has(data.pokemon.AZUMARILL.tmhm, "PLAY_ROUGH"), "GLEAMING when the game is ready")
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_moveset = { movesets = "CRYSTAL" }
  run.loader.events:emit("mod.options_changed", { mod = "gleaming_moveset", key = "movesets", value = "CRYSTAL" })
  T.eq(data.pokemon.TOTODILE.tmhm[1], "STAND_IN_TM", "MOVESETS CRYSTAL with no restart")
  run.release()
end

T.finish("gleaming_moveset machines")
