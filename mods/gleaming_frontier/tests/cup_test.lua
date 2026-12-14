-- The weekly cup, pull request 1 (docs/dev/casual-cup-shiny-plan.md): the
-- week, its rule, the record, the entry's checks, RESULTS and the steward's
-- talk.  The steward in the game is the driver's (tests/drivers/cup.lua).
-- luacheck: ignore 311
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Cup = require("mods.gleaming_frontier.src.cup.Cup")
local Steward = require("mods.gleaming_frontier.src.cup.Steward")
local Teams = require("mods.gleaming_frontier.src.cup.Teams")
local R = require("mods.gleaming_frontier.src.Rules")

local function store()
  local t = {}
  return { get = function(_, k) return t[k] end, set = function(_, k, v) t[k] = v end, raw = t }
end

-- ------------------------------------------------------------- the week
local monday = Cup.civilDays(2026, 12, 14)
T.eq(Cup.civilDays(1970, 1, 1), 0, "1970-01-01 is day 0")
T.eq(Cup.week(monday), Cup.week(monday + 6), "Monday to Sunday is one week")
T.eq(Cup.week(monday - 1) + 1, Cup.week(monday), "a week starts on Monday")
T.eq(Cup.nextWeek(monday + 3), monday + 7, "the rule ends next Monday")
local seen = {}
for i = 0, 4 do seen[Cup.rule(monday + 7 * i)] = true end
for _, r in ipairs(Cup.RULES) do T.check(seen[r], r .. " comes in five weeks") end
T.eq(Cup.rule(monday), Cup.rule(monday + 35), "the turn repeats every five weeks")
T.eq(Cup.today({ day = function() return 812 end }), 812, "Gleaming Clock's day wins")
T.eq(Cup.today(nil, os.time({ year = 2026, month = 12, day = 14, hour = 12 })), monday,
  "without the clock, the computer's date")

-- ------------------------------------------------------------- the record
local s = store()
local r = Cup.record(s)
T.eq(r.wins, 0, "a new save has no cups")
T.check(not Cup.entered(r, monday), "not entered")
Cup.enter(s, monday + 2)
T.check(Cup.entered(Cup.record(s), monday + 6), "entered this week")
T.check(not Cup.entered(Cup.record(s), monday + 7), "a new week, a new entry")
Cup.won(s, "LITTLE", false)
Cup.won(s, "LITTLE", true)
r = Cup.record(s)
T.eq(r.wins, 2, "two cups")
T.eq(r.byRule.LITTLE, 2, "both LITTLE")
T.eq(r.rivalWins.kris, 1, "one final against the rival (Kris)")
local three = store()
Cup.won(three, "LITTLE", "laser")
T.eq(Cup.record(three).rivalWins.laser, 1, "one against Laser")
Cup.won(three, "LITTLE", "cap")
Cup.won(three, "LITTLE", true)
local all = Cup.resultLines(Cup.record(three), { kris = "KRIS", cap = "CAP", laser = "LASER" })
T.eq(table.concat(all, "|", 6), "Finals VS KRIS 1|Finals VS CAP 1|Finals VS LASER 1", "a line for each rival")
local old = store()
old.raw.cup = { rivalWins = 3 }
T.eq(Cup.record(old).rivalWins.kris, 3, "an older record's finals are Kris's")
-- The turn.
local turn = store()
T.eq(Cup.rivalOf(Cup.record(turn), false), "kris", "Kris until Cap and Laser are retired")
Cup.fought(turn, "kris", false)
T.eq(Cup.rivalOf(Cup.record(turn), true), "cap", "then Cap first")
Cup.fought(turn, "cap", true)
T.eq(Cup.rivalOf(Cup.record(turn), true), "laser", "Laser once Cap was fought")
Cup.fought(turn, "laser", true)
T.eq(Cup.rivalOf(Cup.record(turn), true), "kris", "then Kris")
Cup.fought(turn, "kris", true)
T.eq(Cup.rivalOf(Cup.record(turn), true), "cap", "and round again")
local broken = store()
broken.raw.cup = { wins = "junk", byRule = 4 }
T.eq(Cup.record(broken).wins, 0, "a broken record reads 0")

-- ------------------------------------------------------------- the rules
local pokemon = {
  PICHU = { types = { "ELECTRIC", "ELECTRIC" }, evolutions = { { into = "PIKACHU" } } },
  PIKACHU = { types = { "ELECTRIC", "ELECTRIC" }, evolutions = { { into = "RAICHU" } } },
  RAICHU = { types = { "ELECTRIC", "ELECTRIC" } },
  MAREEP = { types = { "ELECTRIC", "ELECTRIC" }, evolutions = { { into = "FLAAFFY" } } },
  FLAAFFY = { types = { "ELECTRIC", "ELECTRIC" }, evolutions = { { into = "AMPHAROS" } } },
  MAGNEMITE = { types = { "ELECTRIC", "STEEL" }, evolutions = { { into = "MAGNETON" } } },
  TAUROS = { types = { "NORMAL", "NORMAL" } },
  GEODUDE = { types = { "ROCK", "GROUND" }, evolutions = { { into = "GRAVELER" } } },
}
local function mon(species, item) return { species = species, item = item } end
T.check(Cup.little(pokemon, "PICHU"), "Pichu is LITTLE")
T.check(not Cup.little(pokemon, "PIKACHU"), "Pikachu evolved from Pichu")
T.check(not Cup.little(pokemon, "TAUROS"), "Tauros can't evolve")
local name = function(m) return m.species end
local ok, why = Cup.check("LITTLE", { mon("PICHU"), mon("MAREEP"), mon("GEODUDE") }, pokemon, name)
T.check(ok, "three LITTLE ones enter")
ok, why = Cup.check("LITTLE", { mon("PICHU"), mon("FLAAFFY"), mon("GEODUDE") }, pokemon, name)
T.check(not ok and why:find("FLAAFFY"), "Flaaffy is refused by name")
local shared
ok, why, shared = Cup.check("MONOTYPE", { mon("PICHU"), mon("MAREEP"), mon("MAGNEMITE") }, pokemon, name)
T.check(ok and shared[1] == "ELECTRIC", "three ELECTRIC share a type")
ok, why = Cup.check("MONOTYPE", { mon("PICHU"), mon("MAREEP"), mon("TAUROS") }, pokemon, name)
T.eq(why, Cup.TEXT.refuseMono, "Tauros breaks MONOTYPE")
ok, why = Cup.check("INVERSE", { mon("PICHU"), mon("PICHU"), mon("TAUROS") }, pokemon, name)
T.eq(why, Cup.TEXT.refuseSpecies, "the Species Clause holds")
ok, why = Cup.check("INVERSE", { mon("PICHU", "LEFTOVERS"), mon("MAREEP", "LEFTOVERS"), mon("TAUROS") }, pokemon, name)
T.eq(why, Cup.TEXT.refuseItems, "the Item Clause holds")
ok = Cup.check("NO_ITEMS", { mon("PICHU", "LEFTOVERS"), mon("MAREEP", "LEFTOVERS"), mon("TAUROS") }, pokemon, name)
T.check(ok, "under NO ITEMS the items don't count")
ok, why = Cup.check("INVERSE", { mon("PICHU"), { species = "EGG" }, mon("TAUROS") }, pokemon, name)
T.eq(why, Cup.TEXT.refuseEgg, "an Egg is refused")
ok, why = Cup.check("INVERSE", { mon("PICHU"), mon("MAREEP"), mon("TAUROS") }, pokemon, name,
  function(m) return m.species == "MAREEP" end)
T.eq(why, Cup.TEXT.refuseEgg, "the engine's Egg check is asked")

-- ------------------------------------------------------------- RESULTS
T.eq(Cup.resultText(Cup.resultLines(Cup.record(store()))), Cup.TEXT.noResults, "no cups yet")
local lines = Cup.resultLines(Cup.record(s), "KRIS")
T.eq(#lines, 6, "five rules and the rival")
T.eq(lines[1], "LITTLE 2", "LITTLE 2")
T.eq(lines[6], "Finals VS KRIS 1", "finals against Kris")
T.eq(#Cup.resultLines(Cup.record(s), nil), 5, "no rival line without Gleaming Rivals")

-- 18 glyphs a line (#MON is POKé + MON = 7); a name is 10 at most, the
-- rival's (KRIS, CHRIS) 5.
for key, text in pairs(Cup.TEXT) do
  local fill = key == "rivalRow" and "CHRIS" or "XXXXXXXXXX"
  for line in (text:gsub("#", "POKé") .. "\n"):gmatch("([^\n\f\v]*)[\n\f\v]") do
    T.check(#line:gsub("%%s", fill):gsub("%%d", "99") <= 18 + (line:find("\195\169") and 1 or 0),
      ("TEXT.%s fits: %q"):format(key, line))
  end
end

-- ------------------------------------------------------------- the steward
-- `fights`: the outcomes of the three battles; `extra`: env fields.
local fought, paid
local function talk(day, party, picks, menu, st, fights, extra)
  local said = {}
  local p = 0
  fought, paid = {}, 0
  local env = {
    say = function(t) said[#said + 1] = t end,
    menu = function(_, labels) said[#said + 1] = "[" .. table.concat(labels, ",") .. "]"; return menu end,
    pick = function() p = p + 1; return picks[p] end,
    party = party, pokemon = pokemon, name = name, store = st or store(), day = day,
    fight = function(n, rule, mons, _, final)
      fought[#fought + 1] = { n = n, rule = rule, mons = mons, final = final }
      return (fights or {})[n] or "win"
    end,
    give = function(bp) paid = paid + bp end,
    rentals = function() return { mon("PICHU"), mon("TAUROS"), mon("MAREEP"), mon("GEODUDE"),
      mon("MAGNEMITE"), mon("RAICHU") } end,
  }
  for k, v in pairs(extra or {}) do env[k] = v end
  local what, wins = Steward.scene(env)
  return what, said, wins
end
-- A LITTLE week.
local little
for i = 0, 4 do if Cup.rule(monday + 7 * i) == "LITTLE" then little = monday + 7 * i end end
local party = { mon("PICHU"), mon("FLAAFFY"), mon("MAREEP"), mon("GEODUDE") }
local cupStore = store()
local what, said, wins = talk(little, party, { 1, 3, 4 }, 1, cupStore, nil,
  { goldCap = function() return "GOLD CAP" end })
T.eq(what, "won", "a good three enters and wins")
T.eq(wins, 3, "three battles won")
T.eq(#fought, 3, "three battles")
T.eq(fought[1].mons[2].species, "MAREEP", "with the three picked")
T.eq(paid, Cup.BP_CUP, "8 BP for the cup")
T.eq(said[#said], Cup.TEXT.item:format("GOLD CAP"), "and a GOLD CAP")
T.check(Cup.entered(Cup.record(cupStore), little), "the week's entry is spent")
T.eq(Cup.record(cupStore).byRule.LITTLE, 1, "a LITTLE cup counted")
T.eq(said[1], Cup.TEXT.greeting:format("LITTLE"), "the week's rule first")
what, said, wins = talk(little, party, { 1, 3, 4 }, 1, store(), { "win", "lose" })
T.eq(what, "lost", "lost the second battle")
T.eq(#fought, 2, "no third battle")
T.eq(paid, 2, "2 BP for the battle won")
what = talk(little, party, { 1, 3, 4 }, 1, store())
T.eq(paid, Cup.BP_CUP + Cup.BP_NO_CAP, "without Gleaming IVs, 16 BP more")
what = talk(little, party, { 1, 3, 4 }, 1, store(), nil, { rivalIn = true, rivalBefore = "HI" })
T.check(fought[3].final and not fought[2].final, "the rival in the final")
local st = store()
what, said = talk(little, party, { 1, 1, 2, 3 }, 1, st)
T.eq(what, "refused", "Flaaffy refused")
T.check(said[#said]:find("FLAAFFY"), "with its name")
T.eq(said[6], Cup.TEXT.same, "the same one twice is asked again")
T.check(not Cup.entered(Cup.record(st), little), "a refused entry is not spent")
what = talk(little, party, { 1, nil }, 1)
T.eq(what, "later", "B on the party screen leaves")
what = talk(little, party, {}, 3)
T.eq(what, "later", "CANCEL")
what, said = talk(little, party, {}, 2, s)
T.eq(what, "results", "RESULTS")
T.check(said[#said]:find("LITTLE 2"), "RESULTS lists the cups")
-- RENTAL: three of the six lent.
local rental
for i = 0, 4 do if Cup.rule(monday + 7 * i) == "RENTAL" then rental = monday + 7 * i end end
what, said = talk(rental, party, { 2, 5, 6 }, 1)
T.eq(what, "won", "RENTAL with the lent ones")
T.eq(fought[1].mons[1].species, "TAUROS", "the lent Tauros")
T.eq(said[4], Cup.TEXT.rentalPick, "pick three of mine")
-- NO ITEMS warns.
local noItems
for i = 0, 4 do if Cup.rule(monday + 7 * i) == "NO_ITEMS" then noItems = monday + 7 * i end end
what, said = talk(noItems, { mon("PICHU", "LEFTOVERS"), mon("TAUROS"), mon("MAREEP") }, { 1, 2, 3 }, 1)
local warned = false
for _, line in ipairs(said) do if line == Cup.TEXT.stripped then warned = true end end
T.check(warned, "NO ITEMS says the items stay home")
-- A week already entered.
Cup.enter(st, little)
what, said = talk(little, party, {}, 1, st)
T.eq(what, "results", "entered: the menu is RESULTS, CANCEL")
T.eq(said[1], Cup.TEXT.done, "come back next week")

-- The map object.
local def = { objects = { { index = 1, sprite = "SPRITE_NURSE" } } }
T.check(Steward.place(def, "SPRITE_GENTLEMAN", true), "the steward comes in")
T.check(not Steward.place(def, "SPRITE_GENTLEMAN", true), "once")
T.eq(def.objects[2].x, Steward.X, "at his cell")
T.eq(def.objects[2].index, 2, "the next index")
T.check(Steward.place(def, "SPRITE_GENTLEMAN", false), "before the Hall of Fame he is not there")
T.eq(#def.objects, 1, "taken out")

-- ------------------------------------------------------------- the teams
local sets = {
  { species = "RAICHU", tier = 0 }, { species = "AMPHAROS", tier = 1 }, { species = "MAGNETON", tier = 1 },
  { species = "TAUROS", tier = 2 }, { species = "GOLEM", tier = 2 }, { species = "MEWTWO", tier = 3 },
  { species = "SNORLAX", tier = 3 }, { species = "ELECTRODE", tier = 0 }, { species = "LANTURN", tier = 1 },
}
local poke = {}
for k, v in pairs(pokemon) do poke[k] = v end
poke.AMPHAROS = { types = { "ELECTRIC", "ELECTRIC" } }
poke.MAGNETON = { types = { "ELECTRIC", "STEEL" } }
poke.GOLEM = { types = { "ROCK", "GROUND" } }
poke.GRAVELER = { types = { "ROCK", "GROUND" }, evolutions = { { into = "GOLEM" } } }
poke.MEWTWO = { types = { "PSYCHIC_TYPE" } }
poke.SNORLAX = { types = { "NORMAL" } }
poke.ELECTRODE = { types = { "ELECTRIC" } }
poke.LANTURN = { types = { "WATER", "ELECTRIC" } }
local function species(picks)
  local out = {}
  for i, p in ipairs(picks) do out[i] = p.set and p.set.species or p.species end
  table.sort(out)
  return table.concat(out, ",")
end
local rand = R.rng(5, 1)
local picks = Teams.foe("LITTLE", 1, sets, poke, rand)
T.eq(#picks, 3, "three LITTLE foes")
for _, p in ipairs(picks) do T.check(Cup.little(poke, p.species), p.species .. " is LITTLE") end
picks = Teams.foe("INVERSE", 3, sets, poke, R.rng(5, 3))
T.eq(#picks, 3, "three foes")
for _, p in ipairs(picks) do T.check(p.set.species ~= "MEWTWO", "Mewtwo never") end
local t
picks, t = Teams.foe("MONOTYPE", 2, sets, poke, R.rng(9), { "NORMAL" })
T.check(t ~= nil and t ~= "NORMAL", "a foe type, not the player's: " .. tostring(t))
for _, p in ipairs(picks) do
  local has = false
  for _, ty in ipairs(Cup.typesOf(poke, p.set.species)) do if ty == t then has = true end end
  T.check(has, p.set.species .. " has the foe's type")
end
T.eq(#Teams.rentals(sets, R.rng(1)), 6, "six rentals")
do
  local held = {}
  for i, one in ipairs(sets) do one.item = i <= 4 and "LEFTOVERS" or ("ITEM" .. i) end
  local six = Teams.rentals(sets, R.rng(1))
  local twice = false
  for _, p in ipairs(six) do
    if held[p.set.item] then twice = true end
    held[p.set.item] = true
  end
  T.check(not twice, "no item twice among the rentals")
  for _, one in ipairs(sets) do one.item = nil end
end
T.eq(species(Teams.rival("INVERSE", { "TAUROS", "AMPHAROS", "GOLEM", "SNORLAX" }, sets, poke, R.rng(2))),
  "AMPHAROS,GOLEM,TAUROS", "the rival brings their own")
picks = Teams.rival("LITTLE", { "RAICHU", "AMPHAROS", "GOLEM" }, sets, poke, R.rng(2))
T.eq(species(picks), "GEODUDE,MAREEP,PICHU", "under LITTLE, their first stages")
picks, t = Teams.rival("MONOTYPE", { "AMPHAROS", "MAGNETON", "GOLEM" }, sets, poke, R.rng(2), { "ROCK" })
T.eq(t, "ELECTRIC", "MONOTYPE: the type most of theirs share")
T.eq(#picks, 3, "three")
T.eq(Teams.base(poke, "RAICHU"), "PICHU", "Raichu's line starts at Pichu")

-- INVERSE's chart.
local Install = require("mods.gleaming_frontier.src.cup.Install")
local inv = Install.inverse({
  { attacker = "FIRE", defender = "GRASS", multiplier = 20 },
  { attacker = "FIRE", defender = "WATER", multiplier = 5 },
  { attacker = "NORMAL", defender = "GHOST", multiplier = 0 } })
T.eq(inv[1].multiplier, 5, "super effective turns not very")
T.eq(inv[2].multiplier, 20, "not very turns super")
T.eq(inv[3].multiplier, 20, "no effect turns super")

T.finish("gleaming_frontier cup")
