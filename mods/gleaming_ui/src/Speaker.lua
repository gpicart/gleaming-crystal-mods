-- The speaker's name on a tab over the dialogue box, and the picked row of
-- a YES/NO box highlighted (docs/dev/ui-plan.md, gleaming_ui PR 2).
--
-- Crystal does not say who speaks.  Two things do:
--   * About 290 of its texts' paragraphs start with a name and a colon
--     ("ELM: ", "BUENA: ", "{PLAYER}: ").  A wrap of TextBox.new takes the
--     name off the text (the line is just shorter: nothing re-flows, the
--     texts are broken by hand) and keeps it on the box, page by page.
--   * A trainer's lines: the script's `trainertext` arms the tab with the
--     trainer's class and name ("YOUNGSTER JOEY") for the box it opens.
-- Everyone else gets no tab.  SPEAKER TAB on the mod's page turns the tab
-- off (the names stay in the text, as in Crystal); the YES/NO highlight
-- comes with FRAME GLEAMING.
--
-- Ported from Gleaming Crystal's own (gpicart/gleaming-crystal,
-- cart/runtime/ui/SpeakerTab.lua), without its table of who says each
-- story text (Polished Crystal's).  Pure but for the LOVE section.
local here = tostring(...):gsub("Speaker$", "")
local SmallFont = require(here .. "SmallFont")
local Palette = require(here .. "Palette")

local Speaker = {}

Speaker.BAR = Palette.COL.bar
Speaker.TEXT = Palette.COL.white
Speaker.HIGHLIGHT = Palette.COL.picked
Speaker.HEIGHT = 12
Speaker.X = 7      -- from the box's left edge
Speaker.LIFT = 5   -- how far above the box's top edge it starts
Speaker.PAD = 5    -- the name's margin inside the tab
Speaker.CORNER = { 2, 1 }
-- The longest name the tab holds: the box's width less the tab's margins.
Speaker.MAX_WIDTH = 160 - 2 * Speaker.X - 2 * Speaker.PAD

-- Prefixes that are not people, from a sweep of every text of Crystal 1.1
-- (292 paragraphs start with a name; tests/drivers/speaker.lua repeats it
-- on the player's ROM): the gyms' signs ("LEADER: CHUCK") and the Trainer
-- House's board.  A prefix with a digit (a store's "1F: ") never counts.
Speaker.DENY = { LEADER = true, Leader = true }

-- The name armed for the next box (a trainer's), or nil.
Speaker.armed = nil
Speaker.tabOn = function() return true end

-- fn(...) with the tab armed with `name` for the box it opens: another
-- mod's own lines, which carry no "NAME: ".  An armed name already there
-- wins.
function Speaker.as(name, fn, ...)
  if not name or Speaker.armed then return fn(...) end
  Speaker.armed = name
  local a, b, c = fn(...)
  if Speaker.armed == name then Speaker.armed = nil end
  return a, b, c
end

-- ------------------------------------------------------------ pure parts

-- The name a paragraph starts with, and the paragraph without it; or nil.
-- A name is the player's or the rival's token, or a capital and up to 15
-- more of letters (accented too), '.', ''', '&' and single spaces, every
-- word with a capital.
function Speaker.split(paragraph)
  if type(paragraph) ~= "string" then return nil end
  local token, rest = paragraph:match("^({PLAYER}): (.*)$")
  if not token then token, rest = paragraph:match("^({RIVAL}): (.*)$") end
  if token then return token, rest end
  local name
  name, rest = paragraph:match("^(%u[^:\n\v\f{}]-): (.*)$")
  if not name then return nil end
  if #name > 16 or name:find("%d") or name:find("  ", 1, true) or Speaker.DENY[name] then return nil end
  if name:find("[^%a%.'& \128-\255]") then return nil end
  if name:find(" $") then return nil end
  for word in name:gmatch("[^ ]+") do
    if word ~= "&" and not word:find("^%u") then return nil end
  end
  -- A record, not a person: "WINS: 2", "STREAK: {NUM}".
  if rest:find("^%d") or rest:find("^{NUM") then return nil end
  return name, rest
end

-- `text` with the names taken off every paragraph that starts with one:
-- the text, and a list with each paragraph's name (or false), in order.
function Speaker.parse(text)
  if type(text) ~= "string" then return text, {} end
  local out, names = {}, {}
  local any = false
  for paragraph in (text .. "\f"):gmatch("(.-)\f") do
    local name, rest = Speaker.split(paragraph)
    if name then any = true end
    out[#out + 1] = name and rest or paragraph
    names[#names + 1] = name or false
  end
  if not any then return text, names end
  return table.concat(out, "\f"), names
end

-- A trainer's tab: "YOUNGSTER JOEY".  Either part may be missing.
function Speaker.trainerName(className, name)
  local parts = {}
  for _, p in ipairs({ className, name }) do
    p = p and tostring(p):gsub("<PK><MN>", "PKMN"):gsub("<PKMN>", "PKMN"):gsub("^%s+", ""):gsub("%s+$", "")
    if p and p ~= "" and p ~= "?" then parts[#parts + 1] = p end
  end
  if #parts == 0 then return nil end
  return table.concat(parts, " ")
end

-- The tab's rectangle for a box at tile (tx, ty) and a name `width` pixels
-- wide: x, y, w, h.
function Speaker.rect(tx, ty, width)
  return tx * 8 + Speaker.X, ty * 8 - Speaker.LIFT, width + 2 * Speaker.PAD, Speaker.HEIGHT
end

-- The highlight for a YES/NO box at tile (tx, ty, tw), on the row `row`
-- tiles down: x, y, w, h.
function Speaker.highlightRect(tx, ty, tw, row)
  return tx * 8 + 5, (ty + row) * 8 - 2, tw * 8 - 12, 12
end

-- The row of a YES/NO box the highlight goes on.
function Speaker.highlightRow(box)
  return (box.firstItem or 1) + ((box.index == 1) and 0 or 2)
end

-- Words that stay in capitals in a choice's label.
Speaker.KEEP = { PC = true, HP = true, PP = true, PKMN = true }

-- A choice's label in mixed case, as Gleaming writes it: "YES" -> "Yes",
-- "CANCEL" -> "Cancel".  A label that has lower case already is left alone.
function Speaker.label(text)
  if type(text) ~= "string" or text:gsub("\195\169", ""):find("%l") then return text end
  return (text:gsub("[%a\128-\255']+", function(word)
    if Speaker.KEEP[word] then return word end
    return word:sub(1, 1) .. word:sub(2):lower()
  end))
end

-- The labels of a choice box in mixed case: a copy, the box keeps its own.
function Speaker.labels(labels)
  if type(labels) ~= "table" then return labels end
  local out = {}
  for i, l in ipairs(labels) do out[i] = Speaker.label(l) end
  return out
end

-- The name over `box` now (its page), or nil.
function Speaker.current(box)
  local at = box.gleamingSpeakerAt
  if at then return at[box.pageIndex or 1] or nil end
  return box.gleamingSpeaker
end

-- ------------------------------------------------------------ LOVE

local function setColour(c)
  love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
end

local function rounded(x, y, w, h, insets)
  local n = #insets
  for r = 1, n do
    local i = insets[r]
    love.graphics.rectangle("fill", x + i, y + r - 1, w - 2 * i, 1)
    love.graphics.rectangle("fill", x + i, y + h - r, w - 2 * i, 1)
  end
  love.graphics.rectangle("fill", x, y + n, w, h - 2 * n)
end

local warned = {}
-- The tab with `name` over `box` (its boxTx, boxTy).
function Speaker.drawTab(box, name)
  local text = SmallFont.fit(name, Speaker.MAX_WIDTH)
  if text ~= name and not warned[name] then
    warned[name] = true
    if Speaker.log then Speaker.log("speaker tab: %q cut to %q", name, text) end
  end
  local x, y, w, h = Speaker.rect(box.boxTx or 0, box.boxTy or 12, SmallFont.width(text))
  local G = love.graphics
  local r, g, b, a = G.getColor()
  local shader = G.getShader and G.getShader() or nil
  if shader then G.setShader() end
  setColour(Speaker.BAR)
  rounded(x, y, w, h, Speaker.CORNER)
  SmallFont.print(text, x + Speaker.PAD, y + 2, Speaker.TEXT)
  if shader then G.setShader(shader) end
  G.setColor(r, g, b, a)
  Speaker.tabs = (Speaker.tabs or 0) + 1
end

function Speaker.drawHighlight(x, y, w, h)
  local G = love.graphics
  local r, g, b, a = G.getColor()
  local shader = G.getShader and G.getShader() or nil
  if shader then G.setShader() end
  setColour(Speaker.HIGHLIGHT)
  rounded(x, y, w, h, Speaker.CORNER)
  if shader then G.setShader(shader) end
  G.setColor(r, g, b, a)
  Speaker.highlights = (Speaker.highlights or 0) + 1
end

-- ------------------------------------------------------------ the patches

-- The names of each page of `box` from its paragraphs' names: a paragraph
-- may fill more than one page.
local function pageNames(TextBox, game, box, paragraphs, names)
  local at, page = {}, 0
  for i, paragraph in ipairs(paragraphs) do
    local ok, pages = pcall(TextBox.paginate, TextBox.strip(TextBox.substitute(game, paragraph)), box.maxCols)
    local n = ok and type(pages) == "table" and math.max(#pages, 1) or 1
    for _ = 1, n do
      page = page + 1
      at[page] = names[i] or false
    end
  end
  return at
end

local function substitute(TextBox, game, name)
  if not name:find("{", 1, true) then return name end
  local ok, s = pcall(TextBox.substitute, game, name)
  return (ok and type(s) == "string") and s or name
end

-- The trainer the script is talking to, by name: the VM's own roster
-- lookup (the one `loadtemptrainer` uses).
function Speaker.trainerOf(vm, game, TextBox)
  local obj = vm and vm.trainerObject
  if type(obj) ~= "table" or not obj.class or type(vm.lookupTrainer) ~= "function" then return nil end
  local ok, record = pcall(vm.lookupTrainer, vm, obj.class, obj.member)
  if not (ok and type(record) == "table") then return nil end
  local name = Speaker.trainerName(record.className, record.name)
  return name and substitute(TextBox, game, name) or nil
end

-- `engine`: TextBox, ChoiceBox, Font, UIVisibility.
-- `tabOn()` says whether SPEAKER TAB is on, `highlightOn()` whether FRAME
-- is GLEAMING.
function Speaker.install(Patch, engine, tabOn, highlightOn)
  local TextBox, ChoiceBox, Font = engine.TextBox, engine.ChoiceBox, engine.Font
  local UIVisibility = engine.UIVisibility
  Speaker.tabOn = tabOn

  Patch.wrap(TextBox, "new", "gleaming_ui.speaker", function(new, game, text, onDone, opts, ...)
    local armed = Speaker.armed
    Speaker.armed = nil
    if not tabOn() then return new(game, text, onDone, opts, ...) end
    local stripped, names = Speaker.parse(text)
    local box = new(game, stripped, onDone, opts, ...)
    if type(box) ~= "table" then return box end
    local any = false
    for _, n in ipairs(names) do if n then any = true end end
    if any then
      local resolved = {}
      for i, n in ipairs(names) do resolved[i] = n and substitute(TextBox, game, n) or false end
      local paragraphs = {}
      for p in (stripped .. "\f"):gmatch("(.-)\f") do paragraphs[#paragraphs + 1] = p end
      if #paragraphs == 1 then
        box.gleamingSpeaker = resolved[1]
      else
        box.gleamingSpeakerAt = pageNames(TextBox, game, box, paragraphs, resolved)
      end
    elseif armed then
      box.gleamingSpeaker = substitute(TextBox, game, armed)
    end
    return box
  end)

  Patch.wrap(TextBox, "draw", "gleaming_ui.speaker", function(draw, self, ...)
    local a, b = draw(self, ...)
    local name = Speaker.current(self)
    if name and tabOn() and (not UIVisibility or UIVisibility.bottomVisible(self, true)) then
      local ok, err = pcall(Speaker.drawTab, self, name)
      if not ok and Speaker.log then Speaker.log("speaker tab: %s", tostring(err)) end
    end
    return a, b
  end)

  -- With FRAME GLEAMING the labels are in mixed case ("Yes"/"No") too.
  -- The highlight goes between the box and its labels: ChoiceBox.draw draws
  -- its box first, so the highlight rides on that Font.drawBox call (after
  -- the card, which wraps Font.drawBox under this).
  local afterBox = nil
  Patch.wrap(Font, "drawBox", "gleaming_ui.highlight", function(drawBox, ...)
    local after = afterBox
    afterBox = nil
    local a, b = drawBox(...)
    if after then pcall(after) end
    return a, b
  end)
  Patch.wrap(ChoiceBox, "draw", "gleaming_ui.highlight", function(choiceDraw, self, ...)
    if not highlightOn() then return choiceDraw(self, ...) end
    local row = Speaker.highlightRow(self)
    afterBox = function()
      Speaker.drawHighlight(Speaker.highlightRect(self.tx, self.ty, self.tw, row))
    end
    local own = self.labels
    self.labels = Speaker.labels(own)
    local ok, a, b = pcall(choiceDraw, self, ...)
    afterBox = nil
    self.labels = own
    if not ok then error(a, 0) end
    return a, b
  end)
end

-- A trainer's lines: `trainertext` arms the tab for the box it opens.
-- `game()` answers the running game (for {PLAYER} and {RIVAL}).
function Speaker.hook(mod, TextBox, game)
  mod.hooks:wrap("script.command", function(nextFn, ctx, op, args, cmd)
    if op ~= "trainertext" or not Speaker.tabOn() then return nextFn(ctx, op, args, cmd) end
    local name = Speaker.trainerOf(ctx and ctx.vm, game(), TextBox)
    Speaker.armed = name
    local a, b, c = nextFn(ctx, op, args, cmd)
    if Speaker.armed == name then Speaker.armed = nil end
    return a, b, c
  end)
end

return Speaker
