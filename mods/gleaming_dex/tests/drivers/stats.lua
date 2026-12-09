-- Gleaming Dex PR 3 in the real game: the entry's Stats and Bio pages.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_ui gleaming_dex gleaming_evs gleaming_abilities" \
--     tools/driver.sh mods/gleaming_dex/tests/drivers/stats.lua
--
-- Checks: right from Info opens Stats on a caught species (the six base
-- stats and their total from Crystal's data; the EVs it gives with Gleaming
-- EVs; the abilities with Gleaming Abilities, A the next one), right again
-- Bio (catch rate, growth, egg groups, hatch, gender, the evolution line,
-- the wild items) and Area; a species only seen skips Stats and Bio; up
-- and down go to the seen species before and after; a branched line
-- (Eevee) pages with A; POKEDEX CRYSTAL on Stats gives Crystal's entry
-- back.  Shots in SHOT_DIR (stats-<n>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[stats] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[stats] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader.exports.gleaming_dex
  if not ok(exports ~= nil and exports.installed(), "the mod is in place") then return finish() end
  local world, save = game.world, game.save
  local function loaded(id)
    local m = loader.mods[id]
    return m ~= nil and m.state == "loaded"
  end
  local withEvs, withAbilities = loaded("gleaming_evs"), loaded("gleaming_abilities")

  save.pokedex = save.pokedex or {}
  save.pokedex.seen, save.pokedex.caught = {}, {}
  local caught = { "BULBASAUR", "IVYSAUR", "VENUSAUR", "EEVEE", "VAPOREON", "UMBREON", "PIKACHU", "PICHU",
    "TYROGUE", "SNORLAX", "SCYTHER", "CHANSEY", "DITTO", "GOLBAT" }
  for _, s in ipairs(caught) do save.pokedex.seen[s], save.pokedex.caught[s] = true, true end
  save.pokedex.seen.HITMONLEE = true
  save.pokedex.seen.ESPEON = true
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local n = 0
  local function shoot(name)
    n = n + 1
    U.wait(3)
    local before = exports.entryDrawn()
    U.wait(20)
    local drawn = exports.entryDrawn() - before
    U.shot(game, ("%s/stats-%d-%s.png"):format(out, n, name))
    return drawn
  end
  local function top() return game.stack:top() end
  local function waitTop(pred)
    for _ = 1, 300 do
      if pred(top()) then return top() end
      U.wait(1)
    end
    return nil
  end
  local function isDex(s) return s and s.rows and s.drawList and s.dex end
  local function tap(btn, frames)
    U.tap(game, btn)
    U.wait(frames or 8)
  end
  local function goTo(menu, species)
    for i, r in ipairs(menu.rows) do if r.species == species then menu.index = i end end
    menu:ensureVisible()
    U.wait(4)
  end
  local function view() return exports.last().view end

  save.lastDexMode = "OLD"
  game:pushStartMenuItem("pokedex")
  local menu = waitTop(isDex)
  if not ok(menu ~= nil, "the Pokedex opened") then return finish() end
  U.wait(30)

  -- Bulbasaur: Stats.
  goTo(menu, "BULBASAUR")
  tap("a", 30)
  tap("right", 20)
  ok(menu.view == "gleaming_stats", "right from Info opens Stats (%s)", tostring(menu.view))
  ok(shoot("bulbasaur-stats") > 0, "Stats is drawn by this mod")
  local v = view()
  ok(v.page == "stats" and v.total == 318 and v.stats[1].value == 45 and v.stats[2].value == 49,
    "Bulbasaur: HP 45, Attack 49, total 318 (%s)", tostring(v.total))
  if withEvs then
    ok(v.evs and (v.evs.specialAttack or 0) == 1, "Gleaming EVs: +1 Sp.Atk")
  else
    ok(v.evs == nil, "without Gleaming EVs: no EVs")
  end
  if withAbilities then
    ok(v.abilities and v.abilities[1].name == "Overgrow" and v.abilities[2].hidden,
      "Gleaming Abilities: Overgrow, Chlorophyll hidden")
    tap("a", 10)
    shoot("bulbasaur-stats-hidden")
    ok(view().ability == 2, "A picks the next ability (%s)", tostring(view().ability))
  else
    ok(v.abilities == nil, "without Gleaming Abilities: no pills")
  end

  -- Bio.
  tap("right", 20)
  ok(menu.view == "gleaming_bio", "right opens Bio (%s)", tostring(menu.view))
  shoot("bulbasaur-bio")
  v = view()
  ok(v.catchRate == 45 and v.growth == "Medium Slow" and v.eggGroups == "Monster, Grass",
    "Bulbasaur: catch 45, Medium Slow, Monster, Grass (%s, %s)", tostring(v.growth), tostring(v.eggGroups))
  ok(v.hatch == 20 * 256 and v.female == 0.125, "hatch 5120 steps, 12.5%% female (%s, %s)", tostring(v.hatch),
    tostring(v.female))
  local st = v.evolution.stages
  ok(st and #st == 3 and st[2].how == "Lv16" and st[3].how == "Lv32" and st[1].current,
    "a straight line of three: Lv16, Lv32")
  tap("right", 20)
  ok(menu.view == "gleaming_moves", "right opens Moves (%s)", tostring(menu.view))
  tap("left", 20)

  -- Up and down: the seen species around it.
  tap("down", 20)
  ok(view().species == "IVYSAUR" and menu.view == "gleaming_bio", "down: Ivysaur, still Bio (%s)",
    tostring(view().species))
  shoot("ivysaur-bio")
  tap("up", 20)
  ok(view().species == "BULBASAUR", "up: back to Bulbasaur")
  tap("b", 20)

  -- Eevee: a branched line, A pages it.
  goTo(menu, "EEVEE")
  tap("a", 30)
  tap("left", 20)
  tap("left", 20)
  tap("left", 20)
  ok(menu.view == "gleaming_bio", "left three times from Info: Bio (%s)", tostring(menu.view))
  shoot("eevee-bio")
  v = view()
  ok(v.evolution.links and #v.evolution.links == 5 and v.evoPages == 2, "Eevee: 5 links on 2 pages")
  tap("a", 10)
  shoot("eevee-bio-2")
  ok(view().evoPage == 1, "A: the next links")
  tap("b", 20)

  -- More lines for the shots: Pikachu (stone, wild item), Tyrogue (stats),
  -- Snorlax (no evolution), Scyther (trade with an item), Chansey (all
  -- female), Ditto (genderless), Golbat (happiness).
  local shots = {
    { "PIKACHU", "Lv?", "pikachu" }, { "TYROGUE", nil, "tyrogue" }, { "SNORLAX", nil, "snorlax" },
    { "SCYTHER", nil, "scyther" }, { "CHANSEY", nil, "chansey" }, { "DITTO", nil, "ditto" },
    { "GOLBAT", nil, "golbat" },
  }
  for _, s in ipairs(shots) do
    goTo(menu, s[1])
    tap("a", 30)
    tap("right", 20)
    shoot(s[3] .. "-stats")
    tap("right", 20)
    shoot(s[3] .. "-bio")
    tap("b", 20)
  end
  goTo(menu, "SNORLAX")
  tap("a", 30)
  tap("right", 20)
  tap("right", 20)
  v = view()
  ok(v.evolution.stages and #v.evolution.stages == 1, "Snorlax does not evolve")
  ok(v.wildItems[1] and v.wildItems[1].name == "Leftovers", "Snorlax holds Leftovers (%s)",
    tostring(v.wildItems[1] and v.wildItems[1].name))
  tap("b", 20)
  goTo(menu, "DITTO")
  tap("a", 30)
  tap("right", 20)
  tap("right", 20)
  ok(view().female == nil, "Ditto: genderless")
  tap("b", 20)
  goTo(menu, "CHANSEY")
  tap("a", 30)
  tap("right", 20)
  tap("right", 20)
  ok(view().female == 1, "Chansey: all female")
  tap("b", 20)

  -- Hitmonlee only seen: Stats and Bio skipped.
  goTo(menu, "HITMONLEE")
  tap("a", 30)
  tap("right", 20)
  ok(menu.view == "area", "seen only: right skips Stats, Bio and Moves (%s)", tostring(menu.view))
  tap("left", 20)
  shoot("hitmonlee-seen")
  ok(view().locked.stats and view().locked.bio, "seen only: Stats and Bio dimmed")
  tap("b", 20)

  -- CRYSTAL on Stats: Crystal's entry.
  goTo(menu, "BULBASAUR")
  tap("a", 30)
  tap("right", 20)
  loader.modOptions.gleaming_dex = loader.modOptions.gleaming_dex or {}
  loader.modOptions.gleaming_dex.dex = "crystal"
  U.wait(10)
  ok(menu.view == "entry", "CRYSTAL on Stats: Crystal's entry (%s)", tostring(menu.view))
  loader.modOptions.gleaming_dex.dex = "gleaming"
  finish()
end
