-- Gleaming House PR 8 (docs/dev/house-plan.md): the basement
-- (src/Basement.lua), the clerk's rows (src/Shop.lua), the record player's
-- songs (src/Songs.lua) and the dummy's rules (src/Dummy.lua).  Pure Lua, no
-- ROM: the tileset, the marts and the songs are small stand-ins.  The real
-- basement (walked, bought, fought in) is the driver's
-- (tests/drivers/basement.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Basement = require("mods.gleaming_house.src.Basement")
local Room = require("mods.gleaming_house.src.Room")
local Shop = require("mods.gleaming_house.src.Shop")
local Songs = require("mods.gleaming_house.src.Songs")
local Dummy = require("mods.gleaming_house.src.Dummy")

local function tileset()
  local ts = { blocks = {}, collision = {} }
  for id = 0, 127 do
    local tiles = {}
    for i = 1, 16 do tiles[i] = id * 16 + i end
    ts.blocks[id + 1] = tiles
    ts.collision[id + 1] = { 0, 0, 7, 7 }
  end
  return ts
end

local function fake()
  local ts = tileset()
  local maps = {
    [Basement.ID] = Basement.record(),
    [Room.ID] = Room.record(),
    PLAYERS_HOUSE_1F = { tileset = Basement.TILESET, tilesetId = Basement.TILESET_ID },
    PLAYERS_HOUSE_2F = { tileset = Room.TILESET, tilesetId = Room.TILESET_ID, bgEvents = {} },
    CHERRYGROVE_GYM_SPEECH_HOUSE = { music = 38, palette = "PALETTE_DAY", environment = "INDOOR",
      environmentId = 4, landmark = 3 },
  }
  return { gen2Maps = maps, gen2Tilesets = { [Basement.TILESET] = ts, [Room.TILESET] = tileset() } },
    maps[Basement.ID], ts
end

local function at(def, x, y) return def.blocks[y * def.width + x + 1] end
local function hasOf(list)
  local set = {}
  for _, k in ipairs(list) do set[k] = true end
  return function(k) return set[k] == true end
end

-- The record: Cherrygrove's group, the house's range, a whole grid.
do
  local r = Basement.record()
  T.eq(r.group, 26, "in Cherrygrove's group")
  T.eq(r.map, 112, "number 112")
  T.eq(#r.blocks, r.width * r.height, "a whole grid")
  T.eq(r.width * 2, 12, "12 cells wide")
  T.eq(r.height * 2, 8, "8 cells high")
end

-- Bare: nothing bought.
do
  local data, def, ts = fake()
  T.check(Basement.apply(data, { roomWarp = 3 }), "set")
  T.eq(def.music, 38, "Cherrygrove's houses' song")
  T.eq(at(def, 5, 0), Basement.B.STAIRS, "the stairs up, north-east")
  local left, right = at(def, 3, 1), at(def, 4, 1)
  T.check(left >= 128 and right >= 128 and left ~= right, "the counter is two blocks of its own")
  local src = ts.blocks[Basement.B.COUNTER + 1]
  local under = ts.blocks[Basement.BOTTOM + 1] or {}
  T.eq(ts.blocks[left + 1][5], src[9], "its left end is the kitchen counter's")
  T.eq(ts.blocks[left + 1][8], src[10], "and it runs on to the right")
  T.eq(ts.blocks[right + 1][5], src[10], "the right half runs on from the left")
  T.eq(ts.blocks[right + 1][8], src[12], "and ends as Crystal's")
  T.eq(ts.blocks[left + 1][9], src[13], "its body under the top")
  T.eq(ts.blocks[left + 1][13], under[1] or src[13], "closed at the bottom (block 27's edge)")
  T.eq(ts.blocks[right + 1][16], under[4] or src[16], "on both halves")
  T.eq(ts.collision[left + 1][3], 0x90, "its counter cells are talked across")
  T.eq(#def.warps, 1, "one warp")
  T.eq(def.warps[1].x .. "," .. def.warps[1].y, "11,0", "on the stairs")
  T.check(def.warps[1].destMap == Room.ID and def.warps[1].destWarp == 3, "up to the room's stairs")
  T.eq(#def.bgEvents, 0, "nothing to read")
  T.eq(#def.objects, 0, "no one")
  -- Again: the same blocks, no new ones.
  local n = #ts.blocks
  Basement.apply(data, { roomWarp = 3 })
  T.eq(#ts.blocks, n, "the counter's blocks are made once")
  T.eq(at(def, 3, 1), left, "the same counter")
end

-- Bought.
do
  local data, def = fake()
  Basement.apply(data, { has = hasOf({ "record", "shop", "dummy" }), scripts = { x = { { op = "end" } } } })
  T.eq(#def.bgEvents, 0, "the record player is the room's")
  T.eq(#def.objects, 2, "the clerk and the dummy")
  local clerk = def.objects[1]
  T.eq(clerk.sprite, "SPRITE_CLERK", "the clerk")
  T.eq(clerk.x .. "," .. clerk.y, "7,2", "behind the counter")
  T.eq(def.objects[2].sprite, "SPRITE_SUDOWOODO", "the dummy")
  T.check(data.gen2Scripts.x ~= nil, "the scripts written")
  -- Sold back (the debug tab): gone again.
  Basement.apply(data, { has = hasOf({ "shop" }) })
  T.eq(#def.objects, 1, "the clerk alone")
end

-- The room's stairs open with the basement.
do
  local data = fake()
  local room = data.gen2Maps[Room.ID]
  Room.apply(data, { townWarp = 6 })
  T.eq(#room.warps, 2, "no basement: the rug only")
  Room.apply(data, { townWarp = 6, basement = Basement.ID })
  T.eq(#room.warps, 3, "the stairs' warp")
  local w = room.warps[Room.STAIRS_WARP]
  T.check(w.x == Room.STAIRS.x and w.y == Room.STAIRS.y and w.destMap == Basement.ID, "down to the basement")
  T.eq(at(room, 5, 0), Room.B.STAIRS, "Crystal's stairs block")
  for _, e in ipairs(room.bgEvents) do
    T.check(e.scriptKey ~= Room.SCRIPT_STAIRS, "no \"Not yet!\" line")
  end
end

-- The RECORD PLAYER is the room's radio.
do
  local data = fake()
  local room = data.gen2Maps[Room.ID]
  data.gen2Maps.PLAYERS_HOUSE_2F.bgEvents = { { x = 3, y = 1, kind = 0, scriptKey = "radio" } }
  local function radioKey()
    for _, e in ipairs(room.bgEvents) do
      if e.x == Room.RADIO.x and e.y == Room.RADIO.y then return e.scriptKey end
    end
  end
  Room.apply(data, { townWarp = 6 })
  T.eq(radioKey(), "radio", "not bought: the bedroom's radio")
  Room.apply(data, { townWarp = 6, record = true })
  T.eq(radioKey(), Room.SCRIPT_RADIO, "bought: the radio asks first")
  local rows = data.gen2Scripts[Room.SCRIPT_RADIO]
  local verb, jump
  for _, r in ipairs(rows) do
    if r.op == "modcommand" then verb = r.verb end
    if r.op == "iftrue" then jump = r.script end
  end
  T.eq(verb, Room.RADIO_MENU, "RADIO or RECORD PLAYER")
  T.eq(jump, "radio", "RADIO runs the bedroom's radio")
  Room.apply(data, { townWarp = 6 })
  T.eq(radioKey(), "radio", "sold back: the bedroom's radio again")
end

-- The catalogue.
do
  local lists = {}
  lists[1 + 1] = { "POKE_BALL", "POTION", "ANTIDOTE" }              -- Cherrygrove (Dex)
  lists[3 + 1] = { "CHARCOAL", "POKE_BALL", "SUPER_POTION", "FLOWER_MAIL" } -- Azalea
  lists[9 + 1] = { "TM_THUNDERPUNCH" }                               -- Goldenrod 5F
  lists[17 + 1] = { "ULTRA_BALL", "MAX_POTION" }                     -- Blackthorn
  lists[15 + 1] = { "TINYMUSHROOM" }                                 -- Mahogany's
  local s0 = Shop.stock(lists, 0)
  T.eq(table.concat(s0, ","), "POKE_BALL,POTION,ANTIDOTE", "no badges: Cherrygrove's")
  local s1 = Shop.stock(lists, 1)
  T.check(#s1 == 5, "one badge: Azalea's too, no mail (" .. table.concat(s1, ",") .. ")")
  local s8 = Shop.stock(lists, 8)
  for _, id in ipairs(s8) do
    T.check(not id:find("^TM_") and id ~= "TINYMUSHROOM", "never " .. id)
  end
  local rows = Shop.rows(s8)
  T.eq(rows[1].label, "RECOVERY", "RECOVERY first")
  T.eq(rows[1].items[1], "MAX_POTION", "the strongest first")
  T.eq(rows[2].label, "POKé BALLS", "then the balls")
  T.eq(rows[2].items[1], "ULTRA_BALL", "the best first")
  T.eq(rows[3].label, "OTHER", "then the rest")
  T.eq(rows[3].items[1], "CHARCOAL", "Charcoal with the rest")
  T.eq(#Shop.rows({ "POTION" }), 1, "an empty row is not offered")
end

-- The BOUTIQUE.
do
  local b6 = Shop.boutique(6, false)
  T.eq(b6[1].label, "STONES", "STONES")
  T.eq(#b6[1].items, 7, "six stones and the Everstone")
  T.eq(b6[1].prices.MOON_STONE, 2100, "the Moon Stone at the stones' price")
  T.eq(b6[2].label, "HELD ITEMS", "HELD ITEMS")
  T.eq(b6[2].prices.MYSTIC_WATER, 9800, "a type's item at Charcoal's price")
  T.check(b6[2].prices.QUICK_CLAW == nil, "the battle items wait for eight badges")
  local b8 = Shop.boutique(8, false)
  T.eq(b8[2].prices.QUICK_CLAW, 10000, "eight badges: the battle items")
  T.check(b8[2].prices.LEFTOVERS == nil, "Leftovers wait for the Hall of Fame")
  T.eq(Shop.boutique(8, true)[2].prices.LEFTOVERS, 20000, "the Hall of Fame: Leftovers")
  local all = Shop.boutique(16, true)
  for _, row in ipairs(all) do
    for _, id in ipairs(row.items) do
      T.check(id ~= "LUCKY_EGG" and id ~= "AMULET_COIN" and id ~= "LIGHT_BALL" and id ~= "CHARCOAL",
        "never " .. id .. " at the BOUTIQUE")
    end
  end
  local lacking = Shop.boutique(6, false, function(id) return id ~= "SUN_STONE" end)
  T.eq(#lacking[1].items, 6, "what the game lacks is left out")
  local rows = Shop.clerkRows({ [2] = { "POTION" } }, 0, false, false)
  T.eq(#rows, 1, "without BOUTIQUE, the catalogue alone")
  T.eq(#Shop.clerkRows({ [2] = { "POTION" } }, 6, false, true), 3, "with it, two rows more")
end

-- The record player.
do
  T.eq(Songs.name("Music_CherrygroveCity"), "CHERRYGROVE CITY", "a name from its label")
  T.eq(Songs.name("Music_Route1"), "ROUTE 1", "numbers apart")
  T.eq(Songs.name("Music_PokemonCenter"), "POKéMON CENTER", "POKéMON spelled as the game does")
  T.eq(Songs.name("Music_SSAqua"), "S.S.AQUA", "the S.S.AQUA")
  for label in pairs(Songs.SHORT) do
    T.check(#Songs.name(label):gsub("[\128-\191]", "") <= Songs.WIDTH, label .. " fits")
  end
  local list = Songs.list({ "Music_Nothing", "Music_Route1", "Music_Clair" }, { Music_Route1 = {} })
  T.eq(#list, 2, "HOUSE and the songs the game has")
  T.eq(list[1].name, "HOUSE", "HOUSE first")
  T.eq(list[1].label, nil, "HOUSE is no label")
  T.eq(Songs.index(list, "Music_Route1"), 2, "a song's row")
  T.eq(Songs.index(list, "Music_Gone"), 1, "one not there is HOUSE")
  local audio = { mapSongs = { CHERRYGROVE_GYM_SPEECH_HOUSE = "Music_CherrygroveCity" } }
  Songs.apply(audio, { "A", "B" }, "Music_Route1", "Music_CherrygroveCity")
  T.check(audio.mapSongs.A == "Music_Route1" and audio.mapSongs.B == "Music_Route1", "the house plays it")
  Songs.apply(audio, { "A", "B" }, nil, "Music_CherrygroveCity")
  T.eq(audio.mapSongs.A, "Music_CherrygroveCity", "HOUSE: the house's own song")
end

-- The dummy.
do
  local pokemon = { PIDGEY = { index = 16 }, GEODUDE = { index = 74 }, BULBASAUR = { index = 1 } }
  local t = Dummy.targets({ pokedex = { seen = { GEODUDE = true, PIDGEY = true, MISSINGNO = true } } }, pokemon)
  T.eq(table.concat(t, ","), "PIDGEY,GEODUDE", "the seen ones the game knows, in the Pokedex's order")
  T.eq(#Dummy.targets({}, pokemon), 0, "none seen")
  T.eq(Dummy.level({ { level = 12 }, { level = 40, isEgg = true }, { level = 31 } }), 31, "the highest, eggs left out")
  T.eq(Dummy.level({}), nil, "no Pokemon")
  T.eq(Dummy.line(123, 273), "123 damage,\n45/100 of its HP", "the line")
  T.eq(Dummy.line(500, 100), "500 damage,\n500/100 of its HP", "uncapped")
  T.eq(Dummy.line(90, 300, true), "In all: 90,\n30/100 of its HP", "a multi-hit move's total")
  local d = Dummy.dvs()
  T.check(d.attack == 15 and d.defense == 15 and d.speed == 15 and d.special == 15, "DVs 15")
  T.check(Dummy.is({ enemy = { gleamingHouseDummy = true } }), "a battle is the dummy's")
  T.check(not Dummy.is({ enemy = {} }), "another is not")
  -- The save as it was, in place.
  local party = { { hp = 10, moves = { { pp = 5 } } } }
  local save = { party = party, player = { money = 300 }, playTime = 1 }
  local snap = Dummy.snapshot(save)
  party[1].hp, party[1].moves[1].pp = 0, 1
  save.player.money = 999
  save.playTime = 7
  save.newKey = true
  Dummy.restore(save, snap)
  T.check(save.party == party, "the party is the same table")
  T.eq(party[1].hp, 10, "its HP back")
  T.eq(party[1].moves[1].pp, 5, "its PP back")
  T.eq(save.player.money, 300, "the money back")
  T.eq(save.playTime, 7, "the clock keeps running")
  T.eq(save.newKey, nil, "nothing new left")
end

-- The basements' dolls, Gleaming's.
do
  local Dolls = require("mods.gleaming_house.src.BasementDolls")
  local data = { gen2Maps = { GLEAMING_HOUSE_B1F = { objects = { { index = 3 } } }, GLEAMING_HOUSE_B2F = {} } }
  local n = Dolls.apply(data, function(species) return species ~= "MACHOP" and ("ICON_" .. species) or nil end)
  T.eq(n, 5, "five dolls stand (one without a sprite is left out)")
  local b1 = data.gen2Maps.GLEAMING_HOUSE_B1F.objects
  T.eq(#b1, 2, "the clerk's Voltorb beside the others")
  T.eq(b1[2].index, 4, "after the map's own objects")
  T.eq(b1[2].sprite, "ICON_VOLTORB", "its icon")
  T.eq(Dolls.apply(data, function(s) return s end), 6, "again: the same dolls, not twice")
  T.eq(#data.gen2Maps.GLEAMING_HOUSE_B2F.objects, 4, "four on the Day-Care's table")
  T.eq(data.gen2Text[Dolls.script("GLEAMING_HOUSE_B2F", 1)], "It's an adorable\nPICHU DOLL.", "its line")
end

T.finish("gleaming_house basement")
