-- Gleaming Natures, PR 5 (docs/dev/natures-plan.md): links and trades.  What
-- leaves (the record beside the DVs), what comes back (the record's nature,
-- else the sum's), a game without the mod keeping the record, link battles
-- (no nature on either side), a borrowed Pokemon, the order against another
-- mod that builds the table again on the same event, NPC trades and the
-- debug menu's round trip, with the mod loaded by gen1recomp's own loader
-- and the packets through the link's own JSON.
--
-- No ROM: the species the tests need are typed below.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Protocol = require("src.link.Protocol")
local Json = require("src.link.Json")
local NpcTrade = require("src.core.gen2.NpcTrade")
local Natures = require("mods.gleaming_natures.src.Natures")
local Link = require("mods.gleaming_natures.src.Link")

local MOD = "mods/gleaming_natures"

local data = T.fixtures.fresh()
data.pokemon.TESTMON = { id = "TESTMON", name = "TESTMON", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 1, genderRatio = 127,
  baseStats = { hp = 80, attack = 82, defense = 83, speed = 80, specialAttack = 100, specialDefense = 100 } }
data.pokemon.STARTER = { id = "STARTER", name = "STARTER", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 3, genderRatio = 31,
  baseStats = { hp = 60, attack = 62, defense = 63, speed = 60, specialAttack = 80, specialDefense = 80 } }
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", name = "TACKLE", type = "NORMAL", power = 35,
  accuracy = 95, pp = 35, effect = "EFFECT_NORMAL_HIT" }
local base = data.pokemon.TESTMON.baseStats
local DVS = { attack = 15, defense = 10, speed = 7, special = 12 }

-- The engine's own packet, as a game without the mod sends it.
local enginePack = Protocol.packMon2
local plainStats = Mon.stats

-- Another mod that builds the Pokemon's table again on the trade, dropping
-- every key it does not know, as Gleaming IVs does when it gives a
-- Pokemon back its IVs.  Subscribed before the mod, at the default priority.
local rebuilt = 0
local function rebuilder(events)
  events:on("trade.completed", function(p)
    local mon = p and p.received
    if type(mon) ~= "table" or type(mon.dvs) ~= "table" then return end
    local d = mon.dvs
    mon.dvs = { attack = d.attack, defense = d.defense, speed = d.speed, special = d.special, hp = d.hp }
    rebuilt = rebuilt + 1
  end)
end

math.randomseed(20261214)
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_natures
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_natures
rebuilder(run.loader.events)
local save = { party = {}, boxes = {}, player = { name = "GOLD", id = 1 } }
run.loader.events:emit("game.ready", { game = { data = data, save = save } })

local function owned(nature, otId)
  local dvs = {}
  for k, v in pairs(DVS) do dvs[k] = v end
  local mon = Mon.new(data, "TESTMON", 50, { dvs = dvs })
  mon.moves = { { id = "TACKLE", pp = 35, maxPp = 35 } }
  mon.otId = otId or 1
  if nature then exports.set(mon, nature, data) end
  return mon
end

local function wire(packed) return Json.decode(Json.encode(packed)) end

local function arrive(packed)
  local mon, why = Protocol.unpackMon2(data, wire(packed), { strict = true })
  T.check(mon ~= nil, "(the other side unpacks it: " .. tostring(why) .. ")")
  return mon
end

local function trade(mon)
  run.loader.events:emit("pokemon.received", { mon = mon, from = "link" })
  run.loader.events:emit("trade.completed", { sent = nil, received = mon })
  return mon
end

local function crystalStats(mon) return plainStats(base, mon.dvs, mon.level, mon.statExp) end

-- ---------------------------------------------------------- what leaves

do
  local mon = owned("Adamant")
  local packed = Protocol.packMon2(mon)
  local record = packed.extra and packed.extra[Link.KEY]
  T.check(type(record) == "table", "a Pokemon with a nature leaves with its record")
  T.eq(Natures.nameOf(record.up, record.down), "Adamant", "the record says its nature")
  T.check(not Natures.has(packed.dvs), "the packet's DVs are Crystal's four, as the engine sends them")
  T.eq(Natures.name(mon.dvs), "Adamant", "the Pokemon at home is not changed")
  T.check(mon.extra == nil, "and gets no record of its own")

  local plain = Mon.new(data, "TESTMON", 50, { dvs = { attack = 1, defense = 2, speed = 3, special = 4 } })
  plain.moves = mon.moves
  T.check(Protocol.packMon2(plain).extra == nil, "a Pokemon with no nature leaves with no record")
  plain.extra = { [Link.KEY] = { v = 1, up = 0, down = 3 }, other = 5 }
  local p2 = Protocol.packMon2(plain)
  T.check(p2.extra and p2.extra[Link.KEY] == nil and p2.extra.other == 5,
    "a stale record is never sent; other mods' records are")
end

-- ---------------------------------------------------------- link battles

do
  local mon = owned("Modest")
  local there = arrive(Protocol.packMon2(mon))
  T.check(not Natures.has(there.dvs), "the Pokemon the other side builds has no nature")
  T.eq(there.stats.specialAttack, crystalStats(there).specialAttack, "it fights with Crystal's stats")
  -- Announced from a link battle: borrowed, never given one.
  run.loader.events:emit("pokemon.received", { mon = there, from = "link" })
  T.eq(exports.get(there, data), nil, "a borrowed Pokemon gets no nature when asked")
  T.check(not Natures.has(there.dvs), "(nothing written)")
  local s = { party = { there }, boxes = {} }
  run.loader.events:emit("save.writing", { save = s })
  T.check(not Natures.has(there.dvs), "nor when the game is saved")
end

-- ---------------------------------------------------------- what comes back

do
  local mon = owned("Timid")
  local before = rebuilt
  local back = trade(arrive(Protocol.packMon2(mon)))
  T.eq(Natures.name(back.dvs), "Timid", "back from a trade with the mod: the nature it left with")
  T.check(rebuilt == before + 1, "(the other mod built the table again on the same event)")
  T.check(back.extra == nil or back.extra[Link.KEY] == nil, "the record is taken off")
  T.eq(back.stats.speed, math.floor(crystalStats(back).speed * 11 / 10), "its stats read the nature")
  T.eq(back.stats.attack, math.floor(crystalStats(back).attack * 9 / 10), "both ways")
end

do
  -- A game without the mod keeps the record on the Pokemon and sends it back.
  local mon = owned("Brave")
  local there = arrive(Protocol.packMon2(mon))
  T.check(there.extra and there.extra[Link.KEY] ~= nil, "a game without the mod keeps the record")
  local back = trade(arrive(enginePack(there)))
  T.eq(Natures.name(back.dvs), "Brave", "and the Pokemon comes back with its nature")
end

do
  -- From a game that never had the mod: the sum's.
  local stranger = owned(nil, 777)
  local back = trade(arrive(enginePack(stranger)))
  T.eq(Natures.name(back.dvs), Natures.nameOf(Natures.fromSum(DVS, 777)),
    "a Pokemon with no record gets the sum over its DVs and trainer ID")

  local forged = enginePack(owned(nil, 777))
  forged.extra = { [Link.KEY] = { v = 1, up = 9, down = "x" } }
  local f = trade(arrive(forged))
  T.eq(Natures.name(f.dvs), Natures.nameOf(Natures.fromSum(DVS, 777)), "a record that is not a nature: the sum's")
  T.check(f.extra == nil, "and it is taken off")
end

do
  -- A Pokemon kept in a game without the mod, then the mod installed there:
  -- the save carries the record, which wins over the sum.
  local kept = arrive(Protocol.packMon2(owned("Calm", 777)))
  local s = { party = { kept }, boxes = {} }
  run.loader.events:emit("save.loaded", { save = s })
  T.eq(Natures.name(kept.dvs), "Calm", "a save carrying a record gets the record's nature")
  T.check(kept.extra == nil, "(record taken off)")
end

-- ---------------------------------------------------------- NPC trades

do
  local row = { give = "STARTER", get = "TESTMON", nickname = "KENYA", dvs = { 0x1A, 0x9F },
    otName = "MIKE", otId = 48926, gender = NpcTrade.TRADE_GENDER_EITHER }
  local function perform()
    local starter = Mon.new(data, "STARTER", 20)
    local trader = { party = { starter }, pokedex = {} }
    local _, received = NpcTrade.perform(data, trader, row, 1)
    return received
  end
  local received = perform()
  T.check(received ~= nil, "(the NPC trade went through)")
  local want = Natures.nameOf(Natures.fromSum(received.dvs, 48926))
  T.eq(Natures.name(received.dvs), want, "the NPC's Pokemon joins the party with the sum's nature")
  T.eq(Natures.name(perform().dvs), want, "the same trade always gives the same nature")
  local up = Natures.effect(want)
  if up then
    T.eq(received.stats[up], math.floor(plainStats(data.pokemon.TESTMON.baseStats, received.dvs, received.level,
      received.statExp)[up] * 11 / 10), "with its stats on it")
  end
end

-- ---------------------------------------------------------- the debug round trip

do
  local e = { Natures = Natures, Protocol = Protocol, Json = Json,
    emit = function(name, p) run.loader.events:emit(name, p) end }
  local mon = owned("Jolly")
  local back = Link.roundTrip(e, mon, data, true)
  T.check(back ~= nil and back ~= mon, "the round trip gives a new Pokemon")
  T.eq(Natures.name(back.dvs), "Jolly", "with the mod: it comes back with its nature")
  local bare = Link.roundTrip(e, owned("Jolly", 777), data, false)
  T.eq(Natures.name(bare.dvs), Natures.nameOf(Natures.fromSum(DVS, 777)), "without it: the sum's")
end

run.release()
Mon.stats = plainStats
T.finish("gleaming_natures link")
