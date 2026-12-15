-- The fossil scientist (docs/dev/wild-plan.md, PR 5) in the real game:
-- Crystal from the player's own ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_wild gleaming_rivals" \
--     tools/driver.sh mods/gleaming_wild/tests/drivers/fossils.lua
--
-- Checks: he stands in the Ruins of Alph research center (1, 2) facing
-- down; with no puzzle solved he hints and gives nothing; the first steps
-- outside the ruins ring KRIS (her number held) once; KABUTO's puzzle
-- solved: KABUTO to the party at the badges' level (2 badges: Lv 12,
-- Pokedex caught); with a full party OMANYTE goes to the head of the
-- current box; with the box full too he keeps AERODACTYL; once all three
-- are given he says so.  Shots in SHOT_DIR (fossils-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Boxes = require("src.core.gen2.Boxes")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[fossils] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[fossils] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(name) U.shot(game, out .. "/fossils-" .. name .. ".png") end

  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_wild
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s)", tostring(entry and entry.state))
  if not (game.save and game.world) then U.newGame(game) end
  U.wait(30)
  local world, save, data = game.world, game.save, game.data
  if not ok(world and world.map and save, "the Crystal world booted") then return finish() end

  local placed
  for _, o in ipairs(data.gen2Maps.RUINS_OF_ALPH_RESEARCH_CENTER.objects or {}) do
    if o.gleamingWild == "fossils" then placed = o end
  end
  ok(placed and placed.x == 1 and placed.y == 2 and placed.movement == 6,
    "he stands in the research center at (1, 2) facing down")

  local function mon(species, level)
    local m = Mon.new(data, species, level or 30)
    Mon.stampOT(save, m)
    return m
  end
  save.party = { mon("CYNDAQUIL") }
  save.player.badges, save.player.kantoBadges = {}, {}
  save.currentBox = 1
  save.boxes = save.boxes or {}
  save.boxes[1] = {}

  local function idle()
    for _ = 1, 900 do
      if (world.vm == nil or not world:busy()) and game.stack:top() == game.overworld then return true end
      U.wait(1)
    end
    return false
  end

  -- Talks to him; B through every line and NO to the nickname.
  local function talk(name)
    world:warpToMapId("RUINS_OF_ALPH_RESEARCH_CENTER", 1, 3, "up")
    U.wait(120)
    idle()
    for _ = 1, 5 do
      U.tap(game, "a")
      U.wait(30)
      if world:scriptRunning() or game.stack:top() ~= game.overworld then break end
    end
    U.wait(30)
    if name then shot(name .. "-1") end
    for n = 1, 40 do
      local top = game.stack:top()
      if (world.vm == nil or not world:busy()) and top == game.overworld then break end
      U.tap(game, "b")
      U.wait(25)
      if name and n == 2 then shot(name .. "-2") end
    end
    idle()
  end

  local function count(list, species)
    local n = 0
    for _, m in ipairs(list or {}) do if m.species == species then n = n + 1 end end
    return n
  end

  local FlagIds = require("src.core.gen2.FlagIds")
  local ids = FlagIds.events(data.gen2Constants)
  local function solve(name) world.events:set(ids["EVENT_SOLVED_" .. name .. "_PUZZLE"], true) end

  -- No puzzle solved.
  talk("hint")
  ok(#save.party == 1, "no puzzle solved: his hint, nothing given")

  -- The rumour: Kris rings on the first steps outside the ruins.
  local Phone = require("src.core.gen2.Phone")
  local rivals = loader.exports.gleaming_rivals
  local calls = {}
  local receive = world.receivePhoneCall
  world.receivePhoneCall = function(self, opts, ...)
    calls[#calls + 1] = opts
    return receive(self, opts, ...)
  end
  if rivals then Phone.addContact(save, rivals.Kris.PHONE_INDEX) end
  Phone.addContact(save, 4)
  world:warpToMapId("RUINS_OF_ALPH_RESEARCH_CENTER", 3, 6, "down")
  U.wait(90)
  U.hold(game, "down", 30)
  U.wait(60)
  for _ = 1, 6 do
    if #calls > 0 then break end
    U.hold(game, "left", 16)
    U.wait(20)
  end
  local expected = rivals and rivals.Kris.PHONE_INDEX or 4
  ok(#calls == 1 and calls[1].contact == expected, "outside the ruins: %s calls (%d calls, contact %s)",
    rivals and "KRIS" or "ELM", #calls, tostring(calls[1] and calls[1].contact))
  U.wait(80)
  shot("call")
  for _ = 1, 30 do
    if (world.vm == nil or not world:busy()) and game.stack:top() == game.overworld then break end
    U.tap(game, "b")
    U.wait(25)
  end
  idle()
  U.hold(game, "right", 16)
  U.wait(30)
  ok(#calls == 1, "and only once")
  world.receivePhoneCall = receive

  -- KABUTO's puzzle, two badges.
  save.player.badges.ZEPHYR, save.player.badges.HIVE = true, true
  solve("KABUTO")
  talk("kabuto")
  local k = save.party[2]
  ok(k and k.species == "KABUTO" and k.level == 12, "KABUTO to the party at Lv 12 (%s %s)",
    tostring(k and k.species), tostring(k and k.level))
  ok(save.pokedex and save.pokedex.caught and save.pokedex.caught.KABUTO, "KABUTO caught in the Pokedex")
  talk(nil)
  ok(count(save.party, "KABUTO") == 1, "one KABUTO only")

  -- Full party: OMANYTE to the box.
  solve("OMANYTE") solve("AERODACTYL")
  while #save.party < 6 do save.party[#save.party + 1] = mon("RATTATA") end
  talk("omanyte")
  local box = Boxes.box(save, 1)
  ok(#save.party == 6 and box[1] and box[1].species == "OMANYTE",
    "full party: OMANYTE at the head of box 1 (%s)", tostring(box[1] and box[1].species))

  -- Box full too.
  local keep = save.boxes[1]
  local full = {}
  for i = 1, Boxes.MONS_PER_BOX do full[i] = keep[1] end
  save.boxes[1] = full
  talk("noroom")
  ok(count(save.party, "AERODACTYL") == 0 and count(save.boxes[1], "AERODACTYL") == 0,
    "party and box full: AERODACTYL stays with him")
  save.boxes[1] = keep

  talk("aerodactyl")
  ok(count(save.boxes[1], "AERODACTYL") == 1, "then AERODACTYL to the box")
  talk("done")

  local function marks()
    local store = loader.modSave and loader.modSave.gleaming_wild or {}
    local n = 0
    for _, s in ipairs({ "KABUTO", "OMANYTE", "AERODACTYL" }) do
      if store["fossil_" .. s] == true then n = n + 1 end
    end
    return n
  end
  ok(marks() == 3, "the three marks are in the mod's save (%d)", marks())

  return finish()
end
