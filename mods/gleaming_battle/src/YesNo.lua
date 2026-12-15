-- The battle's YES/NO questions at the right as a card in 3D ("Delete an
-- older move?", "Stop learning ...?", "Give a nickname?").
--
-- Crystal draws that box inside the battle's bottom (YesNoBox at tile 14,7)
-- and the voxel mod lays the bottom under the HP boxes: in 3D this mod's
-- player card sits right over it and hid it.  So while a question stands,
-- Crystal's box is left out of that bottom and this card is drawn after
-- the others, at the right above the player card, with the battle screen's
-- own answer (YES on top, the cursor where the screen has it).
-- OfferSwitch's box ("Will you switch?", "Use next Pokemon?") is at the
-- left (1,7), clear of the cards: Crystal's own stays there.
local Names = require((...):gsub("YesNo$", "Names"))

local YesNo = {}

YesNo.W, YesNo.H, YesNo.ROW_H = 44, 26, 11
YesNo.CURSOR = { "#...", "##..", "###.", "####", "###.", "##..", "#..." }

-- The questions, by the battle screen's phase, and the screen's field with
-- the cursor's row (1 = YES, 2 = NO).
YesNo.PHASES = {
  ["ask-forget"] = "forgetChoice",
  ["stop-learning"] = "forgetChoice",
  ["ask-nickname"] = "nicknameIndex",
}

-- The question up on `state` now, as Crystal's bottom draws it (the text
-- printed, the box up): { index = 1 or 2 }, or nil.
function YesNo.asking(state)
  local field = YesNo.PHASES[state.phase]
  if not field or state.captureScreen then return nil end
  if (state.messageTimer or 0) > 0 then return nil end
  if state.bottomUIVisible and not state:bottomUIVisible() then return nil end
  return { index = state[field] == 1 and 1 or 2 }
end

-- The labels, from the ROM as Crystal's box prints them, in mixed case.
function YesNo.labels(state)
  local function rom(key, fallback)
    local ok, text = pcall(state.rom, state, key)
    return Names.mixedCase((ok and type(text) == "string" and text ~= "") and text or fallback)
  end
  return { rom("YesNoMenuHeader.MenuData#1", "YES"), rom("YesNoMenuHeader.MenuData#2", "NO") }
end

-- The card's draw list at (x, y): the two rows, the picked one highlighted
-- with the cursor, as the move box picks its row.
function YesNo.card(kit, labels, index, x, y)
  local out = {}
  local C = kit.Palette.COL
  kit.Draw.card(out, x, y, YesNo.W, YesNo.H)
  for i = 1, 2 do
    local ry = y + 2 + (i - 1) * YesNo.ROW_H
    local paper = C.paper
    if i == index then
      paper = C.picked
      out[#out + 1] = { rect = paper, x = x + 1, y = ry, w = YesNo.W - 2, h = YesNo.ROW_H, row = i }
      out[#out + 1] = { glyph = YesNo.CURSOR, x = x + 5, y = ry + 2, colour = C.ink, cursor = i }
    end
    out[#out + 1] = { call = "text", text = tostring(labels[i] or ""), x = x + 12, y = ry + 2, paper = paper,
      ink = C.ink, label = i }
  end
  return out
end

-- Whether a Chrome call at tile (tx, ty) belongs to Crystal's YesNoBox at
-- (14,7) (14 + the extra columns of a wide frame): its 6x5 box, YES and NO
-- at rows 8 and 10 from column 16, the cursor at column 15.
function YesNo.isCrystalBox(tx, ty, tw, th)
  return tx >= 14 and ty == 7 and tw == 6 and th == 5
end
function YesNo.isCrystalRow(tx, ty)
  return tx >= 15 and (ty == 8 or ty == 10)
end

-- Runs `fn` (the voxel mod's draw) with Crystal's YesNoBox left out of the
-- battle's bottom: under the player card its edge still showed, glass and
-- all.  Answers `fn`'s first result; Chrome is always put back.
function YesNo.withoutCrystalBox(Chrome, fn, ...)
  local box, print, cursor = Chrome.box, Chrome.printThrough, Chrome.cursorThrough
  Chrome.box = function(tx, ty, tw, th, ...)
    if YesNo.isCrystalBox(tx, ty, tw, th) then return end
    return box(tx, ty, tw, th, ...)
  end
  Chrome.printThrough = function(text, tx, ty, ...)
    if YesNo.isCrystalRow(tx, ty) then return 0 end
    return print(text, tx, ty, ...)
  end
  Chrome.cursorThrough = function(tx, ty, ...)
    if YesNo.isCrystalRow(tx, ty) then return end
    return cursor(tx, ty, ...)
  end
  local ok, result = pcall(fn, ...)
  Chrome.box, Chrome.printThrough, Chrome.cursorThrough = box, print, cursor
  if not ok then error(result, 0) end
  return result
end

-- Where the card goes in a frame `L` (Cards.layout): right-aligned with the
-- player card, `gap` above it.
function YesNo.at(L, cardW, gap)
  local p = L.player
  return { x = p.x + cardW - YesNo.W, y = p.y - gap - YesNo.H }
end

return YesNo
