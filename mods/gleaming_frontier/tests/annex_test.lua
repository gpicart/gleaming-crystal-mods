-- Gleaming Frontier PR 6 (docs/dev/frontier-plan.md): the annex and the
-- Battle Hall.  Pure Lua, no ROM: the Hall's rules, the sets, the copies'
-- numbers, the type list's cursor and the maps against small stand-ins.
-- The real Hall (the desk, the room, ten battles, a save between two) is
-- the driver's (tests/drivers/hall.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Hall = require("mods.gleaming_frontier.src.annex.Hall")
local Sets = require("mods.gleaming_frontier.src.annex.Sets")
local SetsMoveset = require("mods.gleaming_frontier.src.annex.SetsMoveset")
local Pool = require("mods.gleaming_frontier.src.annex.Pool")
local Copy = require("mods.gleaming_frontier.src.annex.Copy")
local HallTypes = require("mods.gleaming_frontier.src.annex.HallTypes")
local Maps = require("mods.gleaming_frontier.src.annex.Maps")
local Scenes = require("mods.gleaming_frontier.src.annex.Scenes")
local Isle = require("mods.gleaming_frontier.src.Isle")

-- ------------------------------------------------------------- the rules
T.eq(#Hall.types(false), 17, "Crystal's 17 types")
T.eq(#Hall.types(true), 18, "Fairy when the game has it")
T.eq(Hall.types(true)[18], "FAIRY", "Fairy last")
T.eq(Hall.level(1), 46, "rank 1 foes at Lv46")
T.eq(Hall.level(10), 55, "rank 10 foes at Lv55")
T.eq(Hall.level(99), 55, "the rank stops at 10")
T.eq(Hall.points(1), 1, "1 BP a rank-1 win")
T.eq(Hall.points(10), 6, "6 BP a rank-10 win")
T.eq(Hall.share(1, 0), 1 / 16, "a small share at the start")
T.eq(Hall.share(10, 9), 1, "the full share at the top")
for r = 1, Hall.MAX_RANK do
  T.check(#Hall.tiers(r) >= 1, "rank " .. r .. " has tiers")
end

local s = Hall.state(nil)
T.eq(s.streak, 0, "a new state, no streak")
T.eq(Hall.rank(s, "FIRE"), 1, "every type starts at rank 1")
local mon = { species = "MEWTWO", dvs = { attack = 15, defense = 14, speed = 13, special = 12 }, otId = 7 }
T.eq(Hall.enter(s, mon), false, "the first Pokemon resets nothing")
T.check(Hall.isOwner(s, mon), "it owns the ranks")
local copyOf = { species = "MEWTWO", dvs = { attack = 15, defense = 14, speed = 13, special = 12 }, otId = 7 }
T.check(Hall.isOwner(s, copyOf), "the same Pokemon read back matches")
T.eq(Hall.ownerSlot(s, { { species = "PIDGEY" }, copyOf }), 2, "found in the party")
T.eq(Hall.ownerSlot(s, { { species = "PIDGEY" } }), nil, "not in the party")

local a = Hall.start(s, 1)
T.eq(a.where, "room", "a challenge starts in the room")
T.eq(s.challenges, 1, "one challenge")
local rank, points, done = Hall.win(s, "FIRE")
T.eq(rank, 2, "FIRE rank 2")
T.eq(points, Hall.points(2), "paid by the new rank")
T.eq(done, false, "one win of ten")
T.eq(s.streak, 1, "streak 1")
for _ = 2, 9 do Hall.win(s, "WATER") end
done = select(3, Hall.win(s, "WATER"))
rank = Hall.rank(s, "WATER")
T.eq(done, true, "ten wins end it")
T.eq(rank, 10, "WATER at the top after nine")
local paid = Hall.finish(s, "won")
T.eq(paid, a.points, "won: the challenge's points")
T.eq(s.streak, 10, "a won challenge keeps the streak")
T.eq(s.record, 10, "the record follows")
Hall.start(s, 1)
Hall.win(s, "FIRE")
T.eq(Hall.finish(s, "lost") > 0, true, "lost: the points won so far")
T.eq(s.streak, 0, "a loss ends the streak")
T.eq(s.record, 11, "the record stays")
Hall.start(s, 1)
Hall.win(s, "FIRE")
T.eq(Hall.finish(s, "void"), 0, "void: no points")
T.eq(s.active, nil, "nothing under way")

local other = { species = "PIDGEY", dvs = { attack = 1, defense = 1, speed = 1, special = 1 } }
T.eq(Hall.enter(s, other), true, "another Pokemon resets the ranks")
T.eq(Hall.rank(s, "WATER"), 1, "back to rank 1")
T.eq(Hall.enter(s, other), false, "the same one again resets nothing")

-- ------------------------------------------------------------- the sets
local pokemon = {}
local seen = {}
for _, set in ipairs(Sets.LIST) do
  if not seen[set.species] then
    seen[set.species] = true
    pokemon[set.species] = { baseStats = { hp = 80, attack = 80, defense = 80, speed = 80,
      specialAttack = 80, specialDefense = 80 } }
  end
end
T.check(#Sets.LIST >= 140, "a pool of its own (" .. #Sets.LIST .. " sets)")
for i, set in ipairs(Sets.LIST) do
  T.eq(#set.moves, 4, ("set %d (%s): four moves"):format(i, set.species))
  local total = 0
  for _, v in pairs(set.evs) do
    T.check(v <= 252, ("set %d: 252 at most a stat"):format(i))
    total = total + v
  end
  T.check(total <= 510, ("set %d: 510 at most in all"):format(i))
end
for species, bySet in pairs(SetsMoveset) do
  local count = 0
  for _, set in ipairs(Sets.LIST) do if set.species == species then count = count + 1 end end
  for n, moves in pairs(bySet) do
    T.check(n <= count, ("%s has a set %d"):format(species, n))
    T.eq(#moves, 4, ("%s %d: four moves under Moveset"):format(species, n))
  end
end
T.eq(Sets.tier(400), 0, "a small species, tier 0")
T.eq(Sets.tier(600), 3, "a big one, tier 3")

local plain = Pool.sets(pokemon, false)
T.eq(#plain, #Sets.LIST, "every set when the game has every species")
T.eq(plain[1].tier, Sets.tier(480), "the tier from the base stats")
local alakazam
for i, set in ipairs(Sets.LIST) do if set.species == "ALAKAZAM" then alakazam = alakazam or i end end
local lists = Pool.sets(pokemon, true)
T.neq(plain[alakazam].moves[4], lists[alakazam].moves[4], "Moveset's lists change a set")
T.eq(Sets.LIST[alakazam].moves[4], "RECOVER", "the list itself is untouched")
pokemon.ALAKAZAM = nil
T.eq(#Pool.sets(pokemon, false), #Sets.LIST - 2, "a species the game lacks is left out")

local byType = Hall.byType({ { species = "A", tier = 0 }, { species = "B", tier = 3 }, { species = "C", tier = 3 } },
  function(sp) return sp == "A" and { "FIRE", "FIRE" } or { "FIRE", "WATER" } end)
T.eq(#byType.FIRE[0], 1, "a set once under each type")
T.eq(#byType.WATER[3], 2, "both types counted")
local function first() return 0 end
T.eq(Hall.pickSet(byType, "FIRE", 1, {}, first), 1, "rank 1 picks the small tier")
T.eq(Hall.pickSet(byType, "FIRE", 10, {}, first), 2, "rank 10 the big one")
T.eq(Hall.pickSet(byType, "FIRE", 10, { 2, 3 }, first), 1, "the last ones skipped, another tier")
T.eq(Hall.pickSet(byType, "WATER", 1, {}, first), 2, "the nearest tier when the rank's is empty")
T.eq(Hall.pickSet(byType, "WATER", 1, { 2, 3 }, first), 2, "the last ones again when nothing else")
T.eq(Hall.pickSet(byType, "GHOST", 1, {}, first), nil, "no set at all, nil")
local act = { trainers = { 0, 1, 2 } }
T.eq(Hall.pickTrainer(act, 4, first), 3, "a trainer not met yet")
act = { last = {} }
for i = 1, 5 do Hall.remember(act, i) end
T.eq(#act.last, Hall.LAST, "the last three kept")
T.eq(act.last[1], 3, "the oldest dropped")

-- ------------------------------------------------------------- the copies
T.eq(Copy.statExpFor(252), 63504, "252 EVs as stat experience")
T.eq(Copy.statExpFor(999), 63504, "capped at 252")
T.eq(Copy.statExpFor(-1), 0, "none below 0")
T.eq(math.floor(math.ceil(math.sqrt(Copy.statExpFor(100))) / 4), math.floor(100 / 4), "worth the same")
local sp = Copy.spread({ attack = 252, speed = 252, hp = 6 }, 0.5)
T.eq(sp.attack, 126, "half the spread")
T.eq(sp.hp, 3, "whole numbers")
T.eq(Copy.dvs(0).attack, 8, "DVs 8 at the start")
T.eq(Copy.dvs(1).attack, 15, "15 at the top")

-- ------------------------------------------------------------- the list
T.eq(HallTypes.name("PSYCHIC_TYPE"), "PSYCHIC", "Psychic's name")
local l1, l2 = HallTypes.line({ FIRE = 3 }, "FIRE")
T.eq(l1, "FIRE  RANK 3", "the rank line")
T.eq(l2, "FOE Lv48", "the foes' level")
T.eq(HallTypes.step(1, 17, "up"), 17, "the list wraps up")
T.eq(HallTypes.step(17, 17, "down"), 1, "and down")
T.eq(HallTypes.step(1, 18, "right", true), 10, "the grid's second column")
T.eq(HallTypes.step(10, 18, "left", true), 1, "back")
T.eq(HallTypes.step(9, 18, "down", true), 1, "a column wraps")
T.eq(HallTypes.step(9, 17, "right", true), 9, "no cell to the right, stay")

-- ------------------------------------------------------------- the maps
do
  local recs = Maps.records()
  T.eq(#recs, 3, "three maps")
  for _, r in ipairs(recs) do
    T.eq(r.group, 1, r.id .. ": in Olivine's group")
    T.check(r.map >= 100 and r.map <= 109, r.id .. ": numbered from 100")
    T.check(r.map ~= Isle.MAP and r.map ~= Isle.LOBBY_MAP, r.id .. ": not the island's numbers")
  end
  local function grid(w, h)
    local b = {}
    for i = 1, w * h do b[i] = 1 end
    return b
  end
  local data = {
    gen2Maps = {
      [Maps.ISLE] = { warps = { { x = 5, y = 5 } }, landmark = 96 },
      [Maps.LOBBY] = recs[1], [Maps.HALL_ROOM] = recs[2],
      BATTLE_TOWER_1F = { width = 8, height = 5, blocks = grid(8, 5), tileset = "T", tilesetId = 1,
        warps = { { x = 7, y = 9 }, { x = 8, y = 9 }, { x = 8, y = 1, destMap = "BATTLE_TOWER_ELEVATOR" } } },
      BATTLE_TOWER_BATTLE_ROOM = { width = 4, height = 4, blocks = grid(4, 4), tileset = "T", tilesetId = 1,
        warps = { { x = 3, y = 7 }, { x = 4, y = 7 } } },
    },
  }
  T.check(Maps.apply(data, Scenes.TEXT, Scenes.scripts(Maps)) ~= false, "applied")
  local isle = data.gen2Maps[Maps.ISLE]
  T.eq(#isle.warps, 2, "the annex door added to the island")
  T.eq(isle.warps[2].destMap, Maps.LOBBY, "into the annex")
  Maps.apply(data, Scenes.TEXT, Scenes.scripts(Maps))
  T.eq(#isle.warps, 2, "added once")
  local lobby = data.gen2Maps[Maps.LOBBY]
  T.eq(#lobby.warps, 2, "the elevator dropped")
  T.eq(lobby.warps[1].destWarp, 2, "the doors lead to the annex door")
  T.eq(lobby.landmark, 96, "the island's landmark")
  local desks = 0
  for _, o in ipairs(lobby.objects) do if o.annex then desks = desks + 1 end end
  T.eq(desks, 2, "two desks, once")
  local room = data.gen2Maps[Maps.HALL_ROOM]
  T.eq(room.callbacks[1].callback, "MAPCALLBACK_OBJECTS", "the opponent hidden on load")
  T.check(data.gen2Scripts[Maps.key("hallDesk")] ~= nil, "the desk's script")
  T.check(data.gen2Scripts.movements[Maps.key("opponentIn")] ~= nil, "the opponent's walk")
end

-- ------------------------------------------------------------- the lines
for k, text in pairs(Scenes.TEXT) do
  for line in (text .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
    local plainLine = line:gsub("\195\169", "e"):gsub("{%u+}", "")
    T.check(#plainLine <= 18, ("%s: %q fits"):format(k, line))
  end
end

T.finish("gleaming_frontier annex")
