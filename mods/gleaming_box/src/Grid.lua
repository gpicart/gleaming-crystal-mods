-- The box screen's model (docs/dev/dex-dexnav-box-plan.md, gleaming_box
-- PR 1): the cursor on the grid, the party strip and the box's name, and
-- moving a Pokemon between them, over the engine's boxes (Crystal's
-- fourteen of twenty, src/core/gen2/Boxes.lua) and its rules.
--
-- A place is { area = "name" } | { area = "box", slot = 1..20 } |
-- { area = "party", slot = 1..6 }.  The box shown is `state.box` (1..14),
-- which is not Crystal's current box: looking at another box is free, and
-- CHANGE BOX (with its save) stays on the PC's own menu.
--
-- Moving: A on a Pokemon picks it up (`state.held` = the place it came
-- from; it stays in its list until it is put down), A on another place puts
-- it there: on a Pokemon the two swap, on an empty place it goes to the end
-- of that list (the engine's lists have no gaps).  B puts it back.  The
-- rules are Crystal's: a box holds twenty, the party six; the last Pokemon
-- that can fight does not leave the party; a Pokemon holding MAIL does not
-- go into a box.  A Pokemon going into a box is healed and its PP restored
-- (Boxes.enterBox), one coming out is healed (as WITHDRAW).
--
-- Pure: tested without LOVE.  `Boxes` is the engine's module (or a stand-in
-- with the same functions), `Mail` likewise.
local Grid = {}

Grid.COLS, Grid.ROWS = 5, 4
Grid.SLOTS = Grid.COLS * Grid.ROWS
Grid.PARTY = 6
-- Down from the grid's five columns to the party's six cells, and back up
-- (the nearest by their x: the grid's cells are 19 px, the party's 16).
Grid.DOWN_TO_PARTY = { 1, 2, 3, 5, 6 }
Grid.UP_FROM_PARTY = { 1, 2, 3, 4, 4, 5 }

-- ------------------------------------------------------------ the cursor

-- The place after pressing `key` ("up", "down", "left", "right").  Returns
-- the new place, or nil and +1/-1 for left/right on the box's name (the
-- caller changes the box).  `nameCol` is the column the cursor left the
-- grid from, so going up and back down lands where it was.
function Grid.step(place, key, nameCol)
  local area, slot = place.area, place.slot
  if area == "name" then
    if key == "left" then return nil, -1 end
    if key == "right" then return nil, 1 end
    if key == "down" then return { area = "box", slot = nameCol or 1 } end
    if key == "up" then return { area = "party", slot = Grid.DOWN_TO_PARTY[nameCol or 1] } end
    return place
  end
  if area == "party" then
    if key == "left" then return { area = "party", slot = (slot - 2) % Grid.PARTY + 1 } end
    if key == "right" then return { area = "party", slot = slot % Grid.PARTY + 1 } end
    local col = Grid.UP_FROM_PARTY[slot]
    if key == "up" then return { area = "box", slot = (Grid.ROWS - 1) * Grid.COLS + col } end
    if key == "down" then return { area = "name", col = col } end
    return place
  end
  local col = (slot - 1) % Grid.COLS + 1
  local row = math.floor((slot - 1) / Grid.COLS) + 1
  if key == "left" then col = (col - 2) % Grid.COLS + 1
  elseif key == "right" then col = col % Grid.COLS + 1
  elseif key == "up" then
    if row == 1 then return { area = "name", col = col } end
    row = row - 1
  elseif key == "down" then
    if row == Grid.ROWS then return { area = "party", slot = Grid.DOWN_TO_PARTY[col] } end
    row = row + 1
  end
  return { area = "box", slot = (row - 1) * Grid.COLS + col }
end

-- The next box, wrapping 1..n.
function Grid.stepBox(box, delta, n)
  n = n or 14
  return (box - 1 + delta) % n + 1
end

function Grid.same(a, b)
  if not (a and b) or a.area ~= b.area then return false end
  if a.area == "name" then return true end
  return a.slot == b.slot and (a.box or 0) == (b.box or 0)
end

-- ------------------------------------------------------------ the lists

-- The list a place stands in: the party, or box `place.box`.
function Grid.listOf(save, Boxes, place)
  if place.area == "party" then
    save.party = save.party or {}
    return save.party
  end
  return Boxes.box(save, place.box)
end

function Grid.monAt(save, Boxes, place)
  if not place or place.area == "name" then return nil end
  return Grid.listOf(save, Boxes, place)[place.slot]
end

local function canFight(mon)
  return mon and not mon.isEgg and (mon.hp or 0) > 0
end

-- Would the party still have a Pokemon that can fight after `leaving` (a
-- party slot) goes, and `coming` (a boxed Pokemon, healed on the way)
-- comes in?
function Grid.partyStillFights(party, leaving, coming)
  if coming and not coming.isEgg then return true end
  for i, mon in ipairs(party or {}) do
    if i ~= leaving and canFight(mon) then return true end
  end
  return false
end

-- A boxed Pokemon joining the party: WITHDRAW's heal (status cleared, HP
-- full, an Egg's 0).
function Grid.enterParty(mon)
  mon.status, mon.statusTurns = nil, nil
  if mon.isEgg then mon.hp = 0 else mon.hp = mon.maxHp or mon.hp end
  return mon
end

-- Can the Pokemon at `from` go to `to`?  Returns true, or false and the
-- reason (the engine's Boxes reason keys, shown with Boxes.reasonText).
function Grid.canMove(save, Boxes, Mail, from, to)
  local mon = Grid.monAt(save, Boxes, from)
  if not mon then return false, "There is no POKéMON there." end
  if to.area == "name" then return false, "nowhere" end
  local target = Grid.monAt(save, Boxes, to)
  if from.area == "party" and to.area == "box" then
    if Mail.monHoldsMail(mon) then return false, "PCString_RemoveMail" end
    if not Grid.partyStillFights(save.party, from.slot, target) then return false, "PCString_NoMoreUsablePKMN" end
  elseif from.area == "box" and to.area == "party" then
    -- The party's Pokemon that goes into the box in exchange.
    if target and Mail.monHoldsMail(target) then return false, "PCString_RemoveMail" end
    if target and not Grid.partyStillFights(save.party, to.slot, mon) then
      return false, "PCString_NoMoreUsablePKMN"
    end
  end
  if not target then
    local list = Grid.listOf(save, Boxes, to)
    local cap = to.area == "party" and Grid.PARTY or Grid.SLOTS
    local sameList = from.area == to.area and (from.box or 0) == (to.box or 0)
    if not sameList and #list >= cap then
      return false, to.area == "party" and "PCString_PartyFull" or "PCString_BoxFull"
    end
  end
  return true
end

-- Moves the party's slot `a` to `b`, the ones between shifting by one,
-- their letters with them (sPartyMail is keyed by slot).
local function shiftParty(save, Mail, a, b)
  local step = b > a and 1 or -1
  for i = a, b - step, step do
    save.party[i], save.party[i + step] = save.party[i + step], save.party[i]
    Mail.swapSlots(save, i, i + step)
  end
end

-- Puts the Pokemon at `from` at `to`.  `data` is the game's data (for the
-- PP a Pokemon going into a box gets back).  Returns true and where the
-- Pokemon now is (a place), or false and the reason.
function Grid.move(save, Boxes, Mail, from, to, data)
  local ok, reason = Grid.canMove(save, Boxes, Mail, from, to)
  if not ok then return false, reason end
  local src = Grid.listOf(save, Boxes, from)
  local dst = Grid.listOf(save, Boxes, to)
  local mon, target = src[from.slot], dst[to.slot]
  local function arrive(m, area)
    if area == "box" and from.area ~= to.area then Boxes.enterBox(m, data)
    elseif area == "party" and from.area ~= to.area then Grid.enterParty(m) end
  end
  if target then
    -- A swap: each takes the other's place.
    if src == dst then
      if from.area == "party" then
        save.party[from.slot], save.party[to.slot] = target, mon
        Mail.swapSlots(save, from.slot, to.slot)
      else
        src[from.slot], src[to.slot] = target, mon
      end
    else
      src[from.slot], dst[to.slot] = target, mon
      arrive(mon, to.area)
      arrive(target, from.area)
    end
    return true, to
  end
  -- To the end of the list.
  if src == dst then
    local last = #src
    if from.area == "party" then shiftParty(save, Mail, from.slot, last)
    else table.insert(src, table.remove(src, from.slot)) end
    return true, { area = to.area, box = to.box, slot = last }
  end
  table.remove(src, from.slot)
  if from.area == "party" then Mail.removeSlot(save, from.slot) end
  dst[#dst + 1] = mon
  arrive(mon, to.area)
  return true, { area = to.area, box = to.box, slot = #dst }
end

-- ------------------------------------------------------------ the modes

-- SELECT's three modes (Gleaming Crystal's): MENU opens a Pokemon's menu
-- on A, SWAP picks it up at once, ITEM picks up its held item.
Grid.MENU, Grid.SWAP, Grid.ITEM = 0, 1, 2
Grid.MODES = 3

-- SELECT: the next mode.  Not while something is in hand.
function Grid.nextMode(state)
  if state.held or state.heldItem then return false end
  state.mode = ((state.mode or Grid.MENU) + 1) % Grid.MODES
  return true
end

-- The menu's WITHDRAW and DEPOSIT: to the end of the party, to the end of
-- the box shown.
function Grid.withdrawTo(save)
  return { area = "party", slot = #((save and save.party) or {}) + 1 }
end
function Grid.depositTo(state, Boxes, save)
  return { area = "box", box = state.box, slot = #Boxes.box(save, state.box) + 1 }
end

-- ------------------------------------------------------------ items

local function holds(mon)
  return mon and mon.item and mon.item ~= "" and mon.item ~= "NO_ITEM" and mon.item ~= 0
end
Grid.holds = holds

-- Can the item held by the Pokemon at `from` go to the Pokemon at `to`?
-- Returns true, or false and a reason: "egg" (an Egg holds nothing), "mail"
-- (a letter only moves through the party's MAIL), "none" (nothing there).
function Grid.canMoveItem(save, Boxes, Mail, from, to)
  local a = Grid.monAt(save, Boxes, from)
  local b = to and Grid.monAt(save, Boxes, to)
  if not (a and holds(a)) then return false, "none" end
  if Mail.isMail(a.item) then return false, "mail" end
  if not b then return false, "none" end
  if b.isEgg then return false, "egg" end
  if holds(b) and Mail.isMail(b.item) then return false, "mail" end
  return true
end

-- The item of the Pokemon at `from` onto the Pokemon at `to`; theirs (if
-- any) goes back the other way.
function Grid.moveItem(save, Boxes, Mail, from, to)
  local ok, why = Grid.canMoveItem(save, Boxes, Mail, from, to)
  if not ok then return false, why end
  local a, b = Grid.monAt(save, Boxes, from), Grid.monAt(save, Boxes, to)
  a.item, b.item = b.item, a.item
  return true
end

-- A in ITEM mode: picks up the item, or puts it down.  Returns "picked",
-- "placed", "back", "empty" (no item there) or "refused" and the reason.
function Grid.actItem(state, save, Boxes, Mail)
  local here = Grid.at(state)
  if here.area == "name" then return "empty" end
  if not state.heldItem then
    local mon = Grid.monAt(save, Boxes, here)
    if not holds(mon) then return "empty" end
    if Mail.isMail(mon.item) then return "refused", "mail" end
    state.heldItem = here
    return "picked"
  end
  if Grid.same(state.heldItem, here) then
    state.heldItem = nil
    return "back"
  end
  local ok, why = Grid.moveItem(save, Boxes, Mail, state.heldItem, here)
  if not ok then return "refused", why end
  state.heldItem = nil
  return "placed"
end

-- ------------------------------------------------------------ the state

-- A new screen state over `save`: the box shown is Crystal's current one,
-- the cursor on its first cell (or the party's first, `opts.party`).
function Grid.new(save, opts)
  opts = opts or {}
  local box = (save and save.currentBox) or 1
  local s = { box = box, held = nil, heldItem = nil, nameCol = 1, mode = opts.mode or Grid.MENU }
  s.cursor = opts.party and { area = "party", slot = 1 } or { area = "box", slot = 1 }
  return s
end

-- The cursor's place with the box filled in (what Grid.move takes).
function Grid.at(state, place)
  place = place or state.cursor
  local out = { area = place.area, slot = place.slot, box = place.area == "box" and state.box or nil }
  return out
end

-- Moves the cursor.  Returns "box" when the box changed, "moved" when the
-- cursor moved, or nil.
function Grid.press(state, key, nBoxes)
  local next, delta = Grid.step(state.cursor, key, state.nameCol)
  if delta then
    state.box = Grid.stepBox(state.box, delta, nBoxes)
    return "box"
  end
  if state.cursor.area == "box" then state.nameCol = (state.cursor.slot - 1) % Grid.COLS + 1 end
  if next.area == "name" then state.nameCol = next.col or state.nameCol end
  state.cursor = next
  return "moved"
end

-- A: picks up, or puts down.  Returns "picked", "placed" (and the new
-- place), "back" (put back where it was), "empty" (nothing to pick up),
-- "name" (A on the box's name), or "refused" and the reason.
function Grid.act(state, save, Boxes, Mail, data)
  local here = Grid.at(state)
  if here.area == "name" then
    if state.held then return "refused", "nowhere" end
    return "name"
  end
  if not state.held then
    if not Grid.monAt(save, Boxes, here) then return "empty" end
    state.held = here
    return "picked"
  end
  if Grid.same(state.held, here) then
    state.held = nil
    return "back"
  end
  local ok, result = Grid.move(save, Boxes, Mail, state.held, here, data)
  if not ok then return "refused", result end
  state.held = nil
  -- The cursor follows the Pokemon when it went to the end of a list.
  if result.area == state.cursor.area then state.cursor = { area = result.area, slot = result.slot } end
  return "placed", result
end

-- B: puts the held Pokemon (or item) back.  Returns true when there was one.
function Grid.cancel(state)
  if not (state.held or state.heldItem) then return false end
  state.held, state.heldItem = nil, nil
  return true
end

return Grid
