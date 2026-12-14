-- What the moments' cards draw with the engine's own art: a name in the
-- game's font, a Pokemon's front picture in its colours and its party
-- icon.  Needs LOVE and the engine.
local Paint = {}

-- A { call = "text" } entry: the game's font on the card's paper, as
-- Crystal prints a name.
function Paint.text(d)
  local Chrome = require("src.ui.gen2.Chrome")
  local Font = require("src.render.Font")
  local G = love.graphics
  local was = Font.useBattleExtra(true)
  G.push()
  G.translate(d.x, d.y)
  local ok, err = pcall(Chrome.printThrough, d.text, 0, 0, { d.paper, d.paper, d.paper, d.ink }, false, true)
  G.pop()
  Font.useBattleExtra(was)
  if not ok then error(err, 0) end
end

-- A species' colours, the shiny ones when `shiny`.
function Paint.monColors(palettes, species, shiny)
  if not (palettes and species) then return nil end
  return require("src.world.gen2.Palettes").monColors(palettes, species, shiny)
end

-- A front picture (an image, up to 56x56) at the bottom of a 56 px box at
-- (x, y), centred, through `colours` when the palette shader is on: its
-- first colour is the card's panel, unless `keepPaper`.
function Paint.pic(image, trueColor, colours, x, y, keepPaper)
  if not image then return end
  local G = love.graphics
  local GbcPalette = require("src.render.GbcPalette")
  local w, h = image:getDimensions()
  local px, py = x + math.floor((56 - w) / 2), y + 56 - h
  G.setColor(1, 1, 1, 1)
  if colours and not keepPaper then colours = { { 236, 240, 246 }, colours[2], colours[3], colours[4] } end
  if colours and not (trueColor and GbcPalette.mode == "gbc") and GbcPalette.available() then
    GbcPalette.with(colours, function() G.draw(image, px, py) end)
  else
    G.draw(image, px, py)
  end
end

-- A Pokemon's party icon (Crystal's, the party menu's drawIcon, its first
-- frame) at (x, y).
local hosts = setmetatable({}, { __mode = "k" })

function Paint.icon(game, mon, x, y)
  if not game then return end
  local host = hosts[game]
  if not host then
    local PartyMenu = require("src.ui.gen2.PartyMenu")
    local data = game.data or {}
    host = setmetatable({
      game = game, icons = data.gen2Icons, palettes = data.gen2Palettes, pokemon = data.pokemon,
      clock = 0, iconCache = {},
    }, { __index = PartyMenu })
    hosts[game] = host
  end
  host.clock = 0
  host:drawIcon({ species = mon.species, hp = 1, maxHp = 1, shiny = mon.shiny }, x, y)
end

return Paint
