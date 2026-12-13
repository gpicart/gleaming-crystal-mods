-- The BP shop's clerk in Crystal's Battle Tower lobby
-- (docs/dev/frontier-plan.md, pull request 1): at the end of the right-hand
-- counter, beside the PC, facing the room.  Talk to her: your points, then a
-- menu of the shelves (src/Shop.lua); a shelf opens its buy list, and B
-- brings the menu back.
local Clerk = {}

Clerk.MAP = "BATTLE_TOWER_1F"
-- Crystal's lobby: the counter is x 4-10 on row 6 and the PC at x 11;
-- (12, 6) is the free floor right of the PC.  Talked to from (12, 7).
Clerk.NPC = { x = 12, y = 6, movement = 6 } -- SPRITEMOVEDATA_STANDING_DOWN
Clerk.SPRITES = { "SPRITE_CLERK", "SPRITE_RECEPTIONIST" }

local function page(a, b) return { a, b } end

-- 18 glyphs a line.
Clerk.TEXT = {
  -- {BP} is the count, written "34 BP".
  welcome = "Welcome to the BP\nEXCHANGE CORNER!\fYou have {BP}.\nWhat'll it be?",
  again = "You have {BP}.\nAnything else?",
  bye = "Come back with\nmore BP!",
}
Clerk.page = page

-- The shelves' menu: the extracted MenuHeader's shape (the engine's
-- ScriptMenu), top left like Crystal's prize counters, with a cursor.
function Clerk.header(labels)
  local items = {}
  for i, l in ipairs(labels) do items[i] = l end
  items[#items + 1] = "CANCEL"
  local width = 0
  for _, l in ipairs(items) do width = math.max(width, #l) end
  return {
    left = 0, top = 0, right = width + 3, bottom = #items * 2 + 1,
    dataFlags = 0x80, -- STATICMENU_CURSOR
    cursor = 1, items = items,
  }
end

function Clerk.say(body, points)
  return (body:gsub("{BP}", points))
end

return Clerk
