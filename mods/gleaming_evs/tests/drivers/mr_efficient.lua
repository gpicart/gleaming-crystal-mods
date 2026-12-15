-- Gleaming EVs: Mr. Efficient in the real game (src/Efficient.lua).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_evs gleaming_ui gleaming_ivs gleaming_comforts" \
--     tools/driver.sh mods/gleaming_evs/tests/drivers/mr_efficient.lua
--
-- Checks: he is not there without CASUAL (gleaming_comforts); with CASUAL
-- and Whitney's badge he stands in Goldenrod's Pokemon Center (9, 3), red,
-- above the Hyper Trainer (gleaming_ivs, 9, 4), whose call names him (his
-- own call stays quiet); YES, a Pokemon, the editor (12 HP EVs
-- added), YES: the EVs are written and CASUAL's ¥200 taken; B in the editor costs
-- nothing.  Screenshots in SHOT_DIR: efficient-1-center.png,
-- efficient-2-hello.png, efficient-3-editor.png, efficient-4-done.png.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[efficient] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[efficient] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(name) U.still(game, ("%s/%s.png"):format(out, name)) end

  U.wait(60)
  if not game.save then U.newGame(game) U.wait(60) end
  local loader = game.mods
  local ex = loader and loader.exports and loader.exports.gleaming_evs
  local data, save, world = game.data, game.save, game.world
  if not ok(ex ~= nil and save ~= nil, "the mod and a save are there") then return finish() end

  local m = Mon.new(data, "TYPHLOSION", 46, {})
  Mon.stampOT(save, m)
  ex.set(m, { hp = 0, attack = 0, defense = 0, speed = 0, specialAttack = 0, specialDefense = 0 })
  m.hp = m.maxHp
  save.party = { m }
  save.player.money = 2000

  local NPC = { x = 9, y = 3 }
  if not ok(loader.mods.gleaming_comforts ~= nil, "gleaming_comforts is there") then return finish() end
  loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
  local opts = loader.modOptions.gleaming_comforts
  save.player.badges = { PLAINBADGE = true }
  local man, hyper
  local function enter()
    world:warpToMapId("GOLDENROD_POKECENTER_1F", NPC.x - 1, NPC.y, "right")
    U.wait(60)
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.tap(game, "b")
      U.wait(2)
    end
    U.wait(240)
    man, hyper = nil, nil
    for _, n in ipairs(world.npcs or {}) do
      if n.def and n.def.gleamingEvs == "mr_efficient" then man = n end
      if n.def and n.def.gleamingIvs == "hyper_trainer" then hyper = n end
    end
  end
  opts.casual = false
  enter()
  ok(man == nil, "without CASUAL he is not there")
  opts.casual = true
  enter()
  ok(man ~= nil and man.cellX == NPC.x and man.cellY == NPC.y, "Mr. Efficient stands at (9, 3)")
  ok(man ~= nil and man.def.palette == 12, "in red (palette %s)", tostring(man and man.def.palette))
  if loader.exports.gleaming_ivs then
    local _, why = ex.ringEfficientCall()
    ok(why == "gleaming_ivs calls", "his own call stays quiet beside Gleaming IVs (%s)", tostring(why))
  end
  if loader.exports.gleaming_ivs then
    ok(hyper ~= nil and hyper.cellX == 9 and hyper.cellY == 4, "the Hyper Trainer under him at (9, 4)")
  end
  shot("efficient-1-center")

  local function isParty(top) return top and top.party and top.prompt ~= nil end
  local function isEditor(top) return top and top.screenId == "GleamingEvsEffort" end
  local function ended()
    for _ = 1, 600 do
      U.wait(3)
      if not game.stack:top() and world:acceptsMenuInput() then return true end
      U.tap(game, "a")
    end
    return false
  end
  -- Taps A through text until `want(top)`.
  local function until_(want, limit)
    for _ = 1, limit or 400 do
      U.wait(3)
      local top = game.stack:top()
      if want(top) then U.wait(20) return top end
      if not (isParty(top) or isEditor(top)) then U.tap(game, "a") end
    end
    return nil
  end
  local function talk()
    world.player.facing = "right"
    U.wait(4)
    U.tap(game, "a")
  end

  -- 1. ¥500: 12 HP EVs.
  talk()
  U.wait(200)
  shot("efficient-2-hello")
  ok(until_(isParty) ~= nil, "YES, then the party menu")
  U.tap(game, "a")
  local editor = until_(isEditor, 100)
  if not ok(editor ~= nil, "the EV editor opens") then return finish() end
  for _ = 1, 3 do editor:press("right") end
  editor:press("down")
  for _ = 1, 63 do editor:press("right") end
  U.wait(20)
  shot("efficient-3-editor")
  editor:press("a")
  ok(ended(), "the talk ends")
  local evs = ex.get(m)
  ok(evs.hp == 12 and evs.attack == 252, "HP 12 and Attack 252 written (%d, %d)", evs.hp, evs.attack)
  ok(save.player.money == 1800, "CASUAL's price taken: 200 of 500 (money %d)", save.player.money)
  ok(ex.mrEfficient() == "set", "the talk says set (%s)", tostring(ex.mrEfficient()))
  U.wait(30)
  shot("efficient-4-done")

  -- 2. B in the editor: nothing changed, no charge.
  talk()
  until_(isParty)
  U.tap(game, "a")
  editor = until_(isEditor, 100)
  if editor then editor:press("right") editor:press("b") end
  ended()
  ok(save.player.money == 1800 and ex.mrEfficient() == "same", "B in the editor: no charge (%d, %s)",
    save.player.money, tostring(ex.mrEfficient()))
  finish()
end
