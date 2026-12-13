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
T.eq(r.rivalWins, 1, "one final against the rival")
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
local function talk(day, party, picks, menu, st)
  local said = {}
  local p = 0
  local env = {
    say = function(t) said[#said + 1] = t end,
    menu = function(_, labels) said[#said + 1] = "[" .. table.concat(labels, ",") .. "]"; return menu end,
    pick = function() p = p + 1; return picks[p] end,
    party = party, pokemon = pokemon, name = name, store = st or store(), day = day,
  }
  local what = Steward.scene(env)
  return what, said
end
-- A LITTLE week.
local little
for i = 0, 4 do if Cup.rule(monday + 7 * i) == "LITTLE" then little = monday + 7 * i end end
local party = { mon("PICHU"), mon("FLAAFFY"), mon("MAREEP"), mon("GEODUDE") }
local what, said = talk(little, party, { 1, 3, 4 }, 1)
T.eq(what, "checked", "a good three is checked")
T.eq(said[1], Cup.TEXT.greeting:format("LITTLE"), "the week's rule first")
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
-- The RENTAL week waits for pull request 2.
local rental
for i = 0, 4 do if Cup.rule(monday + 7 * i) == "RENTAL" then rental = monday + 7 * i end end
T.eq((talk(rental, party, {}, 1)), "rental", "RENTAL's Pokemon come later")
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

T.finish("gleaming_frontier cup")
