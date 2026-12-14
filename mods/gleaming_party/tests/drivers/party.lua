-- Gleaming Party PR 1 in the real game: Crystal from the player's own ROM,
-- the mods loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_party/tests/drivers/party.lua
--
-- Checks, on the party menu opened from START: the screen is drawn by this
-- mod (six rows, no CANCEL row, the card of the picked one), the card of a
-- shiny, of an egg and of a Pokemon with a held item and a status; the
-- submenu; SWITCH's held row; a TM's ABLE / NOT ABLE / LEARNED; the
-- battle's list; gleaming_comforts' CAN EVOLVE on a row (an Eevee with a
-- Fire Stone in the bag); PARTY MENU CRYSTAL gives Crystal's screen back.
-- Shots in SHOT_DIR (party-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[party] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[party] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_party
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local exports = loader.exports.gleaming_party
  if not ok(exports ~= nil, "its exports are there") then return finish() end
  ok(exports.installed() == true, "the screen is in place")
  ok(exports.on() == true, "PARTY MENU is GLEAMING by default")
  local comforts = loader.mods.gleaming_comforts
  local withComforts = comforts ~= nil and comforts.state == "loaded"
  if withComforts then
    ok(exports.marks() >= 1, "gleaming_comforts registered its row mark (%d)", exports.marks())
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local function setParty(value)
    loader.modOptions.gleaming_party = loader.modOptions.gleaming_party or {}
    loader.modOptions.gleaming_party.party = value
  end

  local function mk(sp, lv, opts)
    local m = Mon.new(data, sp, lv, opts)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  local lead = mk("QUILAVA", 18)
  lead.item = "BERRY"
  local pika = mk("PIKACHU", 15)
  pika.status = "psn"
  pika.hp = math.floor(pika.maxHp / 3)
  local gyarados = mk("GYARADOS", 30, { shiny = true })
  gyarados.shiny = true
  gyarados.item = "LEFTOVERS"
  local eevee = mk("EEVEE", 20)
  local rattata = mk("RATTATA", 6)
  rattata.hp = 0
  local egg = mk("TOGEPI", 5)
  egg.isEgg = true
  egg.eggSteps = 8
  save.party = { lead, pika, gyarados, eevee, rattata, egg }
  save.inventory = save.inventory or {}
  save.inventory.FIRE_STONE = 1

  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local n = 0
  local function shoot(name)
    n = n + 1
    U.wait(3)
    local before = exports.drawn()
    U.wait(20)
    local drawn = exports.drawn() - before
    U.shot(game, ("%s/party-%d-%s.png"):format(out, n, name))
    return drawn
  end
  local function top() return game.stack:top() end
  local function waitTop(pred)
    for _ = 1, 300 do
      if pred(top()) then return top() end
      U.wait(1)
    end
    return nil
  end
  local function isParty(s) return s and s.screenId == "Gen2PartyMenu" or (s and s.party and s.drawPanel) end

  -- START > POKEMON.
  game:pushStartMenuItem("pokemon")
  local menu = waitTop(isParty)
  if not ok(menu ~= nil, "the party menu opened") then return finish() end
  ok(shoot("list") > 0, "the screen is drawn by this mod")
  local last = exports.last()
  ok(last and #last.view.rows == 6, "six rows (%d)", last and #last.view.rows or -1)
  ok(menu:count() == 6, "no CANCEL row: the cursor stops at the sixth (%d)", menu:count())
  local card = last and last.view.card
  ok(card and card.level == 18 and card.types[1] == "FIRE", "the card: Quilava, Lv18, Fire (%s, %s)",
    tostring(card and card.level), tostring(card and card.types[1]))
  ok(card and card.itemName == "Berry", "the card: its held item in mixed case (%s)", tostring(card and card.itemName))
  ok(card and #card.moves >= 1, "the card: its moves (%s)", card and table.concat(card.moves, ", ") or "")
  local row2 = last and last.view.rows[2]
  ok(row2 and row2.status == "PSN", "Pikachu's row: PSN badge (%s)", tostring(row2 and row2.status))
  local row5 = last and last.view.rows[5]
  ok(row5 and row5.status == "FNT" and row5.fainted, "Rattata's row: FNT, greyed")

  U.tap(game, "down")
  U.wait(6)
  U.tap(game, "down")
  U.wait(6)
  shoot("shiny")
  last = exports.last()
  ok(last.view.cursor == 3 and last.view.card.shiny, "Gyarados' card has the shiny star")

  U.tap(game, "down")
  U.wait(6)
  shoot("can-evolve")
  last = exports.last()
  local place = last.places[4]
  ok(place and place.room >= 6, "Eevee's row leaves room after the name (%s)", tostring(place and place.room))

  U.tap(game, "down")
  U.wait(6)
  U.tap(game, "down")
  U.wait(6)
  shoot("egg")
  last = exports.last()
  ok(last.view.cursor == 6 and last.view.card.egg and #last.view.card.eggText >= 1,
    "the egg's card: its picture and the hatch line (%s)", table.concat(last.view.card.eggText or {}, " / "))
  U.tap(game, "down")
  U.wait(6)
  ok(menu.index == 1, "down from the sixth wraps to the first (%d)", menu.index)

  -- The submenu.
  U.tap(game, "a")
  U.wait(20)
  ok(menu.submenu ~= nil, "A opens the submenu")
  shoot("submenu")
  -- SWITCH: the second item of the field submenu (after the field moves).
  local switchAt
  for i, item in ipairs(menu.submenu and menu.submenu.items or {}) do
    if item.id == "SWITCH" then switchAt = i end
  end
  if menu.submenu and switchAt then
    while menu.submenu.index < switchAt do
      U.tap(game, "down")
      U.wait(6)
    end
    U.tap(game, "a")
    U.wait(20)
    U.tap(game, "down")
    U.wait(6)
    shoot("switch")
    last = exports.last()
    ok(menu.switchFrom == 1 and last.view.held == 1, "SWITCH holds the first row (%s)", tostring(menu.switchFrom))
    U.tap(game, "b")
    U.wait(20)
  end

  -- PARTY MENU CRYSTAL.
  setParty("crystal")
  U.wait(3)
  local still = shoot("crystal")
  ok(still == 0, "CRYSTAL: Crystal's screen (%d of this mod's draws)", still)
  ok(menu:count() == 7, "CRYSTAL: the CANCEL row is back (%d)", menu:count())
  setParty("gleaming")
  U.tap(game, "b")
  U.wait(30)
  for _ = 1, 10 do
    if not isParty(top()) then break end
    U.tap(game, "b")
    U.wait(20)
  end

  -- A TM's list: Thunderbolt (Quilava not, Pikachu learned, Gyarados as its list says).
  table.insert(pika.moves, 1, { id = "THUNDERBOLT", pp = 15 })
  pika.moves[5] = nil
  Screens.push(game, "Gen2PartyMenu", { prompt = "teach", tmhm = { move = "THUNDERBOLT" },
    onChoose = function() end, onCancel = function() end })
  local teach = waitTop(isParty)
  shoot("teach")
  last = exports.last()
  local labels = {}
  for i, row in ipairs(last.view.rows) do labels[i] = tostring(row.label) end
  -- Whether Gyarados takes the TM is the game's own list (and the mods'
  -- that change it), so the label is checked against the menu's answer.
  local third = "Able"
  if teach and teach.tmhmAble then
    third = teach:tmhmAble(gyarados) == teach:rom("PlacePartyMonTMHMCompatibility.string_able")
      and "Able" or "Not able"
  end
  ok(last.view.rows[1].label == "Not able" and last.view.rows[2].label == "Learned"
    and last.view.rows[3].label == third, "a TM's labels (%s; Gyarados %s)", table.concat(labels, ", "), third)
  if teach then game.stack:pop() end
  U.wait(10)

  -- The battle's list.
  Screens.push(game, "Gen2PartyMenu", { prompt = "choose", battle = true, battleSubmenu = true,
    onChoose = function() end, onCancel = function() end })
  local fight = waitTop(isParty)
  U.tap(game, "a")
  U.wait(20)
  shoot("battle")
  ok(fight and fight.submenu and fight.submenu.battle, "the battle's submenu, right of the card")
  if fight then game.stack:pop() end
  U.wait(10)

  finish()
end
