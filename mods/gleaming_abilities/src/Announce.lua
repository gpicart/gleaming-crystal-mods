-- The battle's line when an ability does something (docs/dev/
-- abilities-plan.md, pull request 2): Crystal's text box, two lines,
--
--   Enemy GYARADOS's
--   Intimidate!
--
-- then the effect's own text (Crystal's "ATTACK fell!" and the like).
-- Abilities that only change a number say nothing, as in the later games.
--
-- `onShown(fn)` lets a HUD that draws the announcement its own way know:
-- fn(battle, mon, id) is called as the line is queued; the line goes in the
-- box all the same.  The event carries the ability (`ability`) and whose
-- it is (`abilitySide`, "player" or "enemy"), for a HUD that reads the
-- screen's queue (gleaming_battle's tab).
local Announce = {}

Announce.LABEL = "GleamingAbilityText"
Announce.TEXT = {
  [Announce.LABEL] = "{USER}'s\n{STRBUF}!{PROMPT}",
  GleamingAbilityAttackKeptText = "Its ATTACK was\nnot lowered!{PROMPT}",
}

Announce.listeners = {}
Announce.shown = 0

function Announce.register(romText)
  for label, line in pairs(Announce.TEXT) do romText:register(label, line) end
end

function Announce.onShown(fn)
  if type(fn) == "function" then Announce.listeners[#Announce.listeners + 1] = fn end
end

-- Queues "<battler>'s <Ability>!" on an engine battle.  `name` is the
-- ability's name in mixed case.
function Announce.say(battle, mon, id, name)
  Announce.shown = Announce.shown + 1
  local side = type(battle.sideOf) == "function" and battle:sideOf(mon) or nil
  battle:emit({ kind = "message", ability = id, abilitySide = side,
    text = battle:romText(Announce.LABEL, mon, nil, name or id) })
  for _, fn in ipairs(Announce.listeners) do pcall(fn, battle, mon, id) end
end

return Announce
