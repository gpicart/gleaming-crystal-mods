-- Gleaming IVs, PR 5 (docs/dev/ivs-plan.md): links and trades.  What a
-- Pokemon on IVs leaves with (Crystal's DVs worth about the same stats, its
-- shiny shown by Crystal's pattern, the record beside them), what comes back
-- (its IVs restored, a stale or forged record refused), link battles (both
-- games read the same DVs), and NPC trades, with the mod loaded by
-- gen1recomp's own loader and the packets through the link's own JSON.
--
-- No ROM: the species the tests need are typed below.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Unown = require("src.core.gen2.Unown")
local Protocol = require("src.link.Protocol")
local Json = require("src.link.Json")
local NpcTrade = require("src.core.gen2.NpcTrade")
local Ivs = require("mods.gleaming_ivs.src.Ivs")
local Link = require("mods.gleaming_ivs.src.Link")

local MOD = "mods/gleaming_ivs"

local function modernStat(base, iv, level)
  return math.floor(((base * 2 + iv) * level) / 100) + 5
end

local data = T.fixtures.fresh()
local function species(id, dex, ratio)
  data.pokemon[id] = { id = id, name = id, types = { "NORMAL", "NORMAL" }, growthRate = "MEDIUM_FAST",
    dex = dex, genderRatio = ratio,
    baseStats = { hp = 80, attack = 82, defense = 83, speed = 80, specialAttack = 100, specialDefense = 100 } }
end
species("TESTMON", 1, 127)                  -- half female
species("STARTER", 3, 31)                   -- one in eight female
species("UNOWN", 201, 0xff)
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", name = "TACKLE", type = "NORMAL", power = 35,
  accuracy = 95, pp = 35, effect = "EFFECT_NORMAL_HIT" }

math.randomseed(20261213)
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_ivs
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_ivs
local save = { party = {}, boxes = {}, player = { name = "GOLD", id = 1 } }
run.loader.events:emit("game.ready", { game = { data = data, save = save } })

-- A Pokemon on IVs, as the player would own it.
local function owned(id, ivs, shiny, gender)
  local mon = Mon.new(data, id, 50)
  mon.moves = { { id = "TACKLE", pp = 35, maxPp = 35 } }
  exports.set(mon, ivs, data)
  exports.setShiny(mon, shiny, data)
  if gender then exports.setGender(mon, gender, data) end
  return mon
end

-- Through the wire: the link's own JSON, as the other game reads it.
local function wire(packed) return Json.decode(Json.encode(packed)) end

local function arrive(packed)
  local mon, why = Protocol.unpackMon2(data, wire(packed), { strict = true })
  T.check(mon ~= nil, "(the other side unpacks it: " .. tostring(why) .. ")")
  return mon
end

-- The trade completes on this side (TradeSession:apply's events).
local function trade(mon)
  run.loader.events:emit("pokemon.received", { mon = mon, from = "link" })
  run.loader.events:emit("trade.completed", { sent = nil, received = mon })
  return mon
end

local function crystalOnly(dvs)
  return { attack = dvs.attack, defense = dvs.defense, speed = dvs.speed, special = dvs.special }
end

-- ---------------------------------------------------------- what leaves

do
  local mon = owned("TESTMON", exports.perfect(), false, "female")
  local packed = Protocol.packMon2(mon)
  T.check(not Ivs.isIvs(packed.dvs), "a Pokemon on IVs leaves with Crystal's DVs")
  T.check(not Mon.vanillaShiny(packed.dvs), "a Pokemon that is not shiny never leaves shiny")
  T.eq(Mon.vanillaGender(data.pokemon.TESTMON, packed.dvs), "female", "a female leaves female")
  T.check(packed.extra and packed.extra[Link.KEY] ~= nil, "with its record beside the DVs")
  T.check(Ivs.hasMarks(mon.dvs) and Ivs.unpack(mon.dvs).attack == 31, "the Pokemon at home is not changed")
  -- 31s as near 15s as a female of a half-female species allows (Attack 7).
  T.eq(packed.dvs.defense + packed.dvs.speed + packed.dvs.special, 45, "its other DVs are 15")
end

do
  local mon = owned("TESTMON", exports.perfect(), true, "male")
  local packed = Protocol.packMon2(mon)
  T.check(Mon.vanillaShiny(packed.dvs), "a shiny with 31s leaves with Crystal's shiny pattern")
  T.eq(Mon.vanillaGender(data.pokemon.TESTMON, packed.dvs), "male", "and its gender")
  T.eq(packed.dvs.attack, 15, "the nearest shiny Attack to 31")
  -- A game without the mod reads it from the DVs alone.
  local there = arrive(packed)
  T.check(there.shiny == true, "a game without the mod sees it shiny")
end

do
  -- Top bits of Defense, Speed and Special 10: Crystal's shiny pattern by chance.
  local mon = owned("TESTMON", { hp = 20, attack = 5, defense = 20, speed = 21, specialAttack = 20,
    specialDefense = 21 }, false, "male")
  T.check(Mon.vanillaShiny(crystalOnly(mon.dvs)), "(its own Crystal keys make the shiny pattern)")
  local packed = Protocol.packMon2(mon)
  T.check(not Mon.vanillaShiny(packed.dvs), "it still leaves not shiny")
end

do
  -- Unown Q (17), not shiny, IVs far from its letter's DVs.
  local mon = owned("UNOWN", { hp = 3, attack = 30, defense = 2, speed = 31, specialAttack = 0,
    specialDefense = 9 }, false)
  mon.dvs = Ivs.pack(Ivs.unpack(mon.dvs), mon.dvs)
  Ivs.setLetterMark(mon.dvs, 17)
  Mon.syncIdentity(mon, data)
  T.eq(mon.unownLetter, 17, "(an Unown Q)")
  local packed = Protocol.packMon2(mon)
  T.eq(Unown.letterFromDVs(crystalOnly(packed.dvs)), 17, "an Unown leaves showing its letter")
  local starter = owned("STARTER", exports.perfect(), true, "female")
  local sp = Protocol.packMon2(starter)
  T.check(Mon.vanillaShiny(sp.dvs), "a shiny female Crystal cannot show leaves shiny all the same")
end

-- ---------------------------------------------------------- what comes back

do
  local ivs = { hp = 7, attack = 31, defense = 0, speed = 30, specialAttack = 1, specialDefense = 29 }
  local mon = owned("TESTMON", ivs, true, "female")
  local back = trade(arrive(Protocol.packMon2(mon)))
  T.check(Ivs.hasMarks(back.dvs), "back from a trade it is on IVs")
  local got = Ivs.unpack(back.dvs)
  T.eq(table.concat({ got.hp, got.attack, got.defense, got.speed, got.specialAttack, got.specialDefense }, ","),
    "7,31,0,30,1,29", "with the IVs it left with")
  T.check(back.shiny == true and back.gender == "female", "the shiny and the gender")
  T.check(back.extra == nil or back.extra[Link.KEY] == nil, "the record is taken off")
  T.eq(back.stats.attack, modernStat(82, 31, 50), "its stats read the IVs again")
  T.eq(back.stats.specialDefense, modernStat(100, 29, 50), "Special Defense its own")
end

do
  -- A non-shiny whose DVs a forged packet turns into the shiny pattern, with
  -- the record saying shiny: no shiny the DVs did not leave with.
  local mon = owned("TESTMON", exports.perfect(), false, "male")
  local packed = Protocol.packMon2(mon)
  packed.extra[Link.KEY].shiny = true
  local back = trade(arrive(packed))
  T.check(back.shiny ~= true, "a record cannot claim a shiny its DVs do not show")
  T.eq(Ivs.unpack(back.dvs).attack, 31, "(the record was the one sent: IVs restored)")

  local stale = Protocol.packMon2(mon)
  stale.dvs.attack = (stale.dvs.attack + 1) % 16
  local other = trade(arrive(stale))
  T.check(Ivs.hasMarks(other.dvs), "DVs changed on the way: converted all the same")
  T.eq(Ivs.unpack(other.dvs).attack, stale.dvs.attack * 2 + 1, "from the DVs that arrived (DV x 2 + 1)")
  T.check(other.extra == nil or other.extra[Link.KEY] == nil, "the stale record is dropped")
end

do
  -- A Pokemon from a game without the mod: Crystal's DVs, no record.
  local vanilla = Mon.new(data, "TESTMON", 40, { dvs = { attack = 2, defense = 10, speed = 10, special = 10 } })
  vanilla.moves = { { id = "TACKLE", pp = 35, maxPp = 35 } }
  local packed = Protocol.packMon2(vanilla)
  T.check(packed.extra == nil or packed.extra[Link.KEY] == nil, "(a Pokemon on DVs travels with no record)")
  local back = trade(arrive(packed))
  T.check(Ivs.hasMarks(back.dvs) and back.shiny == true, "it is converted on arrival, its shiny kept")
  T.eq(Ivs.unpack(back.dvs).defense, 21, "DV 10 is IV 21")
end

do
  -- Kept in a save before the game noticed (an online trade): restored when saved.
  local mon = owned("STARTER", exports.perfect(), false, "male")
  local there = arrive(Protocol.packMon2(mon))
  local box = { there }
  run.loader.events:emit("save.writing", { save = { party = box, boxes = {} } })
  T.eq(Ivs.unpack(there.dvs).specialDefense, 31, "a traded Pokemon in a save is restored when the game saves")
end

-- ---------------------------------------------------------- link battles

do
  local mon = owned("TESTMON", exports.perfect(), true, "female")
  local packed = Protocol.packMon2(mon)
  local mine = Protocol.unpackMon2(data, wire(packed), { strict = true })
  local theirs = Protocol.unpackMon2(data, wire(packed), { strict = true })
  run.loader.events:emit("pokemon.received", { mon = mine, from = "link" })
  run.loader.events:emit("pokemon.received", { mon = theirs, from = "link" })
  local before = mine.stats.attack
  local got = exports.get(mine, data)
  T.check(not Ivs.isIvs(mine.dvs), "a Pokemon lent for a link battle is not converted")
  T.eq(mine.stats.attack, before, "its stats stay the ones the other game works out")
  T.eq(got.attack, mine.dvs.attack * 2 + 1, "get reads its DVs as IVs")
  T.eq(exports.set(mine, exports.perfect(), data), nil, "set refuses it")
  T.eq(mine.stats.attack, theirs.stats.attack, "both sides of the battle agree")
end

-- ---------------------------------------------------------- NPC trades

do
  local row = { give = "STARTER", get = "TESTMON", nickname = "KENYA", dvs = { 0x1A, 0x9F },
    otName = "MIKE", otId = 48926, gender = NpcTrade.TRADE_GENDER_EITHER }
  local trader = { party = { owned("STARTER", exports.perfect(), false, "male") }, pokedex = {} }
  local given, received = NpcTrade.perform(data, trader, row, 1)
  T.check(given ~= nil and received ~= nil, "(the NPC trade went through)")
  T.check(Ivs.hasMarks(received.dvs), "the NPC's Pokemon joins the party on IVs")
  local got = Ivs.unpack(received.dvs)
  T.eq(table.concat({ got.attack, got.defense, got.speed, got.specialAttack }, ","), "3,21,19,31",
    "its IVs are the trade's DVs x 2 + 1")
  T.eq(received.gender, "female", "and the gender Crystal's DVs give it (Attack 1)")
  T.eq(received.stats.attack, modernStat(82, 3, 50), "its stats read the IVs")
end

run.release()
T.finish("gleaming_ivs link")
