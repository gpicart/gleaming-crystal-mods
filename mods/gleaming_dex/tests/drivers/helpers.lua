-- Gleaming Dex's helpers in the real game: START on the summary, and the
-- new entry after an evolution.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_party gleaming_dex" \
--     tools/driver.sh mods/gleaming_dex/tests/drivers/helpers.lua
--
-- Checks: with Gleaming Party the summary's foot says "START Dex" on Info
-- and Stats; START opens the species' entry on Moves, left goes to the
-- other tabs, B comes back to the same summary; a species not caught opens
-- on Info; no hint and nothing for an Egg, without the Pokedex or inside a
-- battle; POKEDEX CRYSTAL opens Crystal's entry and B comes back; an
-- evolution into a species not caught opens its new entry after the
-- evolution (A twice closes it, the evolution ends), and into a caught one
-- does not.  Shots in SHOT_DIR (helpers-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[helpers] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[helpers] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader.exports.gleaming_dex
  if not ok(exports ~= nil and exports.installed(), "the mod is in place") then return finish() end
  local party = loader.exports.gleaming_party
  local withParty = party ~= nil and party.installed and party.installed()
  local world, data, save = game.world, game.data, game.save
  local function setDex(value)
    loader.modOptions.gleaming_dex = loader.modOptions.gleaming_dex or {}
    loader.modOptions.gleaming_dex.dex = value
  end
  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end

  save.pokedexReceived = true
  save.pokedex = save.pokedex or {}
  save.pokedex.seen, save.pokedex.caught = {}, {}
  for _, s in ipairs({ "QUILAVA", "CHIKORITA", "PIDGEY", "PIDGEOTTO" }) do
    save.pokedex.seen[s], save.pokedex.caught[s] = true, true
  end
  local lead = mk("QUILAVA", 18)
  lead.item = "LEFTOVERS"
  local wild = mk("SNORLAX", 30) -- in the party, never marked: a species not caught
  local egg = mk("TOGEPI", 5)
  egg.isEgg, egg.eggSteps = true, 20
  save.party = { lead, wild, egg }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local n = 0
  local function shoot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/helpers-%d-%s.png"):format(out, n, name))
  end
  local function top() return game.stack:top() end
  local function isDex(s) return s and s.rows and s.dex and s.drawList end
  local function tap(btn, frames)
    U.tap(game, btn)
    U.wait(frames or 10)
  end

  -- The summary, from the party.
  local summary = Screens.push(game, "Gen2SummaryMenu", { party = save.party, index = 1,
    onClose = function() game.stack:pop() end })
  U.wait(60)
  ok(exports.summaryDex(summary) == true, "START opens the Pokedex on a party Pokemon")
  if withParty then
    shoot("info")
    ok(party.summaryLast().dexHint == true, "Info's foot says START Dex")
    tap("right", 20)
    shoot("stats")
    ok(party.summaryLast().dexHint == true, "Stats' foot says START Dex")
    tap("left", 20)
  end

  local before = exports.fromSummary()
  tap("start", 30)
  local dex = top()
  ok(isDex(dex) and exports.fromSummary() == before + 1, "START opened the Pokedex")
  if not isDex(dex) then return finish() end
  ok(dex.rows[dex.index].species == "QUILAVA", "on Quilava (%s)", tostring(dex.rows[dex.index].species))
  ok(dex.view == "gleaming_moves", "on the Moves tab (%s)", tostring(dex.view))
  shoot("moves")
  tap("left", 20)
  ok(dex.view == "gleaming_bio", "left: Bio (%s)", tostring(dex.view))
  tap("b", 20)
  ok(top() == summary, "B comes back to the summary")
  ok(summary.index == 1 and summary.mon == lead, "the same Pokemon")

  -- A species not caught: Info.
  tap("down", 20)
  ok(summary.mon == wild, "down: Snorlax")
  tap("start", 30)
  dex = top()
  ok(isDex(dex) and dex.view == "entry", "a species not caught opens on Info (%s)", tostring(dex and dex.view))
  shoot("not-caught")
  tap("b", 20)
  ok(top() == summary, "B comes back")

  -- An Egg: nothing.
  tap("down", 20)
  ok(summary.mon == egg, "down: the Egg")
  ok(exports.summaryDex(summary) == false, "no START Dex for an Egg")
  tap("start", 20)
  ok(top() == summary, "START on an Egg does nothing")
  tap("up", 20)
  tap("up", 20)

  -- Without the Pokedex: nothing.
  save.pokedexReceived = nil
  local engineDex = save.engineFlags and save.engineFlags[require("src.core.gen2.EngineFlags").id("ENGINE_POKEDEX")]
  if save.engineFlags then save.engineFlags[require("src.core.gen2.EngineFlags").id("ENGINE_POKEDEX")] = nil end
  ok(exports.summaryDex(summary) == false, "no START Dex before Oak's Pokedex")
  if withParty then
    U.wait(10)
    ok(party.summaryLast().dexHint == false, "and no hint")
  end
  tap("start", 20)
  ok(top() == summary, "START does nothing before the Pokedex")
  save.pokedexReceived = true
  if engineDex then save.engineFlags[require("src.core.gen2.EngineFlags").id("ENGINE_POKEDEX")] = engineDex end

  -- POKEDEX CRYSTAL: Crystal's entry, B back.
  setDex("crystal")
  tap("start", 30)
  dex = top()
  ok(isDex(dex) and dex.view == "entry", "CRYSTAL: Crystal's entry (%s)", tostring(dex and dex.view))
  shoot("crystal")
  tap("b", 20)
  ok(top() == summary, "CRYSTAL: B comes back")
  setDex("gleaming")
  tap("b", 30)
  ok(top() ~= summary, "the summary closed")

  -- Inside a battle: a fake battle under the summary.
  local BattleState = require("src.ui.gen2.BattleState")
  local fake = setmetatable({ update = function() end, draw = function() end }, BattleState)
  game.stack:push(fake)
  summary = Screens.push(game, "Gen2SummaryMenu", { party = save.party, index = 1,
    onClose = function() game.stack:pop() end })
  U.wait(20)
  ok(exports.summaryDex(summary) == false, "no START Dex in a battle")
  tap("start", 20)
  ok(top() == summary, "START does nothing in a battle")
  game.stack:pop()
  game.stack:pop()
  U.wait(20)

  -- An evolution into a species not caught: its new entry.
  local function evolve(mon, into)
    save.party = { mon }
    local row
    for _, r in ipairs(data.pokemon[mon.species].evolutions or {}) do if r.into == into then row = r end end
    if not ok(row ~= nil, "%s evolves into %s in the game's data", mon.species, into) then return nil end
    local base = top()
    local seenDex, shot = nil, false
    local anim = Screens.push(game, "Gen2EvolutionAnim", { mon = mon, entry = row, index = 1,
      party = save.party, save = save, onDone = function() game.stack:pop() end })
    local frame = 0
    while top() ~= base and frame < 8000 do
      frame = frame + 1
      local t = top()
      if isDex(t) then
        seenDex = seenDex or t
        if not shot then
          shot = true
          U.wait(30)
          shoot("evolved-" .. into:lower())
          ok(t.newEntry == true and t.rows[t.index].species == into, "the new entry of %s", into)
          ok(anim.evolved ~= nil, "after the evolution was written")
        end
      end
      if frame % 30 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    ok(top() == base, "the evolution ended (%d frames)", frame)
    return seenDex
  end

  local afterBefore = exports.afterEvolution()
  local chik = mk("CHIKORITA", 16)
  local seenDex = evolve(chik, "BAYLEEF")
  ok(seenDex ~= nil and exports.afterEvolution() == afterBefore + 1, "Bayleef's entry opened once")
  ok(save.party[1].species == "BAYLEEF" and save.pokedex.caught.BAYLEEF == true, "Chikorita became Bayleef")

  local pidgey = mk("PIDGEY", 18)
  seenDex = evolve(pidgey, "PIDGEOTTO")
  ok(seenDex == nil and exports.afterEvolution() == afterBefore + 1, "Pidgeotto, caught already: no entry")
  finish()
end
