-- Gleaming Abilities in the battle's cards (docs/dev/abilities-plan.md,
-- pull request 10).  Only with gleaming_abilities installed and ON; this
-- mod never needs it.
--
--   * The tab: when an ability's line comes up in the message box
--     ("GYARADOS's\nIntimidate!"), a purple tab with the ability's name
--     hangs on that Pokemon's card (under the foe's, over the player's, on
--     the side away from the status badge) while the line and the effect's
--     own lines are read.  The line in the box stays: the tab only says
--     whose it is at a glance.
--   * INFO (START): each card's name bar carries the ability on its right.
--     The player's always; the foe's once it has shown in this battle,
--     "Ability ?" until then.
--
-- Pure apart from `install`: the model is read from the battle screen, the
-- functions answer draw lists in gleaming_ui's format.
local Ability = {}

Ability.COLOUR = { 144, 96, 200 }  -- gleaming_party's Hidden pill
Ability.TAB_H = 11
-- The tab stays for the line and this many lines after it (the effect's
-- own text: "Enemy SNUBBULL's ATTACK fell!").
Ability.AFTER = 2
Ability.UNKNOWN = "Ability ?"
-- The name on INFO's navy bar: a light purple, the tab's colour lifted.
Ability.INFO_INK = { 200, 176, 248 }

-- gleaming_abilities' exports, or nil (set by install).
Ability.mod = nil

-- ------------------------------------------------------------ the tab

-- The tab now on `state`'s `side`, or nil: { id, name }.
function Ability.tab(state, side)
  local t = rawget(state, "gleamingAbilityTab")
  if not t or t.side ~= side then return nil end
  if state.phase == "menu" or state.phase == "moves" then return nil end
  return t
end

-- Notes an event the screen is about to show (BattleState:advanceQueue
-- wrapped).  An ability's line starts a tab; any other line counts down
-- the one shown; a move's line ends it.
function Ability.onEvent(state, event, nameOf)
  if type(event) ~= "table" then return end
  if event.ability and event.abilitySide then
    state.gleamingAbilityTab = { side = event.abilitySide, id = event.ability,
      name = nameOf and nameOf(event.ability) or tostring(event.ability), left = Ability.AFTER }
    return
  end
  local t = rawget(state, "gleamingAbilityTab")
  if not t then return end
  if event.kind == "move" or event.kind == "send" or event.kind == "faint" then
    state.gleamingAbilityTab = nil
  elseif event.text then
    t.left = t.left - 1
    if t.left < 0 then state.gleamingAbilityTab = nil end
  end
end

-- The tab's width for `name`.
function Ability.tabWidth(kit, name)
  return kit.SmallFont.width(name) + 10
end

-- The tab's draw list: `name` from (x, y), with a rim of the card's white.
function Ability.tabList(kit, name, x, y)
  local out = {}
  local C = kit.Palette.COL
  local w = Ability.tabWidth(kit, name)
  out[#out + 1] = { rect = C.paper, x = x - 1, y = y - 1, w = w + 2, h = Ability.TAB_H + 2, r = 5 }
  out[#out + 1] = { rect = Ability.COLOUR, x = x, y = y, w = w, h = Ability.TAB_H, r = 4, abilityTab = name }
  out[#out + 1] = { small = name, x = x + 5, y = y + 2, colour = C.white }
  return out
end

-- Where the tab hangs on a card at (cx, cy) of height `h`: the foe's under
-- its bottom edge, the player's over its top edge, both at the left (the
-- status badge is at the right).
function Ability.tabAt(side, cx, cy, h)
  if side == "enemy" then return cx + 6, cy + h - 2 end
  return cx + 6, cy - Ability.TAB_H + 2
end

-- ------------------------------------------------------------ INFO

-- Whether the foe's ability has shown in this battle.
function Ability.seen(battle, mon)
  local seen = battle and rawget(battle, "gleamingAbilitySeen")
  return seen ~= nil and seen[mon] == true
end

-- The ability to write on `side`'s INFO card, or nil with the mod absent
-- or OFF: the name, or Ability.UNKNOWN for a foe's not shown yet.
function Ability.infoText(battle, side)
  local A = Ability.mod
  if not (A and A.on and A.on()) or not battle then return nil end
  local mon = battle[side]
  if type(mon) ~= "table" then return nil end
  local okId, id = pcall(A.active, battle, mon)
  if not okId then return nil end
  if not id then
    -- Mold Breaker's turn or Neutralizing Gas: the Pokemon's own.
    local okOf, own = pcall(A.of, mon)
    id = okOf and own or nil
  end
  if not id then return nil end
  if side == "enemy" and not Ability.seen(battle, mon) then return Ability.UNKNOWN end
  local okName, name = pcall(A.name, id)
  return okName and name or tostring(id)
end

-- The name on an INFO card's bar, right-aligned to `right`.
function Ability.infoList(kit, text, right, y)
  local C = kit.Palette.COL
  local w = kit.SmallFont.width(text)
  local colour = text == Ability.UNKNOWN and (C.barNote or C.grey) or Ability.INFO_INK
  return { { small = text, x = right - w, y = y + 3, colour = colour, ability = text } }
end

-- ------------------------------------------------------------ install

-- `A` is gleaming_abilities' exports.  The screen's queue is read as it
-- advances (permission engine_internals, as the other wraps here).
function Ability.install(A, Patch)
  if type(A) ~= "table" or type(A.onShown) ~= "function" then return false end
  Ability.mod = A
  A.onShown(function(battle, mon)
    if type(battle) ~= "table" or type(mon) ~= "table" then return end
    local seen = rawget(battle, "gleamingAbilitySeen")
    if not seen then
      seen = setmetatable({}, { __mode = "k" })
      battle.gleamingAbilitySeen = seen
    end
    seen[mon] = true
  end)
  local okB, BattleState = pcall(require, "src.ui.gen2.BattleState")
  if not (okB and type(BattleState) == "table" and type(BattleState.advanceQueue) == "function") then
    return false
  end
  Patch.wrap(BattleState, "advanceQueue", "gleaming_battle.ability", function(original, self, ...)
    local queue = rawget(self, "queue")
    local ok, err = pcall(Ability.onEvent, self, queue and queue[1], A.name)
    if not ok then Ability.failed = tostring(err) end
    return original(self, ...)
  end)
  return true
end

return Ability
