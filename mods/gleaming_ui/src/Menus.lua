-- Every menu in a box with Gleaming's highlight and its rows in mixed case
-- (docs/dev/screens-rest-plan.md, decision 4: MENUS).
--
-- Crystal's box menus (a script's menu, the PC's, GIVE / TAKE, the mail's,
-- Buena's, the Battle Tower's, the elevator, DECORATION, the Day-Care's and
-- the trades' YES / NO) are all drawn the same way: Chrome.box, then the
-- rows with Chrome.print and the arrow with Chrome.cursor, in any order.
-- While one of those screens draws, this holds back what goes into each
-- box and, when the box is done (the next box, or the end of the screen's
-- draw), draws it again in this order:
--   * the yellow highlight YES / NO has, on the cursor's row, across the
--     box (or as far as the next column of a two-column menu);
--   * the rows: every print in the cursor's column in mixed case ("WITHDRAW
--     ITEM" -> "Withdraw item"... see Menus.label), the rest as it came;
--     the highlighted row's text in plain ink, with no paper behind it;
--   * the arrow, in plain ink.
-- A box with no arrow (the text box under a menu) is drawn as it came: the
-- game's lines are not touched.  MENUS CRYSTAL draws every one as Crystal
-- does.
--
-- Pure but for the LOVE section.
local here = tostring(...):gsub("Menus$", "")
local Palette = require(here .. "Palette")

local Menus = {}
local unpack = unpack or table.unpack -- luacheck: ignore 143

Menus.HIGHLIGHT = Palette.COL.picked

-- Words that stay in capitals.
Menus.KEEP = { PC = true, HP = true, PP = true, TM = true, HM = true, ID = true, OT = true,
  EXP = false, BP = true, NPC = true, OK = true }
-- Words spelt another way: PKMN is Pokémon where it fits.
Menus.SPELL = { { "%f[%a]PKMN%f[%A]", "Pok\195\169mon" }, { "<PK><MN>", "Pok\195\169mon" } }

local function hasLower(word)
  return word:gsub("\195\169", ""):find("%l") ~= nil
end

-- One word in mixed case: "WITHDRAW" -> "Withdraw", "OAK's" -> "Oak's";
-- a word with lower case already in it ("Kris") or one of Menus.KEEP stays.
function Menus.word(word)
  local base, tail = word:match("^(.-)('[Ss])$")
  base, tail = base or word, tail and tail:lower() or ""
  if base == "" then return word end
  if Menus.KEEP[base] then return base .. tail end
  if hasLower(base) then return word end
  if #base <= 1 then return base .. tail end
  -- A word with a digit (B1F, BOX1, 5F) stays as it is.
  if base:find("%d") then return base .. tail end
  return base:sub(1, 1) .. base:sub(2):lower() .. tail
end

-- A row's label in mixed case, as Gleaming writes its menus: every word as
-- Menus.word, and PKMN as Pokémon when the row has room for it (`room`, in
-- tiles; no room given means always).
function Menus.label(text, room)
  if type(text) ~= "string" or text == "" then return text end
  local out = text
  for _, spell in ipairs(Menus.SPELL) do
    local spelt = out:gsub(spell[1], spell[2])
    if spelt ~= out and (not room or Menus.glyphs(Menus.plain(spelt)) <= room) then out = spelt end
  end
  -- The game's <TOKENS> (a ligature, a name) stay as they are.
  local parts = {}
  local at = 1
  while true do
    local a, b = out:find("<[^<>]*>", at)
    local chunk = out:sub(at, (a or 0) - 1)
    if not a then chunk = out:sub(at) end
    parts[#parts + 1] = (chunk:gsub("[%a\128-\255']+", Menus.word))
    if not a then break end
    parts[#parts + 1] = out:sub(a, b)
    at = b + 1
  end
  return table.concat(parts)
end

-- A string with each <TOKEN> as one glyph's worth ("#"), to count.
function Menus.plain(s)
  return (tostring(s or ""):gsub("<[^<>]*>", "#"))
end

-- Glyphs in a string (a two-byte letter is one).
function Menus.glyphs(s)
  local _, n = tostring(s or ""):gsub("[^\128-\191]", "")
  return n
end

-- The highlight for a box at tiles (bx, by, bw, bh) with the arrow at tile
-- (cx, cy): x, y, w, h in pixels.  Across the box as YES / NO's is
-- (Speaker.highlightRect); `stop`, a tile column, ends it before the next
-- column of a menu laid out in two.
function Menus.highlightRect(box, cx, cy, stop)
  local x = box.x * 8 + 5
  local right = (box.x + box.w) * 8 - 7
  if cx * 8 - 3 > x and stop then x = cx * 8 - 3 end
  if stop then right = math.min(right, stop * 8 - 2) end
  return x, cy * 8 - 2, right - x, 12
end

-- Whether tile (cx, cy) is inside box { x, y, w, h }.
function Menus.inside(box, cx, cy)
  return box and cx >= box.x and cx < box.x + box.w and cy >= box.y and cy < box.y + box.h
end

-- What to draw for one box's held-back prints and arrow: { rect | nil,
-- rows = { { print, label = text or nil, plain = bool } }, cursor }.
-- `prints` are { text, tx, ty } in the order they came; `cursor` { tx, ty }
-- or nil.  Pure, for the tests.
function Menus.plan(box, prints, cursor, opts)
  opts = opts or {}
  local out = { rows = {}, cursor = cursor }
  if not (cursor and Menus.inside(box, cursor.tx, cursor.ty)) then
    out.cursor = nil
    for i, p in ipairs(prints) do out.rows[i] = { print = p } end
    return out
  end
  local column = cursor.tx + 1
  -- A second column of rows on the cursor's row (a 2D menu): the highlight
  -- stops before it.
  local stop = nil
  if opts.columns then
    for _, p in ipairs(prints) do
      if p.ty == cursor.ty and p.tx > column and (not stop or p.tx < stop) then
        local gap = p.tx - (column + Menus.glyphs(p.text))
        if gap >= 1 then stop = p.tx - 1 end
      end
    end
  end
  out.rect = { Menus.highlightRect(box, cursor.tx, cursor.ty, stop) }
  local right = box.x + box.w - 1
  for i, p in ipairs(prints) do
    local row = { print = p, plain = p.ty == cursor.ty }
    if p.tx == column and type(p.text) == "string" then
      row.label = Menus.label(p.text, right - p.tx)
    end
    out.rows[i] = row
  end
  return out
end

-- ------------------------------------------------------------ LOVE

local function setColour(c)
  love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
end

local function rounded(x, y, w, h)
  local G = love.graphics
  G.rectangle("fill", x + 2, y, w - 4, 1)
  G.rectangle("fill", x + 1, y + 1, w - 2, 1)
  G.rectangle("fill", x, y + 2, w, h - 4)
  G.rectangle("fill", x + 1, y + h - 2, w - 2, 1)
  G.rectangle("fill", x + 2, y + h - 1, w - 4, 1)
end

function Menus.drawHighlight(x, y, w, h)
  if w < 4 then return end
  local G = love.graphics
  local shader = G.getShader and G.getShader() or nil
  if shader then G.setShader() end
  setColour(Menus.HIGHLIGHT)
  rounded(x, y, w, h)
  if shader then G.setShader(shader) end
  Menus.highlights = (Menus.highlights or 0) + 1
end

-- ------------------------------------------------------------ the patches

-- The screens whose draw is a menu in boxes, by their engine module and the
-- method that draws them.  START, the bag, the marts, the party, the boxes,
-- the Pokedex and the rest have their own Gleaming screens.
Menus.SCREENS = {
  { "src.ui.gen2.ScriptMenu", "drawPanel", columns = true },
  { "src.ui.gen2.CenterPcMenu", "drawPanel" },
  { "src.ui.gen2.PcMenu", "drawPanel" },
  { "src.ui.gen2.ItemPcMenu", "drawPanel" },
  { "src.ui.gen2.HeldItemMenu", "drawPanel" },
  { "src.ui.gen2.MailMenu", "drawPanel" },
  { "src.ui.gen2.MailboxMenu", "drawPanel" },
  { "src.ui.gen2.BuenaPassword", "drawPanel" },
  { "src.ui.gen2.BattleTowerMenu", "drawPanel" },
  { "src.ui.gen2.ElevatorMenu", "drawPanel" },
  { "src.ui.gen2.DecorationMenu", "drawPanel" },
  { "src.ui.gen2.DayCareMenu", "drawPanel" },
  { "src.ui.gen2.TradeMenu", "draw" },
  { "src.ui.gen2.ContestMenu", "drawPanel" },
  { "src.ui.gen2.MoveDeleter", "draw" },
}

-- The box being drawn and what went into it, while a screen of
-- Menus.SCREENS draws (nil otherwise).
local scope = nil
local engine = nil

local function flush()
  local s = scope
  if not (s and s.box) then return end
  local box, prints, cursor = s.box, s.prints, s.cursor
  s.box, s.prints, s.cursor = nil, {}, nil
  local plan = Menus.plan(box, prints, cursor, { columns = s.columns })
  local Font = engine.Font
  if plan.rect then pcall(Menus.drawHighlight, plan.rect[1], plan.rect[2], plan.rect[3], plan.rect[4]) end
  for _, row in ipairs(plan.rows) do
    local p = row.print
    if row.plain and type(row.label or p.text) == "string" then
      love.graphics.setColor(0, 0, 0, 1)
      local text = row.label or p.text
      local x = p.right and (p.tx * 8 - Font.width(text)) or p.tx * 8
      Font.draw(text, x, p.ty * 8)
    else
      local args = p.args
      if row.label then
        args = { unpack(p.args) }
        args[1] = row.label
      end
      p.fn(unpack(args, 1, p.n))
    end
  end
  if plan.cursor then
    love.graphics.setColor(0, 0, 0, 1)
    Font.drawCode(cursor.hollow and engine.Chrome.CURSOR_HOLLOW or engine.Chrome.CURSOR, cursor.tx * 8, cursor.ty * 8)
  elseif cursor then
    cursor.fn(unpack(cursor.args, 1, cursor.n))
  end
  love.graphics.setColor(0, 0, 0, 1)
end

-- Runs `draw` with the boxes it draws held back and redrawn (flush).
function Menus.within(draw, columns, ...)
  if scope then return draw(...) end
  scope = { prints = {}, columns = columns }
  local ok, a, b = pcall(draw, ...)
  local okFlush, err = pcall(flush)
  scope = nil
  if not ok then error(a, 0) end
  if not okFlush and Menus.log then Menus.log("menus: %s", tostring(err)) end
  return a, b
end

-- `engine`: Chrome, Font.  `on()` says whether MENUS is GLEAMING.  The
-- screens are found by name; one missing is skipped with a line in the log.
function Menus.install(Patch, eng, on, screens)
  engine = eng
  local Chrome = eng.Chrome
  local function holding() return scope ~= nil end
  local function box()
    return function(fn, tx, ty, tw, th, ...)
      if not holding() then return fn(tx, ty, tw, th, ...) end
      pcall(flush)
      -- Chrome.box calls paletteBox: the outer call is the box.
      if scope.inBox then return fn(tx, ty, tw, th, ...) end
      scope.inBox = true
      local ok, a = pcall(fn, tx, ty, tw, th, ...)
      scope.inBox = false
      if not ok then error(a, 0) end
      scope.box = { x = tx, y = ty, w = tw, h = th }
      scope.prints = {}
      scope.cursor = nil
      return a
    end
  end
  Patch.wrap(Chrome, "paletteBox", "gleaming_ui.menus", box())
  Patch.wrap(Chrome, "box", "gleaming_ui.menus", box())
  Patch.wrap(Chrome, "textbox", "gleaming_ui.menus", function(fn, tx, ty, iw, ih, ...)
    -- An interior width / height: the box is two more each way.
    if not holding() then return fn(tx, ty, iw, ih, ...) end
    pcall(flush)
    scope.inBox = true
    local ok, a = pcall(fn, tx, ty, iw, ih, ...)
    scope.inBox = false
    if not ok then error(a, 0) end
    scope.box = { x = tx, y = ty, w = iw + 2, h = ih + 2 }
    scope.prints, scope.cursor = {}, nil
    return a
  end)

  local function held(right)
    return function(fn, text, tx, ty, ...)
      if not (holding() and scope.box and not scope.inPrint) then return fn(text, tx, ty, ...) end
      local n = select("#", ...) + 3
      local p = { text = text, tx = tx, ty = ty, right = right, args = { text, tx, ty, ... }, n = n }
      p.fn = function(...)
        scope.inPrint = true
        local ok, err = pcall(fn, ...)
        scope.inPrint = false
        if not ok then error(err, 0) end
      end
      scope.prints[#scope.prints + 1] = p
    end
  end
  -- Chrome.print goes through printThrough: only the outer call is held.
  Patch.wrap(Chrome, "print", "gleaming_ui.menus", held(false))
  Patch.wrap(Chrome, "printThrough", "gleaming_ui.menus", held(false))
  Patch.wrap(Chrome, "printRight", "gleaming_ui.menus", held(true))
  Patch.wrap(Chrome, "printRightThrough", "gleaming_ui.menus", held(true))

  -- The arrow of the box being drawn (not a hollow one): held back.
  local function arrow(fn, tx, ty, ...)
    if not (holding() and scope.box and not scope.inPrint) or not Menus.inside(scope.box, tx, ty) then
      return fn(tx, ty, ...)
    end
    scope.cursor = { tx = tx, ty = ty, args = { tx, ty, ... }, n = 2 + select("#", ...),
      fn = function(...)
        scope.inPrint = true
        pcall(fn, ...)
        scope.inPrint = false
      end }
  end
  Patch.wrap(Chrome, "cursor", "gleaming_ui.menus", function(fn, tx, ty, hollow)
    if hollow then
      -- A hollow arrow marks a row picked earlier (the item PC's SWITCH):
      -- drawn after the box's rows, as it came.
      if holding() and scope.box and not scope.inPrint then
        local p = { tx = -1, ty = ty, args = { tx, ty, hollow }, n = 3 }
        p.fn = function(...) scope.inPrint = true pcall(fn, ...) scope.inPrint = false end
        scope.prints[#scope.prints + 1] = p
        return
      end
      return fn(tx, ty, hollow)
    end
    return arrow(fn, tx, ty)
  end)
  Patch.wrap(Chrome, "cursorThrough", "gleaming_ui.menus", function(fn, tx, ty, palette, invert, hollow, raw)
    if hollow then return fn(tx, ty, palette, invert, hollow, raw) end
    return arrow(fn, tx, ty, palette, invert, hollow, raw)
  end)

  local installed = 0
  for _, s in ipairs(screens or Menus.SCREENS) do
    local okReq, Class = pcall(require, s[1])
    if okReq and type(Class) == "table" and type(Class[s[2]]) == "function" then
      local columns = s.columns
      Patch.wrap(Class, s[2], "gleaming_ui.menus", function(draw, ...)
        if not on() then return draw(...) end
        return Menus.within(draw, columns, ...)
      end)
      installed = installed + 1
    elseif Menus.log then
      Menus.log("menus: no %s.%s here, left as Crystal draws it", s[1], s[2])
    end
  end
  return installed
end

-- Another screen drawn as a menu in boxes: its `method` (default "draw")
-- goes through Menus.within while MENUS is GLEAMING.  For kit.ListBox and
-- the other mods' own menus.
function Menus.style(Patch, Class, method, on, columns)
  method = method or "draw"
  return Patch.wrap(Class, method, "gleaming_ui.menus", function(draw, ...)
    if not on() then return draw(...) end
    return Menus.within(draw, columns, ...)
  end)
end

return Menus
