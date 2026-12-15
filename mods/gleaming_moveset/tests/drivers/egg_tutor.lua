-- The egg-move tutor in the real game (docs/dev/helpers-plan.md,
-- gleaming_moveset PR 2): Crystal from the player's own ROM, the mods
-- loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/egg_tutor.lua
--
-- Checks: the tutor stands by the PC of the Day-Care's house on Route 34,
-- in the tutors' sprite, on a floor cell; talked to, he names his price,
-- asks for a Pokemon and lists its line's egg moves (a Quilava gets
-- Cyndaquil's); B on the list goes back to the party; YES teaches the move
-- through Crystal's learning and takes ¥3,000; with MOVESETS CRYSTAL the
-- list is Crystal's.  Screenshots in SHOT_DIR.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[eggtutor] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[eggtutor] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.still(game, ("%s/eggtutor-%d-%s.png"):format(out, shots, what))
  end

  U.wait(60)
  local x = game.mods and game.mods.exports and game.mods.exports.gleaming_moveset
  if not ok(x and x.EggTutor and x.eggTutor, "the mod is loaded with its egg tutor") then return finish() end
  local EggTutor = x.EggTutor
  if not game.save then U.newGame(game) U.wait(60) end
  local world, data = game.world, game.data
  local function top() return game.stack:top() end
  local function idle() return not world:scriptRunning() and top() == game.overworld end
  local function listed() return top() and top().labels ~= nil end
  local function tapUntil(cond, n, btn)
    for _ = 1, n or 400 do
      if cond() then return true end
      U.tap(game, btn or "a")
      U.wait(6)
    end
    return cond()
  end
  local function knows(m, move)
    for _, mv in ipairs(m.moves or {}) do if mv.id == move then return true end end
    return false
  end

  -- The person.
  local def = data.gen2Maps[EggTutor.MAP]
  local tutor
  for _, o in ipairs(def.objects or {}) do if o.gleamingMoveset == EggTutor.TAG then tutor = o end end
  ok(tutor and tutor.x == 7 and tutor.y == 4, "by the PC (%s,%s)", tostring(tutor and tutor.x),
    tostring(tutor and tutor.y))
  ok(tutor and tutor.sprite == require("mods.gleaming_moveset.src.TutorSprite").NAME, "in the tutors' sprite")
  local count = 0
  for _, o in ipairs(def.objects or {}) do if o.gleamingMoveset == EggTutor.TAG then count = count + 1 end end
  ok(count == 1, "once (%d)", count)

  -- A Quilava: Cyndaquil's egg moves.
  local quilava = Mon.new(data, "QUILAVA", 20, {})
  Mon.stampOT(game.save, quilava)
  quilava.moves = { { id = "TACKLE", pp = 35, maxPp = 35 } }
  game.save.party = { quilava }
  game.save.player.money = 10000
  -- No badge: the power rule (Places.powerCap) leaves the strong ones out.
  local Places = require("mods.gleaming_moveset.src.Places")
  local cap = Places.powerCap(Places.johtoCount(Places.badges(game.save)))
  local all = EggTutor.movesFor(data, quilava)
  local moves = EggTutor.movesFor(data, quilava, cap)
  ok(#moves > 0 and #moves < #all, "Quilava's egg moves under %s power: %s (of %s)", tostring(cap),
    table.concat(moves, " "), table.concat(all, " "))

  world:warpToMapId(EggTutor.MAP, tutor.x, tutor.y + 1, "up")
  U.wait(200)
  shot("room")
  U.tap(game, "a") U.wait(40)
  shot("hello")
  -- The hello, the party, the list.
  local function toList()
    for _ = 1, 120 do
      if listed() then return true end
      local id = top() and top().screenId
      U.tap(game, "a")
      U.wait(8)
      if id and tostring(id):find("Party") then U.wait(10) end
    end
    return listed()
  end
  ok(toList(), "the party, then the move list")
  local labels = top() and top().labels or {}
  ok(#labels == #moves, "%d moves listed (%s)", #labels, table.concat(labels, ","))
  shot("list")
  -- B: back to the party, then the list again.
  U.tap(game, "b") U.wait(30)
  ok(not listed(), "B leaves the list")
  ok(toList(), "and the party brings it back")
  -- A on the first move, YES.
  U.tap(game, "a") U.wait(30)
  shot("confirm")
  tapUntil(function() return knows(quilava, moves[1]) end, 120)
  ok(knows(quilava, moves[1]), "Quilava learns %s", moves[1])
  tapUntil(idle, 200, "a")
  ok(idle(), "and the talk ends")
  ok(game.save.player.money == 7000, "for ¥3,000 (money %d)", game.save.player.money)
  shot("after")

  -- MOVESETS CRYSTAL: Crystal's egg list.
  local loader = game.mods
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_moveset = loader.modOptions.gleaming_moveset or {}
  loader.modOptions.gleaming_moveset.movesets = "CRYSTAL"
  loader.events:emit("mod.options_changed", { mod = "gleaming_moveset", key = "movesets", value = "CRYSTAL" })
  local crystal = EggTutor.movesFor(data, Mon.new(data, "QUILAVA", 20, {}))
  ok(table.concat(crystal, " ") ~= table.concat(moves, " "), "CRYSTAL: Crystal's list (%s)", table.concat(crystal, " "))
  loader.modOptions.gleaming_moveset.movesets = "GLEAMING"
  loader.events:emit("mod.options_changed", { mod = "gleaming_moveset", key = "movesets", value = "GLEAMING" })
  finish()
end
