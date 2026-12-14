-- Route 22, three years ago (docs/dev/celebi-plan.md, pull request 3).
--
-- A map of the mod's own, CELEBI_ROUTE_22_PAST: Crystal's Route 22 as the
-- player's ROM has it (blocks, tiles, colours, song, the League sign), with
-- its door to the League gate walled up and no way out by foot.  Celebi
-- brings the player in front of the gate, where Giovanni tells young Silver
-- that Team Rocket is finished; he walks off east, towards Viridian, stopping
-- by the player on the way; Silver runs into the player and follows him.
-- With Gleaming Rivals, Kris (or Chris) came along and has a word.  Then
-- Celebi glows again and takes the player on to the cave under Tohjo Falls
-- (src/Cave.lua), or back to the shrine when there is no cave.
--
--   PastRoute.record()            the map, for mod.content.maps:register
--   PastRoute.apply(data, o)      the map's blocks and objects, the scripts,
--                                 movements and texts; again on every call,
--                                 putting back what is its own
--   PastRoute.hookShrine(data, k) the shrine's bg event asks the mod first;
--                                 the ball's placing is marked for the mod
--
-- Pure but for the game's data tables `apply` and `hookShrine` write.
local PastRoute = {}

PastRoute.ID = "CELEBI_ROUTE_22_PAST"
-- Route 22's own group (Kanto's routes, 23), past Crystal's last map there.
PastRoute.GROUP, PastRoute.MAP = 23, 120
PastRoute.FROM = "ROUTE_22"
PastRoute.KEY = "gleaming_celebi:past"
PastRoute.TAG = "gleaming_celebi:past"

local function key(name) return PastRoute.KEY .. ":" .. name end
PastRoute.key = key

-- The mod commands the scripts run (main.lua registers them).
PastRoute.OPEN = "gleaming_celebi:trip_open"    -- scriptVar 1 when the trip opens
PastRoute.PREP = "gleaming_celebi:trip_prep"    -- the past's objects, before the warp
PastRoute.KRIS = "gleaming_celebi:trip_kris"    -- scriptVar 1 when Kris came along
PastRoute.PLACED = "gleaming_celebi:placed"     -- the shrine's ball was just placed

-- Event flags of the three objects, past Crystal's 2048 and the other
-- Gleaming mods' (rivals 4600-4731, frontier 4800-): set = gone.
PastRoute.FLAG = { giovanni = 4950, silver = 4951, kris = 4952 }

-- Cells (Route 22's own: the gate's door is (13,5)).  The player lands in
-- front of the gate facing left, Giovanni and Silver face each other to
-- the player's left, Kris stands at the player's right.
PastRoute.PLAYER = { x = 14, y = 6 }
PastRoute.AT = {
  giovanni = { x = 12, y = 6, facing = "right" },
  silver = { x = 13, y = 6, facing = "left" },
  kris = { x = 15, y = 6, facing = "left" },
}
PastRoute.DOOR = { x = 13, y = 5 }
PastRoute.ORDER = { "giovanni", "silver", "kris" }

-- SPRITEMOVEDATA_STANDING_DOWN/UP/LEFT/RIGHT.
PastRoute.STANDING = { down = 6, up = 7, left = 8, right = 9 }
-- macros/scripts/movement.asm: turn_head 0x00, slow_step 0x08, step 0x0c,
-- big_step 0x10, each + the direction; step_end 0x47.
local DIR = { down = 0, up = 1, left = 2, right = 3 }
PastRoute.DIR = DIR
local KIND = { turn = 0x00, slow = 0x08, step = 0x0c, run = 0x10 }
function PastRoute.bytes(list)
  local out = {}
  for _, m in ipairs(list) do
    for _ = 1, m[3] or 1 do out[#out + 1] = KIND[m[1]] + DIR[m[2]] end
  end
  out[#out + 1] = 0x47
  return out
end

-- The walks: Giovanni under Silver to the gap in the ledge, below the
-- player, facing up; then down the gap and east along the road.  Silver
-- after him, the last step a run into the player.
PastRoute.WALKS = {
  giovanni_in = { { "step", "down" }, { "step", "right" }, { "step", "right" }, { "turn", "up" } },
  giovanni_out = { { "step", "down", 5 }, { "step", "right", 6 } },
  silver_in = { { "step", "down" }, { "run", "right" }, { "turn", "up" } },
  silver_out = { { "run", "down", 5 }, { "run", "right", 6 } },
}

-- Giovanni: Crystal has no sprite of him.  The ROM's Rocket (the
-- executives' own sprite) in a black suit, the skin kept (the owner's pick
-- among the Rocket, a Cooltrainer and the Gentleman); his colours are
-- painted over a palette slot no Rocket of Crystal's wears
-- (PastRoute.slotFor), so the sprite's colour cache keeps them apart.
PastRoute.LOOK = {
  giovanni = { sprite = "SPRITE_ROCKET", light = { 248, 184, 136 }, dark = { 48, 40, 48 } },
  silver = { sprite = "SPRITE_RIVAL" },
}

-- Crystal's text: \n the second line, \v scrolls on, \f a new box; 18
-- glyphs a line, {RIVAL} and {PLAYER} counted as 7.  The speaker goes in
-- front (or on Gleaming UI's tab): PastRoute.NAMES.
PastRoute.NAMES = { giovanni = "GIOVANNI", silver = "{RIVAL}" }
PastRoute.LINES = {
  { "giovanni", "{RIVAL}, listen.\fI lost to a child\ntoday."
    .. "\fA boss who loses\nlike that leads\vno one.\fTEAM ROCKET is\nfinished." },
  { "silver", "You're quitting?\fYou always said\npower is all that\vmatters!" },
  { "giovanni", "It is.\fSo I'll go and\ngrow strong again,\valone.\fDo the same, if\nyou can." },
  -- by the player
  { "giovanni", "…That look in\nyour eyes.\fIt's just like\nthat boy's." },
  -- Silver, after running into the player
  { "silver", "Out of my way!\fHe ran from one\nkid.\fI'll never be\nweak like him.\vNever!" },
}
PastRoute.KRIS_LINE = "That red-haired\nboy… Wasn't that\v{RIVAL}?"
PastRoute.TEXT = {
  glow = "CELEBI is glowing…\fIt wants to take\nyou somewhere.\vGo with it?",
  back = "CELEBI is glowing\nagain!",
}
PastRoute.WIDTH = 18

-- A line's width in glyphs: {PLAYER} and {RIVAL} as 7, the ellipsis as one.
function PastRoute.width(line)
  return #(line:gsub("{PLAYER}", "ABCDEFG"):gsub("{RIVAL}", "ABCDEFG"):gsub("\226\128\166", "."))
end

-- A box's words laid out again in lines of WIDTH, \n then \v.
function PastRoute.reflow(box)
  local words = {}
  for w in box:gsub("[\n\v]", " "):gmatch("%S+") do words[#words + 1] = w end
  local lines, cur = {}, nil
  for _, w in ipairs(words) do
    if cur and PastRoute.width(cur .. " " .. w) <= PastRoute.WIDTH then cur = cur .. " " .. w
    else
      if cur then lines[#lines + 1] = cur end
      cur = w
    end
  end
  if cur then lines[#lines + 1] = cur end
  local out = lines[1] or ""
  for i = 2, #lines do out = out .. (i == 2 and "\n" or "\v") .. lines[i] end
  return out
end

-- A line with who says it: `tab` true, "NAME: " in front of every box (the
-- speaker tab takes it off); false, in front of the first box, laid out
-- again, as Crystal writes "ELM: ".
function PastRoute.spoken(name, text, tab)
  local boxes = {}
  for box in (text .. "\f"):gmatch("(.-)\f") do boxes[#boxes + 1] = box end
  if tab then
    for i, box in ipairs(boxes) do boxes[i] = name .. ": " .. box end
  else
    boxes[1] = PastRoute.reflow(name .. ": " .. boxes[1])
  end
  return table.concat(boxes, "\f")
end

-- o.tab (the speaker tab is on), o.kris (Kris's name, or nil).
function PastRoute.texts(o)
  o = o or {}
  local t = {}
  for i, line in ipairs(PastRoute.LINES) do
    t[key("line:" .. i)] = PastRoute.spoken(PastRoute.NAMES[line[1]], line[2], o.tab)
  end
  t[key("kris")] = PastRoute.spoken(o.kris or "KRIS", PastRoute.KRIS_LINE, o.tab)
  for name, body in pairs(PastRoute.TEXT) do t[key(name)] = body end
  return t
end

local function say(rows, text)
  rows[#rows + 1] = { op = "opentext" }
  rows[#rows + 1] = { op = "writetext", text = text }
  rows[#rows + 1] = { op = "waitbutton" }
  rows[#rows + 1] = { op = "closetext" }
end

local function push(rows, row) if row then rows[#rows + 1] = row end end

-- The scripts.  o: objs { [who] = object number }, original (the shrine's
-- own script key), music { rocket, rival } (playmusic ids or nil),
-- special(name) (a special's id or nil), sfx (the bump's sound id or
-- nil), home { group, map, x, y } (where Celebi takes the player next: the
-- cave, or the shrine), after (the script that goes on there, or nil).
function PastRoute.scripts(o)
  o = o or {}
  local objs = o.objs or {}
  local special = o.special or function() return nil end
  local fadeOut, fadeIn = special("FadeOutToWhite"), special("FadeInFromWhite")
  local function flashOut(rows)
    push(rows, o.warpSfx and { op = "playsound", id = o.warpSfx })
    push(rows, fadeOut and { op = "special", id = fadeOut })
    rows[#rows + 1] = { op = "pause", frames = 20 }
  end
  local function flashIn(rows)
    push(rows, fadeIn and { op = "special", id = fadeIn })
    rows[#rows + 1] = { op = "pause", frames = 20 }
  end
  local s = {}

  -- The shrine: the mod first, Crystal's own script otherwise.
  s[key("shrine")] = {
    { op = "modcommand", verb = PastRoute.OPEN },
    { op = "iftrue", script = key("trip") },
    { op = "sjump", script = o.original },
  }
  s[key("no")] = { { op = "closetext" }, { op = "end" } }

  -- Celebi glows, the screen goes white, and the player is in the past.
  local trip = {
    { op = "opentext" },
    { op = "writetext", text = key("glow") },
    { op = "yesorno" },
    { op = "iffalse", script = key("no") },
    { op = "closetext" },
    { op = "modcommand", verb = PastRoute.PREP },
  }
  flashOut(trip)
  trip[#trip + 1] = { op = "warpfacing", facing = DIR.left, group = PastRoute.GROUP, map = PastRoute.MAP,
    x = PastRoute.PLAYER.x, y = PastRoute.PLAYER.y }
  flashIn(trip)
  -- Giovanni and Silver, by the gate.
  push(trip, o.music and o.music.rocket and { op = "playmusic", id = o.music.rocket })
  local G, S, K = objs.giovanni, objs.silver, objs.kris
  say(trip, key("line:1"))
  say(trip, key("line:2"))
  say(trip, key("line:3"))
  -- He walks under Silver to the ledge's gap, below the player.
  trip[#trip + 1] = { op = "applymovement", object = G, movement = key("giovanni_in") }
  trip[#trip + 1] = { op = "turnobject", object = 0, facing = DIR.down }
  say(trip, key("line:4"))
  trip[#trip + 1] = { op = "applymovement", object = G, movement = key("giovanni_out") }
  trip[#trip + 1] = { op = "disappear", object = G, args = { G } }
  -- Silver runs after him, into the player.
  push(trip, o.music and o.music.rival and { op = "playmusic", id = o.music.rival })
  trip[#trip + 1] = { op = "applymovement", object = S, movement = key("silver_in") }
  push(trip, o.sfx and { op = "playsound", id = o.sfx })
  trip[#trip + 1] = { op = "showemote", emote = 0, object = 0, frames = 15 }
  say(trip, key("line:5"))
  trip[#trip + 1] = { op = "applymovement", object = S, movement = key("silver_out") }
  trip[#trip + 1] = { op = "disappear", object = S, args = { S } }
  -- Kris, when Gleaming Rivals brought them along.
  trip[#trip + 1] = { op = "modcommand", verb = PastRoute.KRIS }
  trip[#trip + 1] = { op = "iftrue", script = key("kris") }
  trip[#trip + 1] = { op = "sjump", script = key("home") }
  s[key("trip")] = trip

  local kris = {
    { op = "turnobject", object = K, facing = DIR.left },
    { op = "turnobject", object = 0, facing = DIR.right },
  }
  say(kris, key("kris"))
  kris[#kris + 1] = { op = "sjump", script = key("home") }
  s[key("kris")] = kris

  -- Celebi glows again and takes the player back.
  local home = {}
  say(home, key("back"))
  flashOut(home)
  local h = o.home or {}
  home[#home + 1] = { op = "warpfacing", facing = DIR.up, group = h.group, map = h.map, x = h.x, y = h.y }
  flashIn(home)
  -- The trip goes on (the cave, pull request 4), or ends here.
  home[#home + 1] = o.after and { op = "sjump", script = o.after } or { op = "end" }
  s[key("home")] = home
  return s
end

function PastRoute.movements()
  local mv = {}
  for name, list in pairs(PastRoute.WALKS) do mv[key(name)] = PastRoute.bytes(list) end
  return mv
end

local function blank()
  return {
    generation = 2, palette = "PALETTE_AUTO", phoneService = false, source = "gleaming_celebi",
    warps = {}, coordEvents = {}, bgEvents = {}, callbacks = {}, connections = {},
    sceneScripts = {}, objects = {},
  }
end

-- The map as registered: Route 22's size and tiles, an empty ground; `apply`
-- copies the rest from the player's own Route 22 once the game is up.
function PastRoute.record()
  local def = blank()
  def.id, def.group, def.map = PastRoute.ID, PastRoute.GROUP, PastRoute.MAP
  def.tileset, def.tilesetId = "TILESET_KANTO", 3
  def.width, def.height, def.borderBlock = 20, 9, 0
  def.blocks = {}
  for i = 1, def.width * def.height do def.blocks[i] = 0 end
  def.environment, def.environmentId = "ROUTE", 2
  def.music, def.landmark = 3, 87
  return def
end

local function copy(t)
  local out = {}
  for i, v in ipairs(t or {}) do out[i] = v end
  return out
end

local function same(a, b)
  if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then return false end
  for i = 1, #a do if a[i] ~= b[i] then return false end end
  return true
end

-- A block id for these tiles and collisions: an existing one that matches,
-- else a new one at the end of the tileset (as Gleaming House does).
function PastRoute.block(ts, tiles, coll)
  for id = 1, #ts.blocks do
    if same(ts.blocks[id], tiles) and same(ts.collision[id], coll) then return id - 1 end
  end
  local id = #ts.blocks + 1
  ts.blocks[id], ts.collision[id] = tiles, coll
  return id - 1
end

-- The door's block with the door's cell a wall like the cell beside it:
-- Celebi brings the player, no one walks into the gate.
function PastRoute.walledDoor(ts, blockId, cell)
  local coll = copy(ts.collision[blockId + 1])
  local i = (cell.y % 2) * 2 + (cell.x % 2) + 1
  local beside = (cell.x % 2 == 1) and i - 1 or i + 1
  coll[i] = coll[beside]
  return PastRoute.block(ts, copy(ts.blocks[blockId + 1]), coll)
end

-- A palette slot (0-7) that no object of Crystal's with this sprite wears,
-- and not the sprite's own: painting it never shows on anyone else.
function PastRoute.slotFor(maps, sprite, own)
  local used = { [own or 0] = true }
  for _, def in pairs(maps or {}) do
    if type(def) == "table" and type(def.objects) == "table" and def.id ~= PastRoute.ID then
      for _, obj in ipairs(def.objects) do
        if obj.sprite == sprite and obj.palette and obj.palette ~= 0 then used[obj.palette % 8] = true end
      end
    end
  end
  for slot = 7, 1, -1 do
    if not used[slot] then return slot end
  end
  return nil
end
-- PAL_NPC_*: the slot with bit 3, the "not the sprite's own" marker.
function PastRoute.npcPalette(slot) return slot and (8 + slot) or 0 end

local function nextObject(def, who)
  for i, obj in ipairs(def.objects) do
    if obj.gleamingCelebi == who then return obj, i end
  end
  local obj = { type = 0, radius = { x = 0, y = 0 }, hours = { -1, -1 }, sight = 0, gleamingCelebi = who }
  table.insert(def.objects, obj)
  obj.index = #def.objects
  return obj, #def.objects
end

-- The map's look from the player's own Route 22, its door walled up.
local function copyRoute(data, def, from)
  for _, k in ipairs({ "tileset", "tilesetId", "width", "height", "borderBlock", "palette", "music",
    "environment", "environmentId", "landmark", "fishGroup" }) do
    if from[k] ~= nil then def[k] = from[k] end
  end
  def.blocks = copy(from.blocks)
  def.warps, def.coordEvents, def.connections, def.callbacks, def.sceneScripts = {}, {}, {}, {}, {}
  def.bgEvents = {}
  for _, bg in ipairs(from.bgEvents or {}) do
    local c = {}
    for k, v in pairs(bg) do c[k] = v end
    def.bgEvents[#def.bgEvents + 1] = c
  end
  local ts = data.gen2Tilesets and data.gen2Tilesets[def.tileset]
  local d = PastRoute.DOOR
  local at = math.floor(d.y / 2) * def.width + math.floor(d.x / 2) + 1
  if ts and ts.blocks and ts.collision and def.blocks[at] then
    def.blocks[at] = PastRoute.walledDoor(ts, def.blocks[at], d)
  end
end

-- Giovanni, Silver and Kris at their cells.  Answers { [who] = object number }.
local function placeObjects(def, o)
  def.objects = def.objects or {}
  local objs = {}
  for _, who in ipairs(PastRoute.ORDER) do
    local obj, n = nextObject(def, who)
    local spot = PastRoute.AT[who]
    obj.x, obj.y, obj.movement = spot.x, spot.y, PastRoute.STANDING[spot.facing]
    obj.eventFlag = PastRoute.FLAG[who]
    obj.palette = 0
    obj.scriptKey = nil
    if who == "kris" then
      obj.sprite = (o.kris and o.kris.sprite) or "SPRITE_KRIS"
    else
      obj.sprite = PastRoute.LOOK[who].sprite
    end
    if who == "giovanni" then obj.palette = PastRoute.npcPalette(o.slot) end
    objs[who] = n + 1
  end
  return objs
end

-- o = { special = function(name), music = { rocket, rival }, sfx (the bump's
--       Sfx_Tackle), warpSfx (Sfx_WarpTo), tab, kris = { name, sprite } or
--       nil, original (the shrine's key), home = { group, map, x, y },
--       after (the script that goes on at home, or nil),
--       slot (Giovanni's palette slot) }
-- Answers { [who] = object number }, or nil when Route 22 is not there.
function PastRoute.apply(data, o)
  o = o or {}
  local maps = data and data.gen2Maps
  local def = maps and maps[PastRoute.ID]
  local from = maps and maps[PastRoute.FROM]
  if type(def) ~= "table" or type(from) ~= "table" then return nil end
  copyRoute(data, def, from)
  local objs = placeObjects(def, o)
  data.gen2Scripts = data.gen2Scripts or {}
  data.gen2Scripts.movements = data.gen2Scripts.movements or {}
  data.gen2Text = data.gen2Text or {}
  for k, rows in pairs(PastRoute.scripts({ objs = objs, original = o.original, music = o.music,
    special = o.special, sfx = o.sfx, warpSfx = o.warpSfx, home = o.home, after = o.after })) do
    data.gen2Scripts[k] = rows
  end
  for k, bytes in pairs(PastRoute.movements()) do data.gen2Scripts.movements[k] = bytes end
  for k, body in pairs(PastRoute.texts({ tab = o.tab, kris = o.kris and o.kris.name })) do data.gen2Text[k] = body end
  return objs
end

-- Giovanni's colours: the sprite's palette with the skin and the suit his.
function PastRoute.colors(who, colors)
  local look = PastRoute.LOOK[who]
  if not (look and look.dark and type(colors) == "table" and colors[3]) then return colors end
  local out = {}
  for i, c in ipairs(colors) do out[i] = c end
  out[2] = { look.light[1], look.light[2], look.light[3] }
  out[3] = { look.dark[1], look.dark[2], look.dark[3] }
  return out
end

-- ------------------------------------------------------------ the shrine

-- The scripts a key leads to (its branches and jumps), in order.
local function reached(scripts, start)
  local seen, order, queue = {}, {}, { start }
  while #queue > 0 do
    local k = table.remove(queue, 1)
    if type(k) == "string" and not seen[k] and type(scripts[k]) == "table" then
      seen[k] = true
      order[#order + 1] = k
      for _, row in ipairs(scripts[k]) do
        if type(row) == "table" and type(row.script) == "string" then queue[#queue + 1] = row.script end
      end
    end
  end
  return order
end

-- Crystal's shrine in Ilex Forest: the bg event whose script first asks
-- EVENT_FOREST_IS_RESTLESS (`restless`).  Answers the bg event and its own
-- script key (the original, also once the mod's is in its place).
function PastRoute.findShrine(data, restless)
  local maps = data and data.gen2Maps
  local forest = maps and maps.ILEX_FOREST
  local scripts = data and data.gen2Scripts
  if type(forest) ~= "table" or type(scripts) ~= "table" then return nil end
  for _, bg in ipairs(forest.bgEvents or {}) do
    local own = bg.gleamingCelebiOriginal or bg.scriptKey
    local rows = own and scripts[own]
    local first = type(rows) == "table" and rows[1]
    if type(first) == "table" and first.op == "checkevent" and first.event == restless then
      return bg, own, forest
    end
  end
  return nil
end

-- The shrine's bg event runs the mod's script (which asks whether the trip
-- opens, else jumps to Crystal's own); after Crystal's `takeitem GS_BALL`
-- the mod hears the ball placed.  o = { restless (the event's id), gsBall
-- (the item's id) }.  Answers the shrine's bg event and its original key.
function PastRoute.hookShrine(data, o)
  o = o or {}
  local bg, original, forest = PastRoute.findShrine(data, o.restless)
  if not bg then return nil end
  bg.gleamingCelebiOriginal = original
  bg.scriptKey = key("shrine")
  local scripts = data.gen2Scripts
  for _, k in ipairs(reached(scripts, original)) do
    local rows = scripts[k]
    for i, row in ipairs(rows) do
      local args = type(row) == "table" and row.args
      if row.op == "takeitem" and args and args[1] == o.gsBall then
        local nxt = rows[i + 1]
        if not (type(nxt) == "table" and nxt.op == "modcommand" and nxt.verb == PastRoute.PLACED) then
          table.insert(rows, i + 1, { op = "modcommand", verb = PastRoute.PLACED })
        end
        break
      end
    end
  end
  return bg, original, forest
end

return PastRoute
