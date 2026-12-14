-- The cave under Tohjo Falls (docs/dev/celebi-plan.md, pull request 4).
--
-- A small room of the mod's own, CELEBI_TOHJO_CAVE, built from the blocks of
-- Crystal's own cave tileset (the one Tohjo Falls wears), with no way out by
-- foot.  From Route 22 of the past, Celebi brings the player here: Giovanni
-- stands with his back to them, listening to a radio crackling with his
-- executives' call from Goldenrod's Radio Tower.  He turns, sees in the
-- player the child who beat him, and battles.  Won, he decides not to
-- answer the call; lost, he sends the player away.  Either way Celebi takes
-- the player back to the shrine; a loss heals the party and leaves the trip
-- open (src/Trip.lua), a win closes it (the mod's save "trip").
--
-- The radio: Crystal has no radio sprite, only the one drawn on the
-- player's bedroom floor (TILESET_PLAYERS_ROOM).  Its four 8x8 tiles are
-- copied from the player's own ROM pictures into a one-frame sheet when the
-- engine first asks for it (Assets.compose): nothing of the ROM is shipped.
--
--   Cave.record()                the map, for mod.content.maps:register
--   Cave.apply(data, o)          its look, objects, scripts, texts
--   Cave.radioSheet(src, newImageData)   the radio's sheet from the tiles
--   Cave.radioRecord(sprites)    the radio's sprite record
--
-- Pure but for the game's data tables `apply` writes.
local PastRoute = require((...):gsub("Cave$", "PastRoute"))

local Cave = {}

Cave.ID = "CELEBI_TOHJO_CAVE"
-- Past the past's Route 22 (23:120).
Cave.GROUP, Cave.MAP = 23, 121
Cave.LOOKS_LIKE = "TOHJO_FALLS"
Cave.KEY = "gleaming_celebi:cave"
local function key(name) return Cave.KEY .. ":" .. name end
Cave.key = key

-- The mod commands of the scene (main.lua registers them).
Cave.BATTLE = "gleaming_celebi:cave_battle"   -- Giovanni's team for startbattle
Cave.RESULT = "gleaming_celebi:cave_result"   -- right after startbattle: the save's "trip"
Cave.WON = "gleaming_celebi:cave_won"         -- scriptVar 1 when the save's "trip" is won
Cave.KRIS = "gleaming_celebi:cave_kris"       -- scriptVar 1 when Kris came along

-- Event flags, after the past's Route 22's (4950-4952): set = gone.
Cave.FLAG = { giovanni = 4953, kris = 4954 }

-- TILESET_CAVE's blocks, 8 x 5: rock all round, a floor of 10 x 4 cells
-- (x 3 to 12, y 3 to 6) with a rock pile in each lower corner.
Cave.TILESET, Cave.TILESET_ID = "TILESET_CAVE", 24
Cave.BORDER = 0x2e
Cave.ROWS = {
  "2e 2e 2e 2e 2e 2e 2e 2e",
  "2e 04 05 05 05 05 06 2e",
  "2e 08 11 09 09 10 0a 2e",
  "2e 0c 0d 0d 0d 0d 0e 2e",
  "2e 2e 2e 2e 2e 2e 2e 2e",
}
Cave.WIDTH, Cave.HEIGHT = 8, #Cave.ROWS

function Cave.blocks()
  local out = {}
  for _, row in ipairs(Cave.ROWS) do
    for h in row:gmatch("%x+") do out[#out + 1] = tonumber(h, 16) end
  end
  return out
end

-- Cells.  Giovanni faces the radio, his back to the player, who lands two
-- steps behind him; Kris stands at the player's right.
Cave.PLAYER = { x = 7, y = 6 }
Cave.AT = {
  giovanni = { x = 7, y = 4, facing = "up" },
  radio = { x = 7, y = 3, facing = "down" },
  kris = { x = 8, y = 6, facing = "up" },
}
Cave.ORDER = { "giovanni", "radio", "kris" }

-- The radio's sheet: the bedroom radio's four tiles (TILESET_PLAYERS_ROOM's
-- 66 67 / 82 83), its white made the light shade (the sprite's white is
-- see-through) and the table's edge under it (the last row) taken off.
Cave.RADIO = {
  name = "SPRITE_GLEAMING_CELEBI_RADIO",
  image = "gleaming_celebi/radio.png",
  base = "SPRITE_POKEDEX",          -- a still, one-frame sprite, brown
  tileset = "TILESET_PLAYERS_ROOM",
  tiles = { { 66, 0, 0 }, { 67, 8, 0 }, { 82, 0, 8 }, { 83, 8, 8 } },
  tilesPerRow = 16,
}
Cave.LIGHT = 170 / 255

-- `src` an ImageData of the tileset's picture (shades of grey), `newImageData`
-- love.image.newImageData.  Answers the 16 x 16 sheet.
function Cave.radioSheet(src, newImageData, tilesPerRow)
  local out = newImageData(16, 16)
  local per = tilesPerRow or Cave.RADIO.tilesPerRow
  for _, t in ipairs(Cave.RADIO.tiles) do
    local sx, sy = (t[1] % per) * 8, math.floor(t[1] / per) * 8
    for y = 0, 7 do
      for x = 0, 7 do
        local r, g, b, a = src:getPixel(sx + x, sy + y)
        local oy = t[3] + y
        if oy == 15 then r, g, b = 1, 1, 1
        elseif r > 0.9 then r, g, b = Cave.LIGHT, Cave.LIGHT, Cave.LIGHT end
        out:setPixel(t[2] + x, oy, r, g, b, a or 1)
      end
    end
  end
  return out
end

-- The radio's record: a copy of the base's (a still sprite) on the sheet.
function Cave.radioRecord(sprites)
  local base = sprites and sprites[Cave.RADIO.base]
  if type(base) ~= "table" then return nil end
  local def = {}
  for k, v in pairs(base) do def[k] = v end
  def.id, def.image, def.source = Cave.RADIO.name, Cave.RADIO.image, "gleaming_celebi"
  return def
end

-- The lines.  Crystal's text: \n the second line, \v scrolls on, \f a new
-- box; 18 glyphs a line.  The speaker goes in front (or on the tab).
Cave.NAMES = { radio = "RADIO", giovanni = "GIOVANNI" }
Cave.LINES = {
  radio = "…Kzzt… BOSS!\nBOSS, do you read?\fWe've taken the\nRADIO TOWER in\vGOLDENROD!"
    .. "\fTEAM ROCKET is\nback! We only need\vyou, BOSS!\f…Kzzt…",
  alone = "…They still call\nme BOSS.\fAfter three years\nof hiding.\fAm I strong enough\nto lead them\vagain?",
  seen = "Who's there?\f…Those eyes. Just\nlike that boy's."
    .. "\fA child beat me\nonce. Let's see if\va child can do it\vtwice!",
  win = "…I see.\fTwice now. A child\nis stronger than\vthe BOSS.",
  loss = "Not strong enough.\nGo home, child.",
  afterWin = "TEAM ROCKET will\nhave to manage\vwithout me.\fI won't answer\nthat call.\fMy road is my own\nnow.",
  afterLoss = "Hmph. You're no\nthreat to me.\fGo back where you\ncame from.",
}
Cave.SPEAKER = {
  radio = "radio", alone = "giovanni", seen = "giovanni", win = "giovanni", loss = "giovanni",
  afterWin = "giovanni", afterLoss = "giovanni",
}
Cave.KRIS_LINE = "That was GIOVANNI?\fI think we just\nchanged the past!"

-- o.tab (the speaker tab is on), o.kris (Kris's name, or nil).  The
-- battle's own win and loss lines carry no name: the battle shows him.
function Cave.texts(o)
  o = o or {}
  local t = {}
  for name, body in pairs(Cave.LINES) do
    if name == "win" or name == "loss" then t[key(name)] = body
    else t[key(name)] = PastRoute.spoken(Cave.NAMES[Cave.SPEAKER[name]], body, o.tab) end
  end
  t[key("kris")] = PastRoute.spoken(o.kris or "KRIS", Cave.KRIS_LINE, o.tab)
  t[key("back")] = PastRoute.TEXT.back
  return t
end

-- Crystal's VAR_BATTLETYPE and BATTLETYPE_CANLOSE: a loss is no blackout.
Cave.VAR_BATTLETYPE, Cave.BATTLETYPE_CANLOSE = 3, 1

local function say(rows, text)
  rows[#rows + 1] = { op = "opentext" }
  rows[#rows + 1] = { op = "writetext", text = text }
  rows[#rows + 1] = { op = "waitbutton" }
  rows[#rows + 1] = { op = "closetext" }
end
local function push(rows, row) if row then rows[#rows + 1] = row end end

-- The scripts.  o: objs { [who] = object number }, special(name) (a
-- special's id or nil), silence (Music_Nothing's id), warpSfx,
-- home { group, map, x, y } (the shrine's cell).
function Cave.scripts(o)
  o = o or {}
  local objs = o.objs or {}
  local special = o.special or function() return nil end
  local G, K = objs.giovanni, objs.kris
  local s = {}

  -- Celebi left the player here (the past's last rows jump in).
  local arrive = { { op = "pause", frames = 30 } }
  say(arrive, key("radio"))
  say(arrive, key("alone"))
  arrive[#arrive + 1] = { op = "showemote", emote = 0, object = G, frames = 15 }
  arrive[#arrive + 1] = { op = "turnobject", object = G, facing = PastRoute.DIR.down }
  say(arrive, key("seen"))
  for _, row in ipairs({
    { op = "winlosstext", winText = key("win"), lossText = key("loss") },
    { op = "modcommand", verb = Cave.BATTLE },
    { op = "loadvar", args = { Cave.VAR_BATTLETYPE, Cave.BATTLETYPE_CANLOSE } },
    { op = "startbattle" },
    -- Read at once: the rows after it may use the script variable.
    { op = "modcommand", verb = Cave.RESULT },
    { op = "dontrestartmapmusic" },
    { op = "reloadmap" },
    { op = "modcommand", verb = Cave.WON },
    { op = "iftrue", script = key("won") },
  }) do arrive[#arrive + 1] = row end
  say(arrive, key("afterLoss"))
  push(arrive, special("HealParty") and { op = "special", id = special("HealParty") })
  arrive[#arrive + 1] = { op = "sjump", script = key("back") }
  s[key("arrive")] = arrive

  -- Won: the radio falls silent, he will not answer it.
  local won = {}
  push(won, o.silence and { op = "playmusic", id = o.silence })
  say(won, key("afterWin"))
  won[#won + 1] = { op = "modcommand", verb = Cave.KRIS }
  won[#won + 1] = { op = "iftrue", script = key("kris") }
  won[#won + 1] = { op = "sjump", script = key("back") }
  s[key("won")] = won

  local kris = {
    { op = "turnobject", object = K, facing = PastRoute.DIR.left },
    { op = "turnobject", object = 0, facing = PastRoute.DIR.right },
  }
  say(kris, key("kris"))
  kris[#kris + 1] = { op = "sjump", script = key("back") }
  s[key("kris")] = kris

  -- Celebi glows again and takes the player back to the shrine.
  local back = {}
  say(back, key("back"))
  push(back, o.warpSfx and { op = "playsound", id = o.warpSfx })
  push(back, special("FadeOutToWhite") and { op = "special", id = special("FadeOutToWhite") })
  back[#back + 1] = { op = "pause", frames = 20 }
  local h = o.home or {}
  back[#back + 1] = { op = "warpfacing", facing = PastRoute.DIR.up, group = h.group, map = h.map, x = h.x, y = h.y }
  push(back, special("FadeInFromWhite") and { op = "special", id = special("FadeInFromWhite") })
  back[#back + 1] = { op = "pause", frames = 20 }
  back[#back + 1] = { op = "end" }
  s[key("back")] = back
  return s
end

local function blank()
  return {
    generation = 2, palette = "PALETTE_NITE", phoneService = false, source = "gleaming_celebi",
    warps = {}, coordEvents = {}, bgEvents = {}, callbacks = {}, connections = {},
    sceneScripts = {}, objects = {},
  }
end

-- The map as registered: the room in Crystal's cave tiles; `apply` takes
-- Tohjo Falls' colours, sign and kind of place once the game is up.
function Cave.record()
  local def = blank()
  def.id, def.group, def.map = Cave.ID, Cave.GROUP, Cave.MAP
  def.tileset, def.tilesetId = Cave.TILESET, Cave.TILESET_ID
  def.width, def.height, def.borderBlock = Cave.WIDTH, Cave.HEIGHT, Cave.BORDER
  def.blocks = Cave.blocks()
  def.environment, def.environmentId = "CAVE", 4
  def.music, def.landmark = 40, 93
  return def
end

local function objectFor(def, who)
  for i, obj in ipairs(def.objects) do
    if obj.gleamingCelebi == who then return obj, i end
  end
  local obj = { type = 0, radius = { x = 0, y = 0 }, hours = { -1, -1 }, sight = 0, gleamingCelebi = who }
  table.insert(def.objects, obj)
  obj.index = #def.objects
  return obj, #def.objects
end

local function placeObjects(def, o)
  def.objects = def.objects or {}
  local objs = {}
  for _, who in ipairs(Cave.ORDER) do
    local obj, n = objectFor(def, who)
    local spot = Cave.AT[who]
    obj.x, obj.y, obj.movement = spot.x, spot.y, PastRoute.STANDING[spot.facing]
    obj.eventFlag = Cave.FLAG[who]
    obj.palette, obj.scriptKey, obj.spriteId = 0, nil, nil
    if who == "giovanni" then
      obj.sprite = PastRoute.LOOK.giovanni.sprite
      obj.palette = PastRoute.npcPalette(o.slot)
    elseif who == "kris" then
      obj.sprite = (o.kris and o.kris.sprite) or "SPRITE_KRIS"
    else
      obj.sprite = o.radio or Cave.RADIO.base
    end
    objs[who] = n + 1
  end
  return objs
end

-- o = { special = function(name), music (the radio's song id), silence,
--       warpSfx, tab, kris = { name, sprite } or nil, home = { group, map,
--       x, y }, slot (Giovanni's palette slot), radio (the radio's sprite
--       name, when its record is in the game) }
-- Answers { [who] = object number }, or nil when the map is not there.
function Cave.apply(data, o)
  o = o or {}
  local maps = data and data.gen2Maps
  local def = maps and maps[Cave.ID]
  if type(def) ~= "table" then return nil end
  local from = maps[Cave.LOOKS_LIKE]
  if type(from) == "table" then
    for _, k in ipairs({ "palette", "environment", "environmentId", "landmark", "tilesetId" }) do
      if from[k] ~= nil then def[k] = from[k] end
    end
  end
  def.blocks = Cave.blocks()
  def.width, def.height, def.borderBlock = Cave.WIDTH, Cave.HEIGHT, Cave.BORDER
  def.warps, def.coordEvents, def.bgEvents, def.connections, def.callbacks, def.sceneScripts = {}, {}, {}, {}, {}, {}
  if o.music then def.music = o.music end
  local objs = placeObjects(def, o)
  data.gen2Scripts = data.gen2Scripts or {}
  data.gen2Text = data.gen2Text or {}
  for k, rows in pairs(Cave.scripts({ objs = objs, special = o.special, silence = o.silence,
    warpSfx = o.warpSfx, home = o.home })) do
    data.gen2Scripts[k] = rows
  end
  for k, body in pairs(Cave.texts({ tab = o.tab, kris = o.kris and o.kris.name })) do data.gen2Text[k] = body end
  return objs
end

return Cave
