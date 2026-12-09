-- Gleaming Box PR 1 (docs/dev/dex-dexnav-box-plan.md): the cursor, moving a
-- Pokemon between the box, the party and the other boxes with Crystal's
-- rules, the view read off the save, and the draw list.
--
-- The engine's Boxes and Mail are small stand-ins here, with the same
-- functions the screen calls; the real ones and the real screen are the
-- driver's (tests/drivers/box.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_box.tests.FakeKit")
local Grid = require("mods.gleaming_box.src.Grid")
local Box = require("mods.gleaming_box.src.Box")
local BoxView = require("mods.gleaming_box.src.BoxView")

-- ------------------------------------------------------------ stand-ins

local Boxes = { NUM_BOXES = 14 }
function Boxes.box(save, i)
  save.boxes = save.boxes or {}
  save.boxes[i] = save.boxes[i] or {}
  return save.boxes[i]
end
function Boxes.enterBox(mon)
  mon.status = nil
  mon.hp = mon.isEgg and 0 or mon.maxHp
  mon.ppRestored = true
end
function Boxes.name(_, i) return "BOX" .. i end

local function newMail()
  local Mail = { swaps = {}, removed = {} }
  function Mail.monHoldsMail(mon) return mon and mon.item == "FLOWER_MAIL" end
  function Mail.swapSlots(_, a, b) Mail.swaps[#Mail.swaps + 1] = a .. "-" .. b end
  function Mail.removeSlot(_, s) Mail.removed[#Mail.removed + 1] = s end
  return Mail
end

local function mon(species, hp, extra)
  local m = { species = species, hp = hp or 20, maxHp = 20, level = 10, types = { "NORMAL", "NORMAL" } }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end

-- ------------------------------------------------------------ the cursor

do
  local function at(p) return p.area .. (p.slot and (":" .. p.slot) or "") end
  T.eq(at(Grid.step({ area = "box", slot = 1 }, "left")), "box:5", "left wraps in the row")
  T.eq(at(Grid.step({ area = "box", slot = 5 }, "right")), "box:1", "right wraps in the row")
  T.eq(at(Grid.step({ area = "box", slot = 3 }, "up")), "name", "up from the first row: the name")
  T.eq(at(Grid.step({ area = "box", slot = 9 }, "up")), "box:4", "up a row")
  T.eq(at(Grid.step({ area = "box", slot = 19 }, "down")), "party:5", "down from the grid: the nearest party cell")
  T.eq(at(Grid.step({ area = "party", slot = 6 }, "up")), "box:20", "up from the party's last: the grid's last column")
  T.eq(at(Grid.step({ area = "party", slot = 1 }, "left")), "party:6", "the party wraps")
  T.eq(at(Grid.step({ area = "party", slot = 2 }, "down")), "name", "down from the party: the name")
  T.eq(at(Grid.step({ area = "name" }, "down", 4)), "box:4", "down from the name: the column it left")
  local p, d = Grid.step({ area = "name" }, "right")
  T.eq(tostring(p) .. tostring(d), "nil1", "right on the name: the next box")
  T.eq(Grid.stepBox(14, 1, 14), 1, "box 14 then 1")
  T.eq(Grid.stepBox(1, -1, 14), 14, "box 1 then 14")

  local s = Grid.new({ currentBox = 3 })
  T.eq(s.box .. at(s.cursor), "3box:1", "opens on Crystal's current box, first cell")
  T.eq(at(Grid.new({}, { party = true }).cursor), "party:1", "DEPOSIT opens on the party")
  s.cursor = { area = "box", slot = 2 }
  Grid.press(s, "up", 14)
  Grid.press(s, "right", 14)
  T.eq(s.box, 4, "right on the name shows the next box")
  Grid.press(s, "down", 14)
  T.eq(at(s.cursor), "box:2", "and down comes back to the column")
end

-- ------------------------------------------------------------ moving

do
  -- Party to an empty box cell: healed, PP back, at the end of the box.
  local Mail = newMail()
  local a, b = mon("A", 5, { status = "psn" }), mon("B")
  local save = { party = { a, b }, boxes = { { mon("X") } } }
  local s = Grid.new(save)
  s.cursor = { area = "party", slot = 1 }
  T.eq(Grid.act(s, save, Boxes, Mail), "picked", "A picks up")
  s.cursor = { area = "box", slot = 7 }
  local r, where = Grid.act(s, save, Boxes, Mail)
  T.eq(r, "placed", "A puts down")
  T.eq(#save.party .. "/" .. #save.boxes[1], "1/2", "one fewer in the party, one more in the box")
  T.eq(save.boxes[1][2] == a and a.hp == 20 and a.status == nil and a.ppRestored, true, "healed, PP restored")
  T.eq(where.slot, 2, "to the end of the box (no gaps)")
  T.eq(s.cursor.slot, 2, "the cursor follows it")
  T.eq(Mail.removed[1], 1, "the letters behind it move up a slot")
end

do
  -- Refusals.
  local Mail = newMail()
  local healthy, fainted, mailer = mon("H"), mon("F", 0), mon("M", 20, { item = "FLOWER_MAIL" })
  local save = { party = { healthy, fainted, mailer }, boxes = { {} } }
  local s = Grid.new(save)
  s.cursor = { area = "party", slot = 3 }
  Grid.act(s, save, Boxes, Mail)
  s.cursor = { area = "box", slot = 1 }
  local r, why = Grid.act(s, save, Boxes, Mail)
  T.eq(r .. " " .. why, "refused PCString_RemoveMail", "MAIL never goes into a box")
  Grid.cancel(s)
  mailer.item = nil
  mailer.hp = 0
  s.cursor = { area = "party", slot = 1 }
  Grid.act(s, save, Boxes, Mail)
  s.cursor = { area = "box", slot = 1 }
  r, why = Grid.act(s, save, Boxes, Mail)
  T.eq(r .. " " .. why, "refused PCString_NoMoreUsablePKMN", "the last one that can fight stays")
  T.eq(s.held ~= nil, true, "a refusal keeps it in hand")
  T.eq(Grid.cancel(s) and s.held == nil, true, "B puts it back")
  -- But a swap that brings a fighter in is fine.
  save.boxes[1] = { mon("Y") }
  s.cursor = { area = "party", slot = 1 }
  Grid.act(s, save, Boxes, Mail)
  s.cursor = { area = "box", slot = 1 }
  T.eq(Grid.act(s, save, Boxes, Mail), "placed", "a swap with a boxed Pokemon that can fight")
  T.eq(save.party[1].species .. save.boxes[1][1].species, "YH", "the two swapped")
  -- An Egg coming in does not count.
  save.boxes[1] = { mon("E", 0, { isEgg = true }) }
  s.cursor = { area = "party", slot = 1 }
  Grid.act(s, save, Boxes, Mail)
  s.cursor = { area = "box", slot = 1 }
  T.eq(select(2, Grid.act(s, save, Boxes, Mail)), "PCString_NoMoreUsablePKMN", "an Egg cannot fight")
end

do
  -- Box to party: healed as WITHDRAW; a full box refuses.
  local Mail = newMail()
  local boxed = mon("B", 3, { status = "slp" })
  local save = { party = { mon("P") }, boxes = { { boxed } } }
  local s = Grid.new(save)
  Grid.act(s, save, Boxes, Mail)
  s.cursor = { area = "party", slot = 4 }
  Grid.act(s, save, Boxes, Mail)
  T.eq(save.party[2] == boxed and boxed.hp == 20 and boxed.status == nil, true, "into the party, healed")
  local full = {}
  for i = 1, 20 do full[i] = mon("Z" .. i) end
  save.boxes[2] = full
  s.cursor = { area = "party", slot = 2 }
  Grid.act(s, save, Boxes, Mail)
  T.eq(select(2, Grid.canMove(save, Boxes, Mail, s.held, { area = "box", box = 2, slot = 21 })),
    "PCString_BoxFull", "a full box")
end

do
  -- Within the party: a swap carries the letters; to the end shifts them.
  local Mail = newMail()
  local save = { party = { mon("A"), mon("B"), mon("C") } }
  local s = Grid.new(save, { party = true })
  Grid.act(s, save, Boxes, Mail)
  s.cursor = { area = "party", slot = 3 }
  Grid.act(s, save, Boxes, Mail)
  T.eq(save.party[1].species .. save.party[3].species .. Mail.swaps[1], "CA1-3", "a party swap, letters too")
  s.cursor = { area = "party", slot = 1 }
  Grid.act(s, save, Boxes, Mail)
  s.cursor = { area = "party", slot = 6 }
  Grid.act(s, save, Boxes, Mail)
  T.eq(save.party[1].species .. save.party[2].species .. save.party[3].species, "BAC", "to the end, the rest move up")
end

do
  -- Box to box: across boxes via the name; within a box, to its end.
  local Mail = newMail()
  local save = { party = { mon("P") }, boxes = { { mon("A"), mon("B") }, { mon("C") } } }
  local s = Grid.new(save)
  Grid.act(s, save, Boxes, Mail)
  s.cursor = { area = "name" }
  Grid.press(s, "right", 14)
  s.cursor = { area = "box", slot = 9 }
  Grid.act(s, save, Boxes, Mail)
  T.eq(#save.boxes[1] .. #save.boxes[2] .. save.boxes[2][2].species, "12A", "to another box")
  T.eq(save.boxes[2][2].ppRestored, nil, "box to box: nothing healed")
  s.box = 1
  s.cursor = { area = "box", slot = 1 }
  save.boxes[1] = { mon("A"), mon("B"), mon("C") }
  Grid.act(s, save, Boxes, Mail)
  s.cursor = { area = "box", slot = 10 }
  Grid.act(s, save, Boxes, Mail)
  T.eq(save.boxes[1][1].species .. save.boxes[1][3].species, "BA", "within a box: to its end")
  s.cursor = { area = "box", slot = 3 }
  Grid.act(s, save, Boxes, Mail)
  T.eq(Grid.act(s, save, Boxes, Mail), "back", "A on its own place puts it back")
  s.cursor = { area = "name" }
  T.eq(Grid.act(s, save, Boxes, Mail), "name", "A on the name")
  s.cursor = { area = "box", slot = 15 }
  T.eq(Grid.act(s, save, Boxes, Mail), "empty", "A on an empty cell does nothing")
end

-- ------------------------------------------------------------ the view

do
  T.eq(Box.mixedCase("KING'S ROCK"), "King's Rock", "names in mixed case")
  T.eq(Box.mixedCase("HP UP"), "HP Up", "HP stays in capitals")
  T.eq(Box.mixedCase("BOX1"), "Box1", "the box's name")
  local env = {
    Boxes = Boxes, pokemon = { GYARADOS = { types = { "WATER", "FLYING" } } },
    moves = { BITE = { name = "BITE" } }, items = { LEFTOVERS = { name = "LEFTOVERS" } },
    boxName = function(i) return "BOX" .. i end, eggText = function() return { "Soon" } end,
  }
  local gy = { species = "GYARADOS", nickname = "GYARADOS", level = 30, shiny = true, gender = "female",
    item = "LEFTOVERS", moves = { { id = "BITE" }, { id = "NO_MOVE" } } }
  local save = { party = { mon("P") }, boxes = { { gy, mon("E", 0, { isEgg = true }) } } }
  local s = Grid.new(save)
  local v = Box.view(s, save, env)
  T.eq(v.boxName .. " " .. v.boxCount .. " " .. v.partyCount, "Box1 2 1", "the bar and the counts")
  T.eq(v.card.name .. v.card.level .. tostring(v.card.shiny) .. v.card.itemName, "Gyarados30trueLeftovers", "the card")
  T.eq(#v.card.types .. #v.card.moves .. v.card.moves[1], "21Bite", "types and moves (NO_MOVE left out)")
  s.cursor = { area = "box", slot = 2 }
  T.eq(Box.view(s, save, env).card.egg, true, "an Egg's card")
  s.cursor = { area = "box", slot = 3 }
  T.eq(Box.view(s, save, env).card.empty, true, "an empty cell's card")
  s.cursor = { area = "name" }
  T.eq(Box.view(s, save, env).card.box .. Box.view(s, save, env).card.count, "Box12/20", "the name's card")
  s.cursor = { area = "box", slot = 1 }
  Grid.act(s, save, Boxes, newMail())
  s.cursor = { area = "box", slot = 9 }
  v = Box.view(s, save, env)
  T.eq(v.cells[1].held and v.heldMon == gy and v.card.name == "Gyarados", true,
    "held: its cell shows the dot, the card follows it")

  -- The draw list.
  local list = BoxView.layout(kit, v)
  local icons, dots, held = 0, 0, 0
  for _, d in ipairs(list) do
    if d.call == "icon" and not d.held then icons = icons + 1 end
    if d.call == "icon" and d.held then held = held + 1 end
    if d.rect == BoxView.COLOURS.dot then dots = dots + 1 end
  end
  T.eq(icons .. "/" .. dots .. "/" .. held, "2/24/1",
    "icons for the party and the box, dots for the rest, the held one")
  local pills, moves = 0, 0
  for _, d in ipairs(list) do
    if d.small == "Bite" then moves = moves + 1 end
    if d.rect and d.h == BoxView.TYPE_H and d.y >= BoxView.TYPES_Y then pills = pills + 1 end
  end
  T.eq(pills .. moves, "21", "the card's two type pills and its move")
  for _, d in ipairs(list) do
    if d.small and d.x >= BoxView.CARD_X then
      T.eq(d.y + 7 <= 144, true, "card text inside the screen: " .. d.small)
    end
  end
end

-- ------------------------------------------------------------ PR 2: modes, items, menus

do
  local s = Grid.new({})
  T.eq(s.mode, Grid.MENU, "MENU by default")
  T.eq(Grid.new({}, { mode = Grid.ITEM }).mode, Grid.ITEM, "the last mode when given")
  Grid.nextMode(s)
  T.eq(s.mode, Grid.SWAP, "SELECT: SWAP")
  Grid.nextMode(s)
  T.eq(s.mode, Grid.ITEM, "SELECT: ITEM")
  Grid.nextMode(s)
  T.eq(s.mode, Grid.MENU, "SELECT: back to MENU")
  s.held = { area = "party", slot = 1 }
  T.eq(Grid.nextMode(s), false, "no mode change with a Pokemon in hand")
end

do
  -- WITHDRAW and DEPOSIT targets.
  local save = { party = { mon("A"), mon("B") }, boxes = { { mon("X") }, {} } }
  local s = Grid.new(save)
  T.eq(Grid.withdrawTo(save).slot, 3, "WITHDRAW: the end of the party")
  s.box = 2
  local to = Grid.depositTo(s, Boxes, save)
  T.eq(to.box .. ":" .. to.slot, "2:1", "DEPOSIT: the end of the box shown")
  local full = {}
  for i = 1, 6 do full[i] = mon("P" .. i) end
  save.party = full
  T.eq(select(2, Grid.move(save, Boxes, newMail(), { area = "box", box = 1, slot = 1 }, Grid.withdrawTo(save))),
    "PCString_PartyFull", "WITHDRAW with six: the party is full")
end

do
  -- ITEM mode.
  local Mail = newMail()
  Mail.isMail = function(id) return id == "FLOWER_MAIL" end
  local a = mon("A", 20, { item = "BERRY" })
  local b = mon("B", 20, { item = "LEFTOVERS" })
  local c = mon("C")
  local egg = mon("E", 0, { isEgg = true })
  local m = mon("M", 20, { item = "FLOWER_MAIL" })
  local save = { party = { a, m }, boxes = { { b, c, egg } } }
  local s = Grid.new(save, { mode = Grid.ITEM })
  s.cursor = { area = "box", slot = 2 }
  T.eq(Grid.actItem(s, save, Boxes, Mail), "empty", "nothing to pick up from a Pokemon holding none")
  s.cursor = { area = "party", slot = 1 }
  T.eq(Grid.actItem(s, save, Boxes, Mail), "picked", "the item in hand")
  s.cursor = { area = "box", slot = 2 }
  T.eq(Grid.actItem(s, save, Boxes, Mail), "placed", "onto a Pokemon holding none")
  T.eq(tostring(a.item) .. c.item, "nilBERRY", "it moved")
  s.cursor = { area = "box", slot = 1 }
  Grid.actItem(s, save, Boxes, Mail)
  s.cursor = { area = "box", slot = 2 }
  Grid.actItem(s, save, Boxes, Mail)
  T.eq(b.item .. c.item, "BERRYLEFTOVERS", "onto a Pokemon holding one: they swap")
  s.cursor = { area = "box", slot = 2 }
  Grid.actItem(s, save, Boxes, Mail)
  s.cursor = { area = "box", slot = 3 }
  T.eq(select(2, Grid.actItem(s, save, Boxes, Mail)), "egg", "an Egg holds nothing")
  Grid.cancel(s)
  T.eq(s.heldItem, nil, "B puts the item back")
  s.cursor = { area = "party", slot = 2 }
  T.eq(select(2, Grid.actItem(s, save, Boxes, Mail)), "mail", "a letter is not picked up")
  s.cursor = { area = "box", slot = 1 }
  Grid.actItem(s, save, Boxes, Mail)
  s.cursor = { area = "party", slot = 2 }
  T.eq(select(2, Grid.actItem(s, save, Boxes, Mail)), "mail", "nor knocked off by another item")
  local env = { Boxes = Boxes, boxName = function() return "BOX1" end }
  local v = Box.view(s, save, env)
  T.eq(tostring(v.cells[2].dim) .. tostring(v.cells[3].dim) .. tostring(v.heldItem), "falsetrueBERRY",
    "ITEM: a Pokemon holding nothing is dimmed; the item in hand")
  local list = BoxView.layout(kit, v)
  local pouch = 0
  for _, d in ipairs(list) do if d.glyph == BoxView.POUCH and d.y < BoxView.PARTY_Y then pouch = pouch + 1 end end
  T.eq(pouch >= 1, true, "the item in hand on the cursor's corner")
  local pill
  for _, d in ipairs(list) do if d.small == "Item" then pill = d end end
  T.eq(pill ~= nil, true, "the mode's pill says Item")
end

do
  local rows = Box.menuRows("box")
  T.eq(rows[1].label .. "/" .. rows[#rows].label, "Withdraw/Cancel", "a boxed Pokemon's menu")
  T.eq(Box.menuRows("party")[1].label, "Deposit", "a party Pokemon's menu")
  local b = Box.menuBox(rows)
  T.eq(b.left + b.w, 20, "the menu ends at the screen's right edge")
  T.eq(b.top + b.h, 18, "and its foot")
  T.eq(b.top >= 0 and b.left >= 9, true, "it stays over the card's side")
end

do
  local Screen = require("mods.gleaming_box.src.Screen")
  T.eq(Screen.joinPages({ { "Took BERRY", "from A." }, { "Bye" } }), "Took BERRY\nfrom A.\fBye",
    "a ROM text as one line")
  T.eq(Screen.joinPages("plain"), "plain", "a string is kept")
  T.eq(Screen.eggLabel(3) .. Screen.eggLabel(200), "EggSoonStringEggALotMoreTimeString", "the Egg's lines")
end

-- ------------------------------------------------------------ PR 3: the box's menu

do
  T.eq(Box.menuRows("name")[3].label, "Colour", "the box's menu: Change, Rename, Colour")
  T.eq(#Box.COLOURS, 12, "twelve colours")
  T.eq(Box.colourIndex(nil, 3), 1, "no save data: green")
  T.eq(Box.colourIndex({ ["3"] = 7 }, 3), 7, "a box's colour by its number")
  T.eq(Box.colourIndex({ ["3"] = 99 }, 3), 1, "an unknown colour: green")
  for _, c in ipairs(Box.COLOURS) do
    local lum = 0.299 * c.rgb[1] + 0.587 * c.rgb[2] + 0.114 * c.rgb[3]
    T.eq(lum <= 150, true, c.name .. " is dark enough for the white name")
  end
  T.eq(Box.listOffset(1, 0, 14), 0, "the list's top")
  T.eq(Box.listOffset(7, 0, 14), 2, "scrolled so the row shows")
  T.eq(Box.listOffset(14, 0, 14), 9, "the last five")
  T.eq(Box.listOffset(3, 9, 14), 2, "back up")
  local env = { Boxes = Boxes, boxName = function() return "BOX2" end,
    colourOf = function() return Box.COLOURS[7].rgb end }
  local v = Box.view(Grid.new({}), {}, env)
  local list = BoxView.layout(kit, v)
  local tile
  for _, d in ipairs(list) do if d.rect == Box.COLOURS[7].rgb then tile = d end end
  T.eq(tile ~= nil and tile.x == BoxView.BOX_X, true, "the box's tile in its colour")
end

-- ------------------------------------------------------------ PR 4: the debug rows

do
  local Debug = require("mods.gleaming_box.src.Debug")
  local Mon = {}
  function Mon.new(_, species, level, opts)
    return { species = species, level = level, maxHp = 10, shiny = opts and opts.shiny or false }
  end
  function Mon.stampOT(_, m) m.ot = "GOLD" end
  local boxes = Debug.sample(Mon, {}, {})
  T.eq(#boxes, 3, "three sample boxes")
  T.eq(#boxes[1], #Debug.SAMPLE, "box 1: the sample")
  T.eq(#boxes[1] < 20, true, "box 1 has room")
  T.eq(#boxes[2], 20, "box 2 full")
  T.eq(#boxes[3], 1, "box 3: one Pokemon")
  T.eq(boxes[1][1].shiny and boxes[1][1].item, "LEFTOVERS", "a shiny with an item")
  T.eq(boxes[1][2].isEgg, true, "an Egg second")
  T.eq(boxes[1][3].ot, "GOLD", "the player's own")
  local page
  local api = { addPage = function(p) page = p return true end }
  local opened = {}
  local cleared = false
  Debug.register(api, function(_, o) opened[#opened + 1] = o end, function() cleared = true end)
  local rows = page.rows()
  local labels = {}
  for i, r in ipairs(rows) do labels[i] = r.label end
  T.eq(page.title .. ": " .. table.concat(labels, ", "), "Boxes: Sample boxes, Open boxes, Open on party, Colours",
    "the Boxes tab's rows")
  local said
  local ctx = { game = {}, touch = function() end, say = function(t) said = t end }
  rows[3].action(ctx)
  T.eq(opened[1].party, true, "Open on party: the cursor on the party")
  rows[4].action(ctx)
  T.eq(cleared and said, "Every box green", "Colours: back to green")
end

-- ------------------------------------------------------------ START's BOX row

do
  local Start = require("mods.gleaming_box.src.Start")
  local function list(...)
    local t = {}
    for i, v in ipairs({ ... }) do t[i] = { value = v } end
    return t
  end
  local function values(items)
    local t = {}
    for i, it in ipairs(items) do t[i] = it.value or it.label end
    return table.concat(t, " ")
  end
  local opened
  local open = function(g) opened = g end
  T.eq(values(Start.add(list("pokedex", "pokemon", "pack", "pokegear", "status", "save"), open)),
    "pokedex pokemon pack pokegear BOX status save", "under POKeGEAR")
  T.eq(values(Start.add(list("pokemon", "pack", "status"), open)), "pokemon BOX pack status",
    "no POKeGEAR: under POKeMON")
  T.eq(values(Start.add(list("pack", "status", "save"), open)), "pack status save", "no Pokemon yet: no row")
  T.eq(values(Start.add(list("pokemon", "pack", "quitContest"), open)), "pokemon pack quitContest",
    "the contest: no row")
  local twice = Start.add(Start.add(list("pokemon", "pokegear"), open), open)
  T.eq(#twice, 3, "added once")
  local row = twice[3]
  T.eq(row.icon .. " " .. row.mixedLabel, "box Box", "the phone's box icon, Box in mixed case")
  row.onSelect("game")
  T.eq(opened, "game", "the row opens the boxes")
end

-- ------------------------------------------------------------ FULL BOX NEXT

do
  local Full = require("mods.gleaming_box.src.Full")
  local B = { NUM_BOXES = 14 }
  function B.isFull(save, i) return #(save.boxes[i] or {}) >= 20 end
  function B.setCurrent(save, i) save.currentBox = i return true end
  local function filled(n) local t = {} for i = 1, n do t[i] = i end return t end
  local save = { currentBox = 1, boxes = { filled(20), filled(20), filled(3) } }
  local from, to = Full.advance(B, save)
  T.eq(tostring(from) .. ">" .. tostring(to) .. " " .. save.currentBox, "1>3 3", "a full box: the next with room")
  T.eq(Full.advance(B, save), nil, "room: nothing moves")
  save = { currentBox = 14, boxes = { filled(2) } }
  save.boxes[14] = filled(20)
  to = select(2, Full.advance(B, save))
  T.eq(to, 1, "past the last box: back to the first with room")
  local all = { currentBox = 5, boxes = {} }
  for i = 1, 14 do all.boxes[i] = filled(20) end
  T.eq(Full.advance(B, all), nil, "every box full: nothing moves")
  T.eq(all.currentBox, 5, "and Crystal's refusal stays")
  T.eq(Full.current(B, { currentBox = 99 }), 14, "the current box clamped")
  T.eq(Full.line("was", "Box1", "Box2"), "Box1 was full.\nIt went to Box2.", "the catch went on")
  T.eq(Full.line("now", "Box1", "Box2"), "Box1 is full now.\nNext: Box2.", "the catch filled it")
end

T.finish("gleaming_box")
