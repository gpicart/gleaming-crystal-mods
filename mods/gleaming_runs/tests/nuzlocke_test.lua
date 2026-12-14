-- Gleaming Runs, PR 2: the Nuzlocke's rules (src/Nuzlocke.lua), alone.
--
--   * one catch per map, the dupes and shiny clauses, the refusal's line;
--   * the fainted released into the memorial, their held items to the bag;
--   * a loss with a boxed reserve, a loss with none (the run's end);
--   * the completion, once.
--
-- No ROM: the rules in the game are the driver's (tests/drivers/nuzlocke.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")

local MOD = "mods/gleaming_runs"
package.path = MOD .. "/?.lua;" .. package.path
local N = require("src.Nuzlocke")

-- ------------------------------------------------------------ encounters
local rec = N.record({})
T.eq(N.encounter(rec, "ROUTE_29", "PIDGEY", false, false), "counts", "the first wild Pokemon on a map counts")
T.eq(rec.met.ROUTE_29, "PIDGEY", "... and is kept as the map's")
T.eq(N.encounter(rec, "ROUTE_29", "SENTRET", false, false), "taken", "the second on that map: taken")
T.check(not N.mayCatch("taken"), "a taken map refuses the ball")
T.eq(N.encounter(rec, "ROUTE_29", "HOOTHOOT", true, false), "shiny", "a shiny may always be caught")
T.check(N.mayCatch("shiny"), "... the ball goes")
T.eq(N.encounter(rec, "ROUTE_30", "PIDGEOTTO", false, true), "dupe", "an owned line: a dupe")
T.eq(rec.met.ROUTE_30, nil, "... and the map is still free")
T.eq(N.encounter(rec, "ROUTE_30", "CATERPIE", false, false), "counts", "the next one there counts")
T.check(N.mayCatch(nil), "no verdict (the rule was off at the start): the ball goes")

T.eq(N.refusal("taken", "PIDGEY"), "PIDGEY was\nthis area's catch!", "the refusal names the map's first")
T.eq(N.refusal("dupe", "PIDGEY"), N.REFUSED_DUPE, "a dupe's own line")
T.eq(N.refusal("taken", nil), N.REFUSED_NONE, "no name: the plain line")

-- Lines fit Crystal's box: 18 letters a line, with a ten-letter name.
for _, line in ipairs({ N.REFUSED:format("ABCDEFGHIJ"), N.REFUSED_DUPE, N.REFUSED_NONE,
    N.GONE:format("ABCDEFGHIJ"), N.JOINED:format("ABCDEFGHIJ"), N.ENDED, N.COMPLETED }) do
  for part in (line .. "\n"):gmatch("(.-)\n") do
    T.check(#part <= 18, ("a line of 18 letters at most: %q"):format(part))
  end
end

-- ------------------------------------------------------------ the Pokedex
local bases = { PIDGEOTTO = "PIDGEY", PIDGEOT = "PIDGEY", CROBAT = "ZUBAT", GOLBAT = "ZUBAT" }
local function baseOf(s) return bases[s] or s end
T.check(N.owned({ PIDGEY = true }, "PIDGEOT", baseOf), "Pidgey caught: Pidgeot is a dupe")
T.check(N.owned({ GOLBAT = true }, "ZUBAT", baseOf), "Golbat caught: Zubat is a dupe")
T.check(not N.owned({ PIDGEY = false, SENTRET = true }, "PIDGEOT", baseOf), "a seen-only mark is no dupe")
T.check(not N.owned(nil, "PIDGEY", baseOf), "no Pokedex: no dupe")

-- ------------------------------------------------------------ maps
T.check(N.excludedMap("BATTLE_TOWER_BATTLE_ROOM"), "the Battle Tower is its own")
T.check(N.excludedMap("GLEAMING_TRIAL_ISLE_ROOM"), "Trial Isle's rooms are their own")
T.check(N.excludedMap(nil), "no map: nothing counted")
T.check(not N.excludedMap("ROUTE_29"), "a route counts")

-- ------------------------------------------------------------ releases
local function mon(species, hp, extra)
  local m = { species = species, hp = hp, level = 10 }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end
local bag = {}
local function ctx(withdrawn)
  return {
    name = function(m) return m.nickname or m.species end,
    now = 100,
    toBag = function(item) bag[#bag + 1] = item end,
    withdraw = function(save, b, s)
      local m = table.remove(save.boxes[b], s)
      m.hp = 20
      save.party[#save.party + 1] = m
      if withdrawn then withdrawn[#withdrawn + 1] = m end
      return true, m
    end,
  }
end

rec = N.record({})
local save = { party = { mon("CYNDAQUIL", 0, { nickname = "EMBER", item = "BERRY" }), mon("PIDGEY", 12),
  mon("SENTRET", 0), { species = "TOGEPI", isEgg = true, hp = 0 } }, boxes = {} }
local lines = N.afterBattle(rec, save, "win", ctx())
T.eq(#save.party, 2, "two fainted released: Pidgey and the egg stay")
T.eq(save.party[1].species, "PIDGEY", "... Pidgey first")
T.eq(save.party[2].isEgg, true, "... an egg is never released")
T.eq(#rec.fallen, 2, "two in the memorial")
T.eq(rec.fallen[1].name, "EMBER", "... in party order, by nickname")
T.eq(rec.fallen[2].name, "SENTRET", "... by species name without one")
T.eq(lines[1], "EMBER\nis gone...", "a line names each")
T.eq(#lines, 2, "one line each")
T.eq(bag[1], "BERRY", "the held item goes back to the bag")
T.eq(rec.ended, nil, "the run goes on")

-- A loss with a boxed reserve: the party released, the first boxed joins.
rec = N.record({})
save = { party = { mon("PIDGEY", 0), mon("SENTRET", 0) },
  boxes = { [1] = { { species = "TOGEPI", isEgg = true }, mon("HOOTHOOT", 0), mon("MAREEP", nil) }, [2] = {} } }
lines = N.afterBattle(rec, save, "lose", ctx())
T.eq(#save.party, 1, "a loss with a reserve: the party released, one joins")
T.eq(save.party[1].species, "MAREEP", "... the first healthy boxed one (eggs and fainted skipped)")
T.eq(lines[#lines], "MAREEP left\nthe PC to help.", "... with its line")
T.eq(rec.ended, nil, "the run goes on")

-- A loss with nobody left: the run ends, the party is kept.
rec = N.record({})
save = { party = { mon("PIDGEY", 0) }, boxes = { [1] = { { species = "TOGEPI", isEgg = true } } } }
lines = N.afterBattle(rec, save, "lose", ctx())
T.eq(lines[1], N.ENDED, "no one healthy anywhere: the run has ended")
T.eq(rec.ended, 100, "... and says when")
T.eq(#save.party, 1, "... the party kept for the normal game")
T.eq(#rec.fallen, 0, "... nobody released")

-- A loss is not the end with a healthy one in the party (a run away, a
-- forfeited contest).
rec = N.record({})
save = { party = { mon("PIDGEY", 0), mon("SENTRET", 5) }, boxes = {} }
N.afterBattle(rec, save, "lose", ctx())
T.eq(rec.ended, nil, "a loss with one standing: no end")
T.eq(#save.party, 1, "... the fainted one released")

-- ------------------------------------------------------------ completion
rec = N.record({})
T.check(not N.complete(rec, false, 1), "no Hall of Fame: not complete")
T.check(N.complete(rec, true, 2), "the Hall of Fame: complete")
T.check(not N.complete(rec, true, 3), "... once")
T.eq(rec.completed, 2, "... when")
local over = N.record({ ended = 1 })
T.check(not N.complete(over, true, 2), "an ended run is never complete")

T.finish("gleaming_runs nuzlocke")
