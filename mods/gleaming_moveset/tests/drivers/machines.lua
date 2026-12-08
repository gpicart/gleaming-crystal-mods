-- The new TMs in the real game (plan, PR 12): Crystal from the player's own
-- ROM, both mods loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/machines.lua
--
-- Checks: the 55 items, as Crystal's TMs are; with MOVESETS GLEAMING no
-- species loses a TM, HM or tutor move Crystal's own data gives it, and
-- CRYSTAL gives the game's lists back exactly; every TM and HM fits in the
-- pocket; the pocket in order, with TM100 to TM105 shown whole; a TM taught
-- from the pack.  Screenshots in SHOT_DIR.
local U = require("tests.drivers.util")
local Screens = require("src.ui.Screens")
local Mon = require("src.battle.gen2.Mon")
local Bag = require("src.inventory.Bag")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[machines] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[machines] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack and game.stack:top() end
  local function has(list, x)
    for _, v in ipairs(list or {}) do if v == x then return true end end
    return false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_moveset
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.failure and (": " .. tostring(entry.failure)) or "")
  if not (entry and entry.state == "loaded") then return finish() end
  if not (game.save and game.world) then U.newGame(game) end
  local data, save = game.data, game.save
  local Machines = require("mods.gleaming_moveset.src.Machines")
  local pokemon = data.pokemon

  local function setMovesets(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_moveset = loader.modOptions.gleaming_moveset or {}
    loader.modOptions.gleaming_moveset.movesets = value
    loader.events:emit("mod.options_changed", { mod = "gleaming_moveset", key = "movesets", value = value })
  end

  -- The items.
  local tm01 = data.items.TM_DYNAMICPUNCH
  local bad = 0
  for i, move in ipairs(Machines.NEW) do
    local item = data.items["TM_" .. move]
    local label = ("TM%d"):format(Machines.FIRST + i - 1)
    if not (item and item.name == label and item.pocket == "TM_HM" and item.teaches == move
        and item.canToss == tm01.canToss and item.canSelect == tm01.canSelect
        and item.fieldMenu == tm01.fieldMenu and item.battleMenu == tm01.battleMenu) then
      bad = bad + 1
      print("[machines]   not right: " .. move)
    end
    if not data.moves[move] then bad = bad + 1; print("[machines]   no move " .. move) end
  end
  ok(bad == 0, "55 TMs, TM51 to TM105, each like Crystal's TM01 (%d wrong)", bad)

  -- The lists.
  setMovesets("CRYSTAL")
  local crystal, species = {}, 0
  for id, def in pairs(pokemon) do
    if type(def) == "table" and type(def.tmhm) == "table" and id ~= "EGG" then
      crystal[id] = {}
      for i, m in ipairs(def.tmhm) do crystal[id][i] = m end
      species = species + 1
    end
  end
  setMovesets("GLEAMING")
  local lost, gained = 0, 0
  for id, list in pairs(crystal) do
    for _, m in ipairs(list) do
      if not has(pokemon[id].tmhm, m) then lost = lost + 1; print("[machines]   " .. id .. " loses " .. m) end
    end
    gained = gained + #pokemon[id].tmhm - #list
  end
  ok(species >= 251, "%d species have a TM list", species)
  ok(lost == 0, "GLEAMING: no species loses what Crystal teaches it (%d lost)", lost)
  ok(gained > 300, "GLEAMING: %d rows more than Crystal's on its own TMs, HMs and tutor moves", gained)
  ok(has(pokemon.TOTODILE.tmhm, "LIQUIDATION") and has(pokemon.AZUMARILL.tmhm, "PLAY_ROUGH")
    and has(pokemon.AMPHAROS.tmhm, "DISCHARGE"), "Totodile Liquidation, Azumarill Play Rough, Ampharos Discharge")
  setMovesets("CRYSTAL")
  local same = true
  for id, list in pairs(crystal) do
    local now = pokemon[id].tmhm
    for i = 1, #list do if now[i] ~= list[i] then same = false end end
    for i = #list + 1, #now do
      if not (has(Machines.NEW, now[i]) or has(Machines.TUTORS, now[i])) then same = false end
    end
  end
  ok(same, "CRYSTAL: Crystal's own lists first, as the game had them, then only the new TMs and tutor moves")
  setMovesets("GLEAMING")

  -- The pocket: every Crystal TM and HM, and the 55.
  save.inventory, save.bagOrder = {}, {}
  local crystalCount, fit = 0, true
  for id, def in pairs(data.items) do
    if type(def) == "table" and def.pocket == "TM_HM" and def.tmNumber then
      crystalCount = crystalCount + 1
      fit = Bag.add(save, id, 1, data) and fit
    end
  end
  for _, move in ipairs(Machines.NEW) do fit = Bag.add(save, "TM_" .. move, 1, data) and fit end
  ok(crystalCount == 57 and fit, "Crystal's %d TMs and HMs and the 55 new ones all fit", crystalCount)

  local function openPack()
    Screens.push(game, "Gen2PackMenu", { save = save, world = game.world, pocket = "TM_HM",
      onClose = function() game.stack:pop() end })
    U.wait(20)
    return top()
  end
  local pack = openPack()
  local rows = pack and pack.rows and #pack.rows
  ok(rows == 112, "the pocket lists 112 rows (%s)", tostring(rows))
  local labels = {}
  for i, row in ipairs(pack.rows) do labels[i] = row.tmhmLabel end
  ok(labels[50] == "50" and labels[51] == "51" and labels[105] == "105" and labels[106] == "H1",
    "in order: %s %s ... %s %s", tostring(labels[50]), tostring(labels[51]), tostring(labels[105]),
    tostring(labels[106]))
  pack.index, pack.scroll = 51, 48
  U.wait(10)
  U.shot(game, out .. "/machines-01-tm50-tm51.png")
  pack.index, pack.scroll = 103, 101
  U.wait(10)
  U.shot(game, out .. "/machines-02-tm100.png")

  -- Teach TM94 Liquidation to a Totodile from the pack.
  local mon = Mon.new(data, "TOTODILE", 20)
  save.party = { mon }
  local at
  for i, row in ipairs(pack.rows) do if row.id == "TM_LIQUIDATION" then at = i end end
  pack.index = at
  pack.scroll = math.max(0, at - 3)
  U.wait(5)
  pack:openTeachParty(pack.rows[at])
  U.wait(30)
  U.shot(game, out .. "/machines-03-teach-party.png")
  for _ = 1, 40 do
    U.tap(game, "a")
    U.wait(15)
    local knows = false
    for _, m in ipairs(mon.moves or {}) do knows = knows or m.id == "LIQUIDATION" end
    if knows then break end
  end
  -- The TM leaves the pack once the learning's lines are done.
  for _ = 1, 60 do
    if not save.inventory.TM_LIQUIDATION then break end
    U.tap(game, "a")
    U.wait(30)
  end
  local knows = false
  for _, m in ipairs(mon.moves or {}) do knows = knows or m.id == "LIQUIDATION" end
  ok(knows, "Totodile learned Liquidation from TM94")
  local left = save.inventory.TM_LIQUIDATION
  ok((left or 0) == 0, "and the TM is used up (%s left)", tostring(left))
  U.shot(game, out .. "/machines-04-learned.png")
  print("[machines]   on top: " .. tostring(top() and (top().screenId or getmetatable(top()))))
  while top() do game.stack:pop() end
  finish()
end
