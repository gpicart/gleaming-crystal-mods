-- The phone call about the strongest battle items (docs/dev/items-plan.md,
-- pull request 4): on HARD or ULTRA, with Gleaming Items installed, once
-- the player has six badges (Johto's and Kanto's together), Goldenrod 3F,
-- Celadon 5F and the Indigo Plateau sell them (src/Marts.lua).  Said once
-- in a save, by Laser when Gleaming Rivals gave his number, else by Elm.
--
--   MartCall.due(difficultyRaised, badges, hasItems, told)  true or false
--   MartCall.who(holds, laserIndex)  { key, contact, lines }, or nil
--   MartCall.script(who)  rows, { key = text }
--
-- Pure.
local MartCall = {}

MartCall.KEY = "gleaming_difficulty:call"
MartCall.ID = "battle_items"
MartCall.BADGES = 6
-- Steps between two tries (and after a call), as Gleaming Moveset's.
MartCall.GAP = 64
-- Crystal's PHONE_ELM.
MartCall.ELM = 4

-- \n the second line, \v a scroll, \f a new box; 18 glyphs a line.
MartCall.LINES = {
  laser = "It's LASER.\fSix BADGES, huh?\nNot bad.\fGOLDENROD DEPT.\nSTORE's 3rd floor\vsells new battle\vitems now.\f"
    .. "CHOICE items, a\nLIFE ORB... I\vbought some. You\vshould too.",
  elm = "Hello, {PLAYER}?\nIt's PROF.ELM.\fSix BADGES! Your\nbattles are\vgetting tough.\f"
    .. "GOLDENROD DEPT.\nSTORE's 3rd floor\vsells new battle\vitems now.\fCELADON's and the\nPLATEAU's too!",
}

function MartCall.due(raised, badges, hasItems, told)
  return raised == true and hasItems == true and (tonumber(badges) or 0) >= MartCall.BADGES
    and not (type(told) == "table" and told[MartCall.ID])
end

-- `holds(key)`: whether "laser" or "elm" can call.
function MartCall.who(holds, laserIndex)
  if laserIndex and holds("laser") then return { key = "laser", contact = laserIndex, lines = MartCall.LINES.laser } end
  if holds("elm") then return { key = "elm", contact = MartCall.ELM, lines = MartCall.LINES.elm } end
  return nil
end

function MartCall.script(who)
  local key = ("%s:%s:%s"):format(MartCall.KEY, MartCall.ID, who.key)
  return { { op = "writetext", text = key }, { op = "end" } }, { [key] = who.lines }
end

return MartCall
