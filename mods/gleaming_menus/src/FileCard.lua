-- The file card (docs/dev/ui-plan.md, gleaming_menus PR 6), Gleaming
-- Crystal's own (cart/runtime/ui/FileCard.lua): the one card the save
-- screen and the title menu share.
--
--   the bust      the player's picture (Crystal's Chris or Kris), its top
--                 44x44, in a framed box
--   the name      in the game's font, the place under it (the map's
--                 landmark, as the Pokegear's map names it) in the small font
--   three rows    Badges, Pokedex, Time
--   the party     Crystal's party icons along the bottom, eggs as eggs
--   pills         "A Play" on the title menu's lit card, "Saved" once SAVE
--                 has written
--
-- FileCard.view reads a save (with the engine's Save.summary, handed in);
-- FileCard.layout answers gleaming_ui's draw list, plus { call = "text" },
-- { call = "bust" } and { call = "mini" } for what the screen draws.  Pure
-- but for FileCard.draw: tested without LOVE.
local FileCard = {}

FileCard.X, FileCard.Y, FileCard.W, FileCard.H = 4, 24, 152, 70
FileCard.BUST_X, FileCard.BUST_Y, FileCard.BUST = 9, 29, 44
FileCard.TEXT_X, FileCard.VALUE_RIGHT = 58, 112
FileCard.ROW_Y, FileCard.ROW_STEP = 50, 8
FileCard.RULE_Y = 76
FileCard.MINI_X, FileCard.MINI_Y, FileCard.MINI_STEP = 8, 77, 16
FileCard.PILL_X = 117

FileCard.LABELS = { badges = "Badges", dex = "Pok\195\169dex", time = "Time", play = "A Play", saved = "Saved" }
local TEXT = FileCard.LABELS

-- gleaming_ui's kit (FileCard.use).
local Draw, SmallFont, C
-- The cards' paper: Gleaming's off-white (the screen keys pure white out
-- where the map shows through).
local PAPER = { 248, 248, 248 }
FileCard.PAPER = PAPER
function FileCard.use(kit)
  Draw, SmallFont, C = kit.Draw, kit.SmallFont, kit.Palette.COL
end

local function isEgg(mon)
  return type(mon) == "table" and (mon.isEgg == true or mon.species == "EGG")
end

-- "23:41".
function FileCard.time(hours, minutes)
  return ("%d:%02d"):format(math.floor(tonumber(hours) or 0), math.floor(tonumber(minutes) or 0))
end

-- What the card shows: { name, place, badges, caught, hours, minutes,
-- gender, party = { { mon, egg }... } }.  `summary` is Save.summary(save)
-- (nil without a save: the view is nil); `place` the landmark's name or nil.
function FileCard.view(save, summary, place, mixedCase)
  if type(save) ~= "table" or type(summary) ~= "table" then return nil end
  local player = type(save.player) == "table" and save.player or {}
  local view = {
    name = summary.name or "", badges = summary.badges or 0, caught = summary.caught or 0,
    hours = summary.hours or 0, minutes = summary.minutes or 0,
    place = type(place) == "string" and (place:gsub("[\n%s]+", " ")) or nil, party = {},
    gender = player.gender == "female" and "female" or "male",
  }
  if mixedCase then view.name = mixedCase(view.name) end
  for _, mon in ipairs(type(save.party) == "table" and save.party or {}) do
    if type(mon) == "table" and #view.party < 6 then
      view.party[#view.party + 1] = { mon = mon, egg = isEgg(mon) }
    end
  end
  return view
end

-- The landmark's name for a map: `maps` and `landmarks` are the engine's
-- (data.gen2Maps, data.gen2Landmarks).  A map with no landmark, or a
-- SPECIAL_MAP one, has none.  The name in mixed case ("New Bark Town").
function FileCard.place(mapId, maps, landmarks, mixedCase)
  local def = type(maps) == "table" and mapId and maps[mapId]
  local id = type(def) == "table" and def.landmark
  if type(id) == "number" then
    local order = type(landmarks) == "table" and landmarks.order
    id = order and order[id + 1]
  end
  if type(id) ~= "string" or id == "SPECIAL_MAP" then return nil end
  local entry = type(landmarks) == "table" and type(landmarks.landmarks) == "table" and landmarks.landmarks[id]
  local name = type(entry) == "table" and entry.name
  if type(name) ~= "string" or name == "" then return nil end
  name = name:gsub("[\n%s]+", " ")
  return mixedCase and mixedCase(name) or name
end

-- A small pill: `label` on `colour`.
local function pill(out, label, x, y, colour)
  local w = SmallFont.width(label) + 8
  out[#out + 1] = { rect = colour, x = x, y = y, w = w, h = 12, r = 4 }
  out[#out + 1] = { small = label, x = x + 4, y = y + 2, colour = C.white }
end

-- The card's draw list.  opts.lit: the title menu's picked card (orange
-- outline, "A Play"); opts.saved: the "Saved" pill.
function FileCard.layout(view, opts, out)
  out = out or {}
  opts = opts or {}
  local x, y = FileCard.X, FileCard.Y
  -- (A card entry with an outline colour would be read as a frame by
  -- gleaming_ui's Draw.list: the lit card's orange is two frames over it.)
  Draw.card(out, x, y, FileCard.W, FileCard.H, PAPER)
  if opts.lit then
    out[#out + 1] = { outline = C.pickedOutline, x = x, y = y, w = FileCard.W, h = FileCard.H }
    out[#out + 1] = { outline = C.pickedOutline, x = x + 1, y = y + 1, w = FileCard.W - 2, h = FileCard.H - 2 }
  end
  local bx, by, b = FileCard.BUST_X, FileCard.BUST_Y, FileCard.BUST
  out[#out + 1] = { rect = C.rule, x = bx - 1, y = by - 1, w = b + 2, h = b + 2, r = 3 }
  out[#out + 1] = { rect = C.panel, x = bx, y = by, w = b, h = b, r = 2 }
  out[#out + 1] = { call = "bust", x = bx, y = by, w = b, h = b, gender = view.gender }
  local tx = FileCard.TEXT_X
  out[#out + 1] = { call = "text", text = view.name or "", x = tx, y = y + 5, paper = PAPER, ink = C.ink }
  if view.place then
    out[#out + 1] = { small = Draw.fit(view.place, 151 - tx), x = tx, y = y + 16, colour = C.grey }
  end
  local rows = {
    { TEXT.badges, tostring(view.badges or 0) },
    { TEXT.dex, tostring(view.caught or 0) },
    { TEXT.time, FileCard.time(view.hours, view.minutes) },
  }
  for i, r in ipairs(rows) do
    local ry = FileCard.ROW_Y + (i - 1) * FileCard.ROW_STEP
    out[#out + 1] = { small = r[1], x = tx, y = ry, colour = C.grey }
    out[#out + 1] = { small = r[2], x = FileCard.VALUE_RIGHT - SmallFont.width(r[2]), y = ry, colour = C.ink }
  end
  out[#out + 1] = { rect = C.rule, x = x + 4, y = FileCard.RULE_Y, w = FileCard.W - 8, h = 1 }
  for i, slot in ipairs(view.party or {}) do
    out[#out + 1] = { call = "mini", x = FileCard.MINI_X + (i - 1) * FileCard.MINI_STEP, y = FileCard.MINI_Y,
      slot = slot }
  end
  if opts.lit then pill(out, TEXT.play, FileCard.PILL_X, y + 4, C.pickedOutline) end
  if opts.saved then pill(out, TEXT.saved, FileCard.PILL_X, FileCard.MINI_Y + 2, C.green) end
  return out
end

-- ------------------------------------------------------------ drawing

-- The player's pictures (the engine's import, DrawIntroPlayerPic) and their
-- palette rows (CAL for Chris, FALKNER's for Kris).  Gold and Silver have
-- only the boy, imported as intro/cal.png (`alt`).
FileCard.PICS = {
  male = { path = "assets/generated/intro/chris.png", alt = "assets/generated/intro/cal.png", class = "CAL" },
  female = { path = "assets/generated/intro/kris.png", class = "FALKNER" },
}
FileCard.BUST_CUT_X = 6

local images = {}
local function load(path)
  local image = images[path]
  if image == nil then
    local ok, img = pcall(function()
      return require("src.ui.gen2.TileSheet").loadImage(path)
    end)
    image = ok and img or false
    images[path] = image
  end
  return image
end

-- The picture's path for `gender`: the first of `path` and `alt` that
-- `exists(path)` says is there (Crystal's chris.png, Gold and Silver's
-- cal.png), or nil.
function FileCard.picturePath(gender, exists)
  local def = FileCard.PICS[gender] or FileCard.PICS.male
  for _, path in ipairs({ def.path, def.alt }) do
    if exists(path) then return path, def end
  end
  return nil, def
end

local function picture(gender, palettes)
  local path, def = FileCard.picturePath(gender, function(p) return load(p) ~= false end)
  FileCard.lastPicture = path
  local image = path and load(path)
  local colours
  local ok, Palettes = pcall(require, "src.world.gen2.Palettes")
  local c = ok and Palettes.trainerColors(palettes, def.class)
  if c then colours = { C.panel, c[2], c[3], c[4] } end
  return image or nil, colours
end

FileCard.picture = picture

local function paint(colours, body)
  local GbcPalette = require("src.render.GbcPalette")
  love.graphics.setColor(1, 1, 1, 1)
  if colours and GbcPalette.available() then GbcPalette.with(colours, body) else body() end
end

FileCard.paint = paint

-- The game's font at a pixel position, `ink` on `paper`.
function FileCard.text(str, px, py, paper, ink)
  local Chrome = require("src.ui.gen2.Chrome")
  love.graphics.push()
  love.graphics.translate(px, py)
  Chrome.printThrough(str, 0, 0, { paper, paper, paper, ink }, false, true)
  love.graphics.pop()
end

-- A host for the engine's party icons (PartyMenu:drawIcon), still.
local hosts = {}
local function iconHost(game)
  local host = hosts[game]
  if not host then
    local PartyMenu = require("src.ui.gen2.PartyMenu")
    local data = game and game.data or {}
    host = setmetatable({ game = game, icons = data.gen2Icons, palettes = data.gen2Palettes, iconCache = {},
      clock = 0, index = 0 }, { __index = PartyMenu })
    hosts[game] = host
  end
  return host
end
FileCard.iconHost = iconHost

-- Draws a layout.  env: game, calls (a screen's own { call = "call",
-- name = ... } entries).  In true colours: the screen's palette
-- shader is put aside, as gleaming_ui's cards do.
function FileCard.draw(list, env)
  local G = love.graphics
  local shader = G.getShader and G.getShader() or nil
  if shader then G.setShader() end
  local data = env.game and env.game.data or {}
  Draw.list(list, {
    text = function(d) FileCard.text(d.text, d.x, d.y, d.paper, d.ink) end,
    bust = function(d)
      local image, colours = picture(d.gender, data.gen2Palettes)
      if not image then return end
      local iw, ih = image:getDimensions()
      local quad = G.newQuad(FileCard.BUST_CUT_X, 0, math.min(d.w, iw), math.min(d.h, ih), iw, ih)
      paint(colours, function() G.draw(image, quad, d.x, d.y) end)
    end,
    mini = function(d)
      local mon = d.slot and d.slot.mon
      if mon then iconHost(env.game):drawIcon(mon, d.x, d.y - 2) end
    end,
    -- A screen's own entries: env.calls[name](entry).
    call = function(d)
      local fn = env.calls and env.calls[d.name]
      if fn then fn(d) end
    end,
  })
  if shader then G.setShader(shader) end
  G.setColor(1, 1, 1, 1)
end

return FileCard
