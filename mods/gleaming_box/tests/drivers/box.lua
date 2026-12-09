-- Gleaming Box PR 1 in the real game: Crystal from the player's own ROM,
-- the mods loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_box/tests/drivers/box.lua
--
-- Checks: BILL's PC's WITHDRAW, DEPOSIT and MOVE open this mod's screen
-- (on the box, on the party, on the box); the grid, the party strip and the
-- card (a shiny with an item, an Egg, the box's name); moving a Pokemon
-- from the party into the box, from the box into the party, a swap, to
-- another box; the refusals (the last Pokemon that can fight, MAIL); B
-- puts back and leaves; PC BOXES CRYSTAL gives Crystal's lists back.
-- Shots in SHOT_DIR (box-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")
local Boxes = require("src.core.gen2.Boxes")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[box] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[box] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_box
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local exports = loader.exports.gleaming_box
  if not ok(exports ~= nil, "its exports are there") then return finish() end
  ok(exports.installed() == true, "the screen is in place")
  ok(exports.on() == true, "PC BOXES is GLEAMING by default")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local function setBoxes(value)
    loader.modOptions.gleaming_box = loader.modOptions.gleaming_box or {}
    loader.modOptions.gleaming_box.boxes = value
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
  local rattata = mk("RATTATA", 6)
  rattata.hp = 0
  local mailer = mk("PIDGEY", 9)
  mailer.item = "FLOWER_MAIL"
  mailer.hp = 0
  save.party = { lead, pika, rattata, mailer }
  save.currentBox = 1
  save.boxes = {}
  local gyarados = mk("GYARADOS", 30, { shiny = true })
  gyarados.shiny = true
  gyarados.item = "LEFTOVERS"
  local egg = mk("TOGEPI", 5)
  egg.isEgg = true
  egg.eggSteps = 8
  local box1 = { gyarados, egg }
  for _, sp in ipairs({ "SENTRET", "HOOTHOOT", "LEDYBA", "SPINARAK", "MAREEP", "BELLSPROUT", "GEODUDE",
    "ZUBAT", "ONIX", "WOOPER", "EEVEE", "SNUBBULL", "AMPHAROS", "SKARMORY" }) do
    box1[#box1 + 1] = mk(sp, 12)
  end
  save.boxes[1] = box1
  save.boxes[2] = { mk("HERACROSS", 25) }

  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local n = 0
  local function shoot(name)
    n = n + 1
    U.wait(3)
    local before = exports.drawn()
    U.wait(20)
    local drawn = exports.drawn() - before
    U.shot(game, ("%s/box-%d-%s.png"):format(out, n, name))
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
  local function isBox(s) return s and s.screenId == "GleamingBox" end
  local function isPc(s) return s and s.entries ~= nil and s.choose ~= nil end
  local function press(btn, times)
    for _ = 1, times or 1 do
      U.tap(game, btn)
      U.wait(6)
    end
  end
  local function view() local last = exports.last() return last and last.view end

  -- BILL's PC, row by row.
  local pc
  Screens.push(game, "Gen2PcMenu", { bills = true, onClose = function() game.stack:pop() end })
  pc = waitTop(isPc)
  if not ok(pc ~= nil, "BILL's PC opened") then return finish() end
  local function openRow(id)
    for i, e in ipairs(pc.entries) do if e.id == id then pc.index = i end end
    U.tap(game, "a")
    return waitTop(isBox)
  end

  local screen = openRow("withdraw")
  ok(screen ~= nil, "WITHDRAW opens the grid")
  ok(shoot("grid") > 0, "the screen is drawn by this mod")
  local v = view()
  ok(v and v.boxCount == 16 and v.partyCount == 4, "box 16/20, party 4/6 (%s, %s)", tostring(v and v.boxCount),
    tostring(v and v.partyCount))
  ok(v and v.card and v.card.name == "Gyarados" and v.card.shiny and v.card.itemName == "Leftovers",
    "the card: Gyarados, shiny, Leftovers (%s, %s)", tostring(v and v.card and v.card.name),
    tostring(v and v.card and v.card.itemName))
  press("right")
  shoot("egg")
  v = view()
  ok(v.card.egg and #v.card.eggText >= 1, "the Egg's card: its hatch line (%s)",
    table.concat(v.card.eggText or {}, " / "))
  press("up")
  shoot("name")
  v = view()
  ok(v.card.box ~= nil and v.onName, "on the name: the box's card (%s)", tostring(v.card.box))
  press("right")
  shoot("box2")
  v = view()
  ok(screen.state.box == 2 and v.boxCount == 1 and save.currentBox == 1,
    "right on the name shows box 2; Crystal's current box stays 1 (%d, %d)", screen.state.box, save.currentBox)
  press("left")
  press("b")
  ok(waitTop(isPc) == pc, "B leaves to the PC")

  -- DEPOSIT: the cursor on the party.
  screen = openRow("deposit")
  ok(screen and screen.state.cursor.area == "party" and screen.state.cursor.slot == 1, "DEPOSIT opens on the party")
  shoot("party")
  v = view()
  ok(v.card.name == "Quilava" and v.card.level == 18 and v.card.itemName == "Berry", "the card: Quilava Lv18 Berry")
  -- Pikachu (poisoned, a third of its HP) into the box's first empty cell.
  press("right")
  press("a")
  ok(screen.state.held ~= nil, "A picks Pikachu up")
  press("up")
  shoot("held")
  local cell = screen.state.cursor.slot
  -- The cursor on box cell 20 (empty): from the party's 2nd cell up is the
  -- grid's 2nd column, last row (slot 17); walk to slot 17 then right.
  press("a")
  ok(#save.party == 3 and #Boxes.box(save, 1) == 17, "Pikachu went into the box (party %d, box %d, cell %d)",
    #save.party, #Boxes.box(save, 1), cell)
  local moved = Boxes.box(save, 1)[17]
  ok(moved == pika and pika.status == nil and pika.hp == pika.maxHp, "in the box it is healed (%s, %d/%d)",
    tostring(moved and moved.species), pika.hp, pika.maxHp)
  shoot("deposited")

  -- The Pokemon with MAIL is refused.
  screen.state.cursor = { area = "party", slot = 3 }
  press("a")
  screen.state.cursor = { area = "box", slot = 20 }
  press("a")
  ok(screen.message ~= nil and #save.party == 3, "MAIL: refused with the PC's line")
  shoot("mail")
  press("a")
  press("b")
  ok(screen.state.held == nil, "B puts it back")

  -- The last Pokemon that can fight is refused: Quilava is it (Rattata fainted, Pidgey has mail).
  screen.state.cursor = { area = "party", slot = 1 }
  press("a")
  screen.state.cursor = { area = "box", slot = 20 }
  press("a")
  ok(screen.message ~= nil and save.party[1] == lead, "the last one that can fight stays in the party")
  shoot("last")
  press("a")
  press("b")

  -- A swap: Gyarados (box cell 1) with Rattata (party 2).
  screen.state.cursor = { area = "box", slot = 1 }
  press("a")
  screen.state.cursor = { area = "party", slot = 2 }
  press("a")
  ok(save.party[2] == gyarados and Boxes.box(save, 1)[1] == rattata,
    "a swap: Gyarados in the party, Rattata in the box")
  ok(rattata.hp == rattata.maxHp, "Rattata was healed in the box (%d/%d)", rattata.hp, rattata.maxHp)
  shoot("swap")

  -- To another box: Sentret (cell 3) to box 2.
  screen.state.cursor = { area = "box", slot = 3 }
  press("a")
  screen.state.cursor = { area = "name" }
  press("right")
  screen.state.cursor = { area = "box", slot = 2 }
  shoot("other-box")
  press("a")
  ok(#Boxes.box(save, 2) == 2 and Boxes.box(save, 2)[2].species == "SENTRET", "Sentret moved to box 2")
  press("b")
  ok(waitTop(isPc) == pc, "B leaves to the PC")

  -- PC BOXES CRYSTAL.
  setBoxes("crystal")
  local crystal = openRow("withdraw")
  ok(crystal == nil and top() ~= pc and top().screenId ~= "GleamingBox", "CRYSTAL: Crystal's list opens")
  shoot("crystal")
  setBoxes("gleaming")
  finish()
end
