-- Gleaming Rockets PR 2 (docs/dev/events-plan.md): the squads' posts,
-- lines, teams and prize against gen1recomp's Crystal manifest (no ROM),
-- and Install's objects, flags, rows and songs on a dataset shaped as the
-- engine's import writes it.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = dofile(ENGINE .. "/src/link/Json.lua")
local Events = require("src.world.gen2.Events")
local Places = require("mods.gleaming_rockets.src.Places")
local People = require("mods.gleaming_rockets.src.People")
local Posts = require("mods.gleaming_rockets.src.Posts")
local Lines = require("mods.gleaming_rockets.src.Lines")
local Teams = require("mods.gleaming_rockets.src.Teams")
local Squad = require("mods.gleaming_rockets.src.Squad")
local Install = require("mods.gleaming_rockets.src.Install")
local Rotation = require("mods.gleaming_rockets.src.Rotation")

local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "rb"))
local manifest = Json.decode(f:read("*a"), 64 * 1024 * 1024)
f:close()
local C = manifest.constants
local function set(list) local s = {} for _, v in ipairs(list) do s[v] = true end return s end
local MOVES, ITEMS, SPECIES = set(C.moveOrder), set(C.itemOrder), set(C.speciesOrder)

-- ---------------------------------------------------------- posts

for _, place in ipairs(Places.LIST) do
  local id = place.id
  local spec = Posts.of(id)
  T.check(spec ~= nil and #spec.posts == 4, id .. ": four posts")
  for slot, post in ipairs(spec.posts) do
    T.check(Places.on(Places.BY_ID[id], post.map), id .. " " .. slot .. ": on one of the place's maps")
    T.check(Posts.MOVEMENT[post.facing] ~= nil, id .. " " .. slot .. ": a facing")
    T.check(post.sight >= 1 and post.sight <= 4, id .. " " .. slot .. ": sees 1 to 4 cells")
  end
end
-- The Radio Tower's grunts stand on the landing of the stairs up: the
-- stairs' only way in.
for slot, cell in ipairs(Posts.of("radio_tower").guards) do
  local post = Posts.of("radio_tower").posts[slot]
  T.eq(math.abs(post.x - cell[1]) + math.abs(post.y - cell[2]), 1, "radio tower " .. slot .. ": on the stairs' landing")
end
T.eq(#Posts.sight({ x = 5, y = 5, facing = "left", sight = 3 }), 3, "a post's sight line")
T.eq(Posts.sight({ x = 5, y = 5, facing = "left", sight = 3 })[3][1], 2, "three cells left")

-- ---------------------------------------------------------- lines

local function fits(text, what)
  for line in (text .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
    T.check(#line <= 18, what .. ": '" .. line .. "' fits 18")
  end
end
for id, lines in pairs(Lines.PLACES) do
  T.eq(#lines.greetings, 3, id .. ": three greetings")
  for i, l in ipairs(lines.greetings) do fits(l, id .. " greeting " .. i) end
  fits(lines.exec, id .. " executive")
end
for _, k in ipairs({ "GRUNT_WIN", "GRUNT_LOSS", "EXEC_WIN", "EXEC_LOSS", "EXEC_WAIT", "EXEC_PRIZE", "EXEC_COINS",
  "EXEC_LEAVES" }) do
  fits(Lines[k], k)
end
for i, l in ipairs(Lines.GRUNT_LEAVES) do fits(l, "leaves " .. i) end
for _, place in ipairs(Places.LIST) do T.check(Lines.PLACES[place.id] ~= nil, place.id .. ": its lines") end
for id, rows in pairs(People.BY_PLACE) do
  T.check(Places.BY_ID[id] ~= nil, id .. ": a place")
  for _, which in ipairs({ "people", "thanks" }) do
    local seen = {}
    for i, row in ipairs(rows[which] or {}) do
      fits(row.text, id .. " " .. which .. " " .. i)
      T.check(Places.on(Places.BY_ID[id], row.map), id .. " " .. which .. " " .. i .. ": on the place's maps")
      local cell = row.map .. ":" .. row.x .. ":" .. row.y
      T.check(not seen[cell], id .. " " .. which .. " " .. i .. ": one line a person")
      seen[cell] = true
    end
  end
  -- Whoever gives thanks was frightened before.
  for i, row in ipairs(rows.thanks or {}) do
    local found = false
    for _, p in ipairs(rows.people) do if p.map == row.map and p.x == row.x and p.y == row.y then found = true end end
    T.check(found, id .. " thanks " .. i .. ": one of the people")
  end
end

-- ---------------------------------------------------------- teams

for _, line in ipairs(Teams.LINES) do
  for _, s in ipairs(line.stages) do
    T.check(SPECIES[s.species] == true, s.species .. " is one of Crystal's 251")
    T.check(ITEMS[s.item] == true, s.species .. ": " .. s.item .. " is a Crystal item")
    T.eq(#s.moves, 4, s.species .. ": four moves")
    for _, m in ipairs(s.moves) do T.check(MOVES[m] == true, s.species .. ": " .. m .. " is a Crystal move") end
  end
end
for _, ace in ipairs(Teams.ACES) do T.check(Teams.BY_ID[ace] ~= nil, "ace line " .. ace) end
T.eq(Teams.stage(Teams.BY_ID.koffing, 34).species, "KOFFING", "Koffing below 35")
T.eq(Teams.stage(Teams.BY_ID.koffing, 35).species, "WEEZING", "Weezing from 35")
T.eq(Teams.stage(Teams.BY_ID.zubat, 45).species, "CROBAT", "Crobat from 42")

do
  local g = Teams.rows(Rotation.hash, 1234, false, 40, 8)
  T.eq(#g, 2, "a grunt brings two")
  T.eq(g[1].level, 38, "at the party's highest minus 2")
  T.eq(#Teams.rows(Rotation.hash, 1234, false, 40, 12), 3, "three from twelve badges")
  local e = Teams.rows(Rotation.hash, 99, true, 50, 8)
  T.eq(#e, 4, "an executive brings four")
  T.eq(#Teams.rows(Rotation.hash, 99, true, 50, 12), 5, "five from twelve badges")
  local six = Teams.rows(Rotation.hash, 99, true, 50, 16)
  T.eq(#six, 6, "six from sixteen badges")
  T.eq(six[6].level, 51, "the ace one over the party's highest")
  T.eq(six[1].level, 49, "the rest one under")
  local aces = set({ "HOUNDOOM", "WEEZING", "MUK", "CROBAT" })
  T.check(aces[six[6].species] == true, "the ace is one of the aces (" .. six[6].species .. ")")
  local seen = {}
  for _, r in ipairs(six) do
    T.check(not seen[r.species], "no Pokemon twice (" .. r.species .. ")")
    seen[r.species] = true
  end
  local low = Teams.rows(Rotation.hash, 5, false, 5, 0)
  T.eq(low[1].level, 5, "never below level 5")
end

-- ---------------------------------------------------------- the squad

do
  local masters, kinds = 0, {}
  for p = 0, 999 do
    local prize = Squad.prize(p, 4321)
    T.check(ITEMS[prize[1]] == true, "prize " .. prize[1] .. " is a Crystal item")
    if prize[1] == "MASTER_BALL" then masters = masters + 1 end
    kinds[prize[1]] = true
  end
  T.check(masters >= 60 and masters <= 140, "about one in ten is the Master Ball (" .. masters .. "/1000)")
  local n = 0
  for _ in pairs(kinds) do n = n + 1 end
  T.eq(n, #Squad.PRIZES + 1, "every prize comes up")
  -- The executives in turn: Proton, Petrel, Ariana, Archer.
  local turn = {}
  for p = 8, 11 do turn[#turn + 1] = Squad.member(p, 1, 4).person end
  T.eq(table.concat(turn, " "), "PROTON PETREL ARIANA ARCHER", "the four executives in turn")
  T.eq(Squad.member(10, 1, 4).class, "EXECUTIVEF", "Ariana: the female executive")
  T.eq(Squad.member(10, 1, 4).sprite, "SPRITE_ROCKET_GIRL", "Ariana: a Rocket girl")
  T.eq(Squad.member(11, 1, 4).class, "EXECUTIVEM", "Archer: the male executive")
  local classes = {}
  for p = 0, 50 do classes[Squad.member(p, 7, 1).class] = true end
  T.check(classes.GRUNTM and classes.GRUNTF, "grunts of both kinds")
end

-- ---------------------------------------------------------- Install on data

local function dataset()
  local maps = {}
  for _, place in ipairs(Places.LIST) do
    for _, m in ipairs(place.maps) do maps[m] = { id = m, music = 12, objects = { { index = 1, x = 0, y = 0 } } } end
  end
  -- Crystal's people at the cells People.lua names, with their own scripts.
  for _, rows in pairs(People.BY_PLACE) do
    for _, row in ipairs(rows.people) do
      local objects = maps[row.map].objects
      objects[#objects + 1] = { index = #objects + 1, x = row.x, y = row.y,
        scriptKey = "own:" .. row.x .. "," .. row.y }
    end
  end
  local classes = {}
  for i, c in ipairs(Install.CLASSES) do
    classes[c] = { index = 30 + i, name = "ROCKET",
      trainers = { { id = c .. "_1", name = c:find("EXEC") and "EXECUTIVE" or "GRUNT", party = {} } } }
  end
  local items = {}
  for i, id in ipairs(C.itemOrder) do items[id] = { index = i } end
  return { gen2Maps = maps, trainers = { classes = classes }, items = items,
    gen2Constants = { musicOrder = C.musicOrder } }
end

do
  local data = dataset()
  T.check(Install.apply(data), "applied")
  T.check(Install.apply(data), "applied again")
  local well = data.gen2Maps.SLOWPOKE_WELL_B1F.objects
  T.eq(#well, 1 + 5, "the well: four posts and the waiting executive, once")
  T.eq(#data.trainers.classes.GRUNTM.trainers, 1 + 4, "four members in GRUNTM, once")
  local obj = Install.object(data.gen2Maps, "slowpoke_well", 1)
  T.eq(obj.type, 2, "a trainer object")
  T.eq(obj.sight, 1, "with its sight")
  T.eq(obj.movement, 6, "standing down")
  T.eq(obj.index, 2, "indexed after Crystal's objects")
  T.check(data.gen2Text[obj.trainer.seenText]:find("Slowpoke"), "its greeting is the well's")
  local after = data.gen2Scripts[obj.trainer.scriptKey]
  T.eq(after[5].verb, Install.LEAVE, "after the battle the Rocket leaves")
  T.eq(after[6].op, "end", "and the leave command takes it off the map")
  local exec = data.gen2Scripts[Install.key("after", 4)]
  local ifs = 0
  for _, row in ipairs(exec) do if row.op == "ifequal" then ifs = ifs + 1 end end
  T.eq(ifs, #Squad.allPrizes(), "the executive's script has a branch per prize")
  local give = data.gen2Scripts[Install.key("give", #Squad.allPrizes())]
  T.eq(give[1].item, data.items.MASTER_BALL.index, "the last branch gives the Master Ball")
  T.eq(give[2].verb, Install.COINS, "then asks whether coins go too")
  local coins = data.gen2Scripts[give[3].script]
  T.eq(coins[3].op, "givecoins", "the Game Corner's coins")
  T.eq(coins[3].args[1] + coins[3].args[2] * 0x100, Install.COIN_PRIZE, "3000 of them")
  for _, place in ipairs(Places.LIST) do
    for slot = 1, 4 do
      if Posts.of(place.id) then
        T.check(Install.hideFlag(place.id, slot) >= 4200 and Install.beatenFlag(place.id, slot) < 4300,
          "flags past Gleaming Moveset's")
      end
    end
  end

  -- No heist: everything hidden, the songs Crystal's.
  local events = Events.new()
  local env = { data = data, events = events, member = Install.member, top = 40, badges = 8, trainerId = 1, songs = {},
    named = true }
  Install.sync(nil, env)
  for _, place in ipairs(Places.LIST) do
    local id = place.id
    for slot = 1, 4 do T.check(events:get(Install.hideFlag(id, slot)), id .. " " .. slot .. " hidden") end
    T.check(events:get(Install.waitFlag(id)), id .. " waiting executive hidden")
  end
  T.eq(data.gen2Maps.SLOWPOKE_WELL_B1F.music, 12, "the well's own song")

  -- The well's heist: grunts shown, the executive waiting, Rocket song.
  local rec = { period = 21, place = "slowpoke_well", beaten = { false, false, false, false }, done = false }
  local heist = { period = 21, place = Places.BY_ID.slowpoke_well, record = rec, done = false }
  Install.sync(heist, env)
  for slot = 1, 3 do T.check(not events:get(Install.hideFlag("slowpoke_well", slot)), "grunt " .. slot .. " shown") end
  T.check(events:get(Install.hideFlag("slowpoke_well", 4)), "the executive's trainer hidden")
  T.check(not events:get(Install.waitFlag("slowpoke_well")), "the waiting executive shown")
  T.check(events:get(Install.hideFlag("union_cave", 1)), "other places hidden")
  local rocket
  for i, n in ipairs(C.musicOrder) do if n == "Music_RocketTheme" then rocket = i - 1 end end
  T.eq(data.gen2Maps.SLOWPOKE_WELL_B1F.music, rocket, "Team Rocket's song on the well")
  local e = Install.object(data.gen2Maps, "slowpoke_well", 4)
  T.eq(e.trainer.class, data.trainers.classes.EXECUTIVEM.index, "period 21: Petrel, the male executive")
  T.eq(e.sprite, "SPRITE_ROCKET", "dressed as one")
  local row = data.trainers.classes.EXECUTIVEM.trainers[e.trainer.member]
  T.eq(row.name, "PETREL", "EXECUTIVES on NAMES: the row carries his name")
  T.eq(#row.party, 4, "his rows written: four Pokemon")
  T.eq(row.party[4].level, 41, "the ace at the party's highest plus one")
  env.sprites = true
  Install.sync(heist, env)
  T.eq(e.sprite, "SPRITE_GLEAMING_PETREL", "with the executives' sprites in the game: his own")
  T.eq(Install.object(data.gen2Maps, "slowpoke_well", "wait").sprite, "SPRITE_GLEAMING_PETREL", "waiting in it too")
  env.named = false
  Install.sync(heist, env)
  T.eq(e.sprite, "SPRITE_ROCKET", "EXECUTIVES on CRYSTAL: Crystal's Rocket")
  env.named, env.sprites = true, nil
  local g = Install.object(data.gen2Maps, "slowpoke_well", 2)
  local grow = data.trainers.classes[g.sprite == "SPRITE_ROCKET" and "GRUNTM" or "GRUNTF"].trainers[g.trainer.member]
  T.eq(grow.party[1].level, 38, "a grunt's rows at the highest minus 2")

  -- Two grunts beaten: still waiting; three: the executive fights.
  rec.beaten = { true, true, false, false }
  Install.sync(heist, env)
  T.check(events:get(Install.hideFlag("slowpoke_well", 1)), "a beaten grunt stays hidden")
  T.check(events:get(Install.beatenFlag("slowpoke_well", 1)), "and counts as beaten")
  T.check(not events:get(Install.beatenFlag("slowpoke_well", 3)), "the one standing does not")
  rec.beaten[3] = true
  local state = Install.sync(heist, env)
  T.check(state.slowpoke_well.show[4], "the three down: the executive")
  T.check(not events:get(Install.hideFlag("slowpoke_well", 4)), "shown")
  T.check(events:get(Install.waitFlag("slowpoke_well")), "the waiting one gone")
  -- The executive beaten: the heist is done, the well's song back.
  rec.beaten[4], rec.done = true, true
  heist.done = true
  Install.sync(heist, env)
  T.check(events:get(Install.hideFlag("slowpoke_well", 4)), "the executive gone")
  T.eq(data.gen2Maps.SLOWPOKE_WELL_B1F.music, 12, "the well's song back")
  -- A new period: the beaten flags clear.
  Install.sync({ period = 22, place = Places.BY_ID.slowpoke_well, record = { period = 22,
    place = "slowpoke_well", beaten = { false, false, false, false }, done = false }, done = false }, env)
  T.check(not events:get(Install.beatenFlag("slowpoke_well", 1)), "a new squad: not beaten")
end

-- The people of a taken place.
do
  local data = dataset()
  Install.apply(data)
  local env = { data = data, events = Events.new(), member = Install.member, top = 30, badges = 8, trainerId = 7,
    songs = {}, scripts = {} }
  local function said(map, x, y)
    for _, o in ipairs(data.gen2Maps[map].objects) do
      if not o[Install.TAG] and o.x == x and o.y == y then return o.scriptKey end
    end
  end
  local rec = { period = 30, place = "radio_tower", beaten = { false, false, false, false }, done = false }
  local heist = { period = 30, place = Places.BY_ID.radio_tower, record = rec, done = false }
  Install.sync(heist, env)
  T.eq(said("RADIO_TOWER_1F", 8, 6), Install.key("radio_tower", "people", 2), "the Lucky Number man is frightened")
  T.eq(data.gen2Text[said("RADIO_TOWER_1F", 8, 6)]:sub(1, 9), "No Lucky ", "and says so")
  T.eq(said("RADIO_TOWER_5F", 13, 5), Install.key("radio_tower", "people", 17), "DJ Ben on 5F too")
  T.eq(said("POWER_PLANT", 14, 10), "own:14,10", "the Power Plant is not taken")
  local grunt = Install.object(data.gen2Maps, "radio_tower", 3)
  T.eq(grunt.x, 17, "the third grunt on 3F")
  rec.beaten = { true, true, true, true }
  rec.done, heist.done = true, true
  Install.sync(heist, env)
  T.eq(said("RADIO_TOWER_1F", 5, 6), Install.key("radio_tower", "thanks", 1), "driven out: the receptionist thanks you")
  T.eq(said("RADIO_TOWER_1F", 8, 6), "own:8,6", "the Lucky Number is back")
  Install.sync(nil, env)
  T.eq(said("RADIO_TOWER_1F", 5, 6), "own:5,6", "another period: everyone's own script")
  T.eq(data.gen2Maps.RADIO_TOWER_5F.music, 12, "and the tower's own song")
end

T.finish("gleaming_rockets squads")
