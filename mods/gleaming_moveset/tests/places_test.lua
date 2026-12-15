-- Gleaming Moveset, PR 13 (docs/dev/moveset-plan.md): where the new TMs are
-- found and the five new tutors (src/Places.lua), and the tutors' sprite
-- (src/TutorSprite.lua), checked as tables and on stand-in game data.
--
-- No ROM: the maps, marts, scripts and palettes are stand-ins; the real
-- maps are the driver's (tests/drivers/places.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Places = require("mods.gleaming_moveset.src.Places")
local TutorSprite = require("mods.gleaming_moveset.src.TutorSprite")
local Machines = require("mods.gleaming_moveset.src.Machines")
local Moves = require("mods.gleaming_moveset.src.Moves")

local function has(list, x)
  for _, v in ipairs(list or {}) do if v == x then return true end end
  return false
end

-- ------------------------------------------------------------- the tables

local sources = Places.sources()
for _, move in ipairs(Machines.NEW) do
  T.check(sources[move] ~= nil, "TM " .. move .. " has a place")
end
for move in pairs(sources) do
  T.check(has(Machines.NEW, move) or has(Machines.TUTORS, move), "a place only for a new TM or tutor move: " .. move)
end
local tutored = {}
for _, t in ipairs(Places.TUTORS) do
  T.check(has(Machines.TUTORS, t.move), t.move .. " is a tutor move")
  T.check(not tutored[t.move], t.move .. ": one tutor")
  tutored[t.move] = true
end
for _, move in ipairs(Machines.TUTORS) do T.check(tutored[move], "a tutor for " .. move) end

-- Each new TM in one shop, a ball or a gift (never two of those); the
-- eight found ones also at Celadon.
local where = {}
for _, shop in ipairs(Places.SHOPS) do
  for _, move in ipairs(shop.moves) do
    T.check(where[move] == nil, move .. " placed once (shop " .. shop.town .. ")")
    where[move] = shop.town
  end
end
for _, b in ipairs(Places.BALLS) do
  T.check(where[b.move] == nil, b.move .. " placed once (ball)")
  where[b.move] = b.map
end
for _, g in ipairs(Places.GIFTS) do
  T.check(where[g.move] == nil, g.move .. " placed once (gift)")
  where[g.move] = g.map
end
T.eq(#Places.BALLS + #Places.GIFTS, 9, "six balls and three gifts")
local shelves = Places.shelves()
for _, move in ipairs(Places.found()) do
  T.check(has(shelves[Places.ALSO_SOLD], move), move .. " also sold at Celadon's TM floor")
end
for _, mart in ipairs({ 9, 10, 11, 12 }) do
  T.eq(shelves[mart][1], "FIRE_FANG", "Goldenrod 5F shelf " .. mart .. " starts with the fangs")
end

-- Flags: one each, past Crystal's 2048, none shared.
local flags = {}
for i in ipairs(Places.BALLS) do flags[#flags + 1] = Places.ballFlag(i) end
for i in ipairs(Places.GIFTS) do flags[#flags + 1] = Places.giftFlag(i) end
local seen = {}
for _, f in ipairs(flags) do
  T.check(f >= 2048, "flag " .. f .. " past Crystal's")
  T.check(not seen[f], "flag " .. f .. " once")
  seen[f] = true
end

-- Texts: every line fits Crystal's 18 columns.
local function lines(text)
  local out = {}
  for line in (text .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do out[#out + 1] = line end
  return out
end
-- A two- or three-byte letter (the accented E, the ellipsis) is one tile.
local function width(s) return #s:gsub("\195\169", "e"):gsub("\226\128\166", ".") end
local longest = 0
for who, t in pairs(Places.TEXT) do
  for part, text in pairs(t) do
    local body = text
    if who == "tutor" and part == "ask" then body = text:format("DRACO METEOR") end
    for _, line in ipairs(lines(body)) do
      T.check(width(line) <= 18, ("%s.%s fits: %q"):format(who, part, line))
      if width(line) > longest then longest = width(line) end
    end
  end
end

-- ------------------------------------------------------------ the content

local index = {}
for i, move in ipairs(Machines.NEW) do index["TM_" .. move] = 300 + i end
local function items(id) return index[id] end
local function moveName(move) return Moves.LIST[move] and Moves.LIST[move].name or move end
local content = Places.content(items, moveName)
-- Every script a row jumps to and every text it prints exists.
local broken = 0
for k, rows in pairs(content.scripts) do
  T.eq(rows[#rows].op, "end", k .. " ends")
  for _, row in ipairs(rows) do
    if row.script and not content.scripts[row.script] then broken = broken + 1 end
    if row.text and not content.texts[row.text] then broken = broken + 1 end
    if row.op == "verbosegiveitem" then T.check(type(row.item) == "number", k .. ": gives an item by number") end
  end
end
T.eq(broken, 0, "every jump and every text of the scripts exists")
for _, t in ipairs(Places.TUTORS) do
  local rows = content.scripts[Places.key("tutor", t.move)]
  local teach
  for _, row in ipairs(rows or {}) do
    if row.op == "modcommand" then teach = row end
  end
  T.check(teach and teach.verb == Places.TEACH and teach.args[1] == t.move, t.move .. ": the tutor's script teaches it")
  T.check(content.texts[Places.key("tutor", t.move, "ask")]:find(moveName(t.move), 1, true) ~= nil,
    t.move .. ": the tutor names the move")
end

local producer = content.scripts[Places.key("producer")]
T.eq(producer[3].op, "checkevent", "the producer first checks Team Rocket")
T.eq(producer[3].event, Places.EVENT_CLEARED_RADIO_TOWER, "with the director's flag")

-- ------------------------------------------------------------ the maps

local function fakeData()
  local maps = {}
  local function map(id, objects) maps[id] = { objects = objects or {} } end
  for _, r in ipairs(Places.BALLS) do map(r.map) end
  for _, r in ipairs(Places.GIFTS) do map(r.map) end
  for _, r in ipairs(Places.TUTORS) do map(r.map) end
  map("ROUTE_99", { { index = 1, type = Places.ITEMBALL, sprite = "SPRITE_POKE_BALL", spriteId = 84,
    movement = 1, itemball = { item = 36, quantity = 1 }, eventFlag = 1980, x = 1, y = 1,
    radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0, script = 7 } })
  table.insert(maps.LAKE_OF_RAGE.objects, { index = 7, x = 1, y = 1 })
  local data = {
    gen2Maps = maps,
    gen2Marts = { lists = {} },
    items = {},
  }
  for i = 1, 34 do data.gen2Marts.lists[i] = { "POTION" } end
  for id, n in pairs(index) do data.items[id] = { index = n } end
  return data
end
local data = fakeData()
T.check(Places.apply(data, TutorSprite.NAME, moveName), "apply runs on stand-in data")
local azalea = data.gen2Maps.LAKE_OF_RAGE.objects
T.eq(#azalea, 2, "Lake of Rage: its own person and the tutor")
T.eq(azalea[2].index, 8, "the tutor's index follows the map's")
T.eq(azalea[2].sprite, TutorSprite.NAME, "in the tutors' sprite")
T.eq(azalea[2].scriptKey, Places.key("tutor", "SIGNAL_BEAM"), "with its script")
local ball
for _, o in ipairs(data.gen2Maps.UNION_CAVE_1F.objects) do if o.gleamingMoveset == "ball:MUD_SHOT" then ball = o end end
T.check(ball and ball.type == Places.ITEMBALL and ball.spriteId == 84, "the ball copies one of Crystal's")
T.eq(ball and ball.itemball.item, index.TM_MUD_SHOT, "holding TM95 by its number")
T.eq(ball and ball.eventFlag, Places.ballFlag(1), "hidden by its own flag")
T.eq(ball and ball.script, nil, "without the template's script")
T.eq(data.gen2Maps.ROUTE_99.objects[1].itemball.item, 36, "the template is left as it was")
local radio = data.gen2Maps.RADIO_TOWER_1F.objects[1]
T.eq(radio.eventFlag, Places.EVENT_GOLDENROD_CIVILIANS, "the producer hides with the Goldenrod people")
T.eq(data.gen2Marts.lists[10][1], "POTION", "a mart keeps its own rows first")
T.eq(#data.gen2Marts.lists[10], 1, "no badge: Goldenrod sells none of the mod's TMs")
T.check(has(data.gen2Marts.lists[26], "TM_SNARL"), "the found TMs are at Celadon from the start")
T.check(data.gen2Text[Places.key("keeper", "give")] ~= nil, "the lines are in the game's texts")
T.check(data.gen2Scripts[Places.key("keeper")] ~= nil, "the scripts in its scripts")
local sizes = {}
for id, def in pairs(data.gen2Maps) do sizes[id] = #def.objects end
local martSize = #data.gen2Marts.lists[26]
Places.apply(data, TutorSprite.NAME, moveName)
local same = true
for id, def in pairs(data.gen2Maps) do same = same and #def.objects == sizes[id] end
T.check(same and #data.gen2Marts.lists[26] == martSize, "applying twice adds nothing")

-- ------------------------------------------------------------ the badges

-- Each shop opens with its town leader's badge (gpicart, 2026-12-15).
local function badgeSet(johto, kanto)
  local save = { player = { badges = {}, kantoBadges = {} } }
  for _, n in ipairs(johto or {}) do save.player.badges[n] = true end
  for _, n in ipairs(kanto or {}) do save.player.kantoBadges[n] = true end
  return Places.badges(save)
end
for _, shop in ipairs(Places.SHOPS) do
  T.check(shop.badge or shop.johto, shop.town .. ": waits for a badge")
end
local lists = data.gen2Marts.lists
Places.stock(lists, badgeSet({ "ZEPHYR" }))
T.eq(lists[3][2], "TM_AERIAL_ACE", "Falkner's badge: Violet sells AERIAL ACE")
T.eq(#lists[4], 1, "but not Azalea yet")
-- Position keys work too (the engine's other way of keeping badges).
Places.stock(lists, badgeSet({ 1, 2, 3 }))
T.eq(lists[10][2], "TM_FIRE_FANG", "Whitney's badge: Goldenrod's floor, the fangs first")
T.check(not has(lists[10], "TM_ICE_BEAM"), "but no ICE BEAM before eight badges")
T.check(not has(lists[17], "TM_FLAMETHROWER") and not has(lists[17], "TM_ICE_BEAM")
  and not has(lists[17], "TM_THUNDERBOLT"), "Mahogany never sells the three")
local eight = badgeSet({ "ZEPHYR", "HIVE", "PLAIN", "FOG", "MINERAL", "STORM", "GLACIER", "RISING" })
Places.stock(lists, eight)
for _, move in ipairs({ "ICE_BEAM", "THUNDERBOLT", "FLAMETHROWER" }) do
  for _, mart in ipairs({ 9, 10, 11, 12 }) do
    T.check(has(lists[mart + 1], "TM_" .. move), move .. " at Goldenrod 5F shelf " .. mart .. " with eight badges")
  end
end
T.eq(#lists[17], 2, "Mahogany: HAIL alone")
T.check(has(lists[22], "TM_DARK_PULSE"), "Lavender (no gym) from the eight Johto badges")
local size = #lists[10]
Places.stock(lists, eight)
T.eq(#lists[10], size, "stocking twice adds nothing")
Places.stock(lists, badgeSet({ "ZEPHYR" }))
T.eq(#lists[10], 1, "badges gone (another save): the rows go too")
T.eq(lists[10][1], "POTION", "and Crystal's own stay")
T.check(not has(lists[31], "TM_PSYCHO_CUT"), "PSYCHO CUT waits for Sabrina")
Places.stock(lists, badgeSet({}, { "MARSH" }))
T.check(has(lists[31], "TM_PSYCHO_CUT"), "and Saffron sells it then")
local inRuins = false
for _, b in ipairs(Places.BALLS) do inRuins = inRuins or b.move == "PSYCHO_CUT" end
T.check(not inRuins, "no PSYCHO CUT ball in the Ruins of Alph")
T.eq(Places.giftFlag(1), Places.FIRST_EVENT + 6, "the gifts' flags after the six ball slots")

-- The power rule (Gleaming Crystal's): every place gives its move only
-- where the player already has the badges for it, in Crystal's order.
local Moves2 = require("mods.gleaming_moveset.src.Moves")
local Modern = require("mods.gleaming_moveset.src.ModernNumbers")
-- Crystal's own moves among the new TMs, at their Crystal power.
local CRYSTAL_POWER = { ROCK_SLIDE = 75, EXPLOSION = 250, ICE_BEAM = 95, THUNDERBOLT = 95,
  FLAMETHROWER = 95, FALSE_SWIPE = 40 }
local function power(move)
  if Places.POWER[move] then return Places.POWER[move] end
  local d = Moves2.LIST[move]
  if d then return d.power or 0 end
  local m = Modern.MOVES[move]
  if m and m.power then return m.power end
  return CRYSTAL_POWER[move] or 0
end
T.eq(Places.powerCap(4), 60, "four badges: 60 at most")
T.eq(Places.powerCap(5), 80, "five: 80")
T.eq(Places.powerCap(8), math.huge, "eight: anything")
local function fits(place, move, badges)
  if Places.KEPT[move] then return end
  local p = power(move)
  T.check(p <= Places.powerCap(badges), ("%s: %s (%d power) with %d badges"):format(place, move, p, badges))
end
for _, shop in ipairs(Places.SHOPS) do
  for _, move in ipairs(shop.moves) do fits(shop.town, move, Places.shopBadges(shop)) end
end
for _, b in ipairs(Places.BALLS) do fits(b.map, b.move, b.badges) end
for _, g in ipairs(Places.GIFTS) do fits(g.map, g.move, g.badges) end
for _, t in ipairs(Places.TUTORS) do fits(t.map, t.move, t.badges) end
T.check(has(Places.shelves()[4], "SHADOW_CLAW") and not has(Places.shelves()[14], "SHADOW_CLAW"),
  "SHADOW CLAW is Cianwood's now")
T.check(not has(Places.shelves()[3], "X_SCISSOR"), "X-SCISSOR is no longer Azalea's")

-- ------------------------------------------------------------ the sprite

-- The sheet: 16 x 96, four shades, from the rows.
local pixels = {}
local function newImageData(w, h)
  local img = { w = w, h = h }
  img.setPixel = function(_, x, y, r) pixels[#pixels + 1] = { x, y, r } end
  return img
end
local sheet = TutorSprite.bake(newImageData)
T.eq(sheet.w, 16, "16 wide")
T.eq(sheet.h, 96, "six frames high")
T.eq(#pixels, 16 * 96, "every pixel set")
T.eq(#TutorSprite.FRAMES_ROWS, 6, "six frames")
for i, rows in ipairs(TutorSprite.FRAMES_ROWS) do
  T.eq(#rows, 16, "frame " .. i .. " has 16 rows")
  for _, row in ipairs(rows) do
    T.eq(#row, 16, "frame " .. i .. " rows are 16 wide")
    T.check(not row:find("[^%.ld#]"), "frame " .. i .. " uses the four shades")
  end
end
local composed = {}
TutorSprite.install({ compose = function(path, build) composed[path] = build end }, newImageData)
T.check(type(composed[TutorSprite.IMAGE]) == "function", "the sheet is composed, not a file")

-- The record, the palette, who is dressed.
local red = { { 222, 255, 222 }, { 255, 156, 82 }, { 255, 58, 8 }, { 0, 0, 0 } }
local game = {
  gen2Sprites = { SPRITE_SAGE = { id = "SPRITE_SAGE", image = "sage.png", frames = 6, walker = true,
    palette = "PAL_OW_BROWN", paletteId = 3 } },
  gen2Palettes = { objects = { DAY = { red }, NITE = { red } } },
  gen2Constants = { specialOrder = { "HealParty", "MoveTutor" } },
  gen2Scripts = {
    ["1:0"] = { { op = "faceplayer" }, { op = "iffalse", script = "1:1" } },
    ["1:1"] = { { op = "special", id = 1 }, { op = "end" } },
    ["2:0"] = { { op = "special", id = 0 } },
  },
  gen2Maps = { GOLDENROD_CITY = { objects = {
    { sprite = "SPRITE_POKEFAN_M", spriteId = 45, palette = 8, scriptKey = "1:0" },
    { sprite = "SPRITE_YOUNGSTER", scriptKey = "2:0" },
  } } },
}
T.eq(TutorSprite.specialId(game.gen2Constants), 1, "MoveTutor's number from the game's order")
T.eq(TutorSprite.apply(game), 1, "one of Crystal's people teaches a move")
local def = game.gen2Sprites[TutorSprite.NAME]
T.check(def and def.image == TutorSprite.IMAGE and def.paletteId == TutorSprite.PALETTE_ID and def.walker,
  "the record: the sage's, on the sheet and the ninth palette")
T.eq(game.gen2Sprites.SPRITE_SAGE.image, "sage.png", "the sage is left as it was")
local tutor = game.gen2Maps.GOLDENROD_CITY.objects[1]
T.eq(tutor.sprite, TutorSprite.NAME, "the tutor is dressed, through the branch his script takes")
T.eq(tutor.palette, 0, "on the sprite's own palette")
T.eq(game.gen2Maps.GOLDENROD_CITY.objects[2].sprite, "SPRITE_YOUNGSTER", "nobody else")
local purple = game.gen2Palettes.objects.DAY[TutorSprite.PALETTE_ID + 1]
T.check(purple and purple[2][1] == 255 and purple[3][1] == TutorSprite.PURPLE[1] and purple[4][1] == 0,
  "the ninth palette: the first's skin and black, a purple gown")
T.check(game.gen2Palettes.objects.NITE[TutorSprite.PALETTE_ID + 1] ~= nil, "for every time of day")
T.eq(red[3][1], 255, "the first palette is left as it was")

T.finish("gleaming_moveset places")
