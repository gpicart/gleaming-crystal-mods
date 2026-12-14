-- Gleaming Moments in the real game: an evolution and an egg hatching.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moments/tests/drivers/moments.lua
--   (VERSION=gold GOLD_ROM=... for Gold; DRIVER_MODS="gleaming_ui gleaming_moments" for the mod alone)
--
-- Checks: with MOMENTS GLEAMING Chikorita's evolution is drawn on the stage
-- ("B Stop" while flashing) and closes on Bayleef's card after its lines,
-- with the stats it gained; A closes the card and the evolution ends with
-- Bayleef in the party.  A stopped evolution (B) has no card.  A hatching
-- from the world (Huh? ... came out of its EGG!) is drawn on the stage and
-- shows the newborn's card before "came out", with its moves.  With
-- MOMENTS CRYSTAL neither the stage nor a card is drawn.  Shots in
-- SHOT_DIR (moments-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local version = os.getenv("GLEAMING_DRIVER_VERSION") or "crystal"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[moments] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[moments] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader.exports.gleaming_moments
  if not ok(exports ~= nil and exports.installed(), "the mod is in place") then return finish() end
  local world, data, save = game.world, game.data, game.save
  local function setMoments(value)
    loader.modOptions.gleaming_moments = loader.modOptions.gleaming_moments or {}
    loader.modOptions.gleaming_moments.moments = value
  end
  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  save.pokedexReceived = true
  save.party = { mk("QUILAVA", 18) }
  world:warpToMapId("ROUTE_34", 10, 14, "down")
  U.wait(200)

  local n = 0
  local function still(name)
    n = n + 1
    U.still(game, ("%s/moments-%d-%s.png"):format(out, n, name))
  end
  local function top() return game.stack:top() end
  local function drawn() return exports.drawn() end

  -- An evolution: `press` every 20 frames (A goes on, B stops it).
  local function evolve(mon, into, press, shots)
    save.party = { mon }
    local row
    for _, r in ipairs(data.pokemon[mon.species].evolutions or {}) do if r.into == into then row = r end end
    if not ok(row ~= nil, "%s evolves into %s in the game's data", mon.species, into) then return nil end
    local base = top()
    local anim = Screens.push(game, "Gen2EvolutionAnim", { mon = mon, entry = row, index = 1,
      party = save.party, save = save, onDone = function() game.stack:pop() end })
    local seen, frame = {}, 0
    while top() ~= base and frame < 9000 do
      frame = frame + 1
      local t = top()
      local phase = t == anim and anim.phase or "other"
      if not seen[phase] then
        seen[phase] = frame
        if shots and phase == "gleamingCard" then
          U.wait(5)
          still("evolution-card")
        elseif shots and phase == "congrats" then
          U.wait(30)
          still("evolution-congrats")
        elseif phase == "other" and t and t.rows and t.newEntry then
          U.wait(30)
          if shots then still("evolution-dex") end
        end
      end
      if shots and phase == "flash" and frame - seen.flash == 60 then still("evolution-flash") end
      if frame % 20 == 0 and phase ~= "flash" and phase ~= "cry" and phase ~= "evolving" then U.tap(game, press) end
      if press == "b" and (phase == "flash" or phase == "evolving") and frame % 20 == 0 then U.tap(game, "b") end
      U.wait(1)
    end
    ok(top() == base, "the evolution ended (%d frames)", frame)
    return anim, seen
  end

  -- MOMENTS GLEAMING: the stage and the card.
  setMoments("gleaming")
  local before = drawn()
  local chik = mk("CHIKORITA", 16)
  local anim, seen = evolve(chik, "BAYLEEF", "a", true)
  local after = drawn()
  ok(after.evolution > before.evolution, "the stage was drawn (%d)", after.evolution - before.evolution)
  ok(after.evolutionCard > before.evolutionCard, "the card was drawn (%d)", after.evolutionCard - before.evolutionCard)
  ok(seen and seen.gleamingCard ~= nil and seen.congrats ~= nil and seen.gleamingCard > seen.congrats,
    "the card after the lines")
  local card = exports.lastEvolution()
  ok(card ~= nil and card.name == "Bayleef", "Bayleef's card (%s)", tostring(card and card.name))
  ok(card ~= nil and card.stats[1].gain > 0, "HP gained %s", tostring(card and card.stats[1].gain))
  ok(save.party[1].species == "BAYLEEF", "Chikorita became Bayleef")
  ok(anim ~= nil and anim.gleamingBefore ~= nil, "the stats before were read")

  -- A stopped evolution: no card.
  local cards = drawn().evolutionCard
  local stopped = evolve(mk("PIDGEY", 18), "PIDGEOTTO", "b", false)
  ok(stopped ~= nil and stopped.canceled == true, "B stopped it")
  ok(drawn().evolutionCard == cards, "no card for a stopped evolution")
  ok(save.party[1].species == "PIDGEY", "still a Pidgey")

  -- A hatching, the world's: Huh?, the animation, came out of its EGG!
  local function hatch(shots)
    local egg = mk("TOGEPI", 5)
    egg.isEgg, egg.eggSteps = true, 0
    save.party = { mk("QUILAVA", 18), egg }
    local hatchShots = {}
    world:hatchEggs()
    local frame, sawAnim, cardFrame, leftAt = 0, false, nil, nil
    while frame < 6000 do
      frame = frame + 1
      local t = top()
      local isAnim = t and t.beats ~= nil and t.sprites ~= nil
      if isAnim then
        sawAnim = true
        if shots and not hatchShots.crack and (t.beatIndex or 0) >= 30 then
          hatchShots.crack = true
          still("hatch-cracks")
        end
        if t.gleamingCard and not cardFrame then
          cardFrame = frame
          U.wait(5)
          if shots then still("hatch-card") end
        end
        if t.gleamingCard and frame - cardFrame > 30 and frame % 25 == 0 then U.tap(game, "a") end
      elseif sawAnim then
        -- came out of its EGG!, then No to the nickname.
        leftAt = leftAt or frame
        if shots and frame - leftAt == 40 then still("hatch-came-out") end
        if frame % 25 == 0 then U.tap(game, "b") end
        if frame - leftAt > 400 then break end
      elseif frame % 25 == 0 then
        U.tap(game, "a")
      end
      U.wait(1)
    end
    return sawAnim, cardFrame
  end

  before = drawn()
  local sawAnim, cardFrame = hatch(true)
  after = drawn()
  ok(sawAnim, "the hatching played")
  ok(save.party[2] and save.party[2].species == "TOGEPI" and not save.party[2].isEgg, "Togepi hatched")
  ok(after.hatch > before.hatch, "the stage was drawn (%d)", after.hatch - before.hatch)
  ok(cardFrame ~= nil and after.hatchCard > before.hatchCard, "the newborn's card")
  local hc = exports.lastHatch()
  ok(hc ~= nil and hc.name == "Togepi" and #hc.moves > 0, "Togepi's card with its moves (%d)", hc and #hc.moves or 0)
  if version == "crystal" then
    ok(hc ~= nil and hc.place ~= nil, "where it hatched: %s", tostring(hc and hc.place))
  end

  -- MOMENTS CRYSTAL: Crystal's screens.
  setMoments("crystal")
  before = drawn()
  evolve(mk("CHIKORITA", 16), "BAYLEEF", "a", false)
  hatch(false)
  after = drawn()
  ok(after.evolution == before.evolution and after.evolutionCard == before.evolutionCard,
    "MOMENTS CRYSTAL: Crystal's evolution")
  ok(after.hatch == before.hatch and after.hatchCard == before.hatchCard, "MOMENTS CRYSTAL: Crystal's hatching")
  setMoments("gleaming")
  finish()
end
