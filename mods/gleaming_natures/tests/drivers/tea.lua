-- Gleaming Natures PR 3 in the real game: the mint tea lady in Goldenrod's
-- Flower Shop, and Gleaming House's trainer's MINT TEA row when that mod is
-- installed.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_natures gleaming_house" \
--     tools/driver.sh mods/gleaming_natures/tests/drivers/tea.lua
--   VERSION=gold GOLD_ROM=<Gold ROM> DRIVER_MODS=gleaming_natures \
--     tools/driver.sh mods/gleaming_natures/tests/drivers/tea.lua
--
-- Checks: she stands between the back wall's flower boxes, once; a cup
-- (YES, the Pokemon, SPEED, JOLLY) changes the nature and the stats for
-- ¥500; the nature it already has is free; B on the stat menu charges
-- nothing; an Egg is refused.  With Gleaming House: the trainer lists MINT
-- TEA and brews the same cup in his words.  Shots in SHOT_DIR
-- (tea-<k>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[tea] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[tea] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.still(game, ("%s/tea-%d-%s.png"):format(out, shots, what))
  end

  U.wait(60)
  local x = game.mods and game.mods.exports and game.mods.exports.gleaming_natures
  if not ok(x and x.Tea and x.tea, "the mod is loaded with its tea") then return finish() end
  local Tea = x.Tea
  if not game.save then U.newGame(game) U.wait(60) end
  local world, data = game.world, game.data
  local function top() return game.stack:top() end
  local function topId() local t = top() return t and t.screenId and tostring(t.screenId) or nil end
  local function idle() return not world:scriptRunning() and top() == game.overworld end
  local function listed() return top() and top().labels ~= nil end
  local function labels() return top() and top().labels or {} end
  local function tapUntil(cond, n, btn)
    for _ = 1, n or 400 do
      if cond() then return true end
      U.tap(game, btn or "a")
      U.wait(6)
    end
    return cond()
  end
  -- A until `cond`; in the party menu the cursor goes to the top first.
  local function pickFirst(cond, n)
    for _ = 1, n or 120 do
      if cond() then return true end
      local id = topId()
      if id and id:find("Party") then
        for _ = 1, 6 do U.tap(game, "up") U.wait(4) end
      end
      U.tap(game, "a")
      U.wait(6)
    end
    return cond()
  end
  -- The stats' menu (YES / NO is a list too).
  local function stats() return listed() and labels()[1] == "ATTACK" end
  local function down(n) for _ = 1, n do U.tap(game, "down") U.wait(4) end end
  local function line(s)
    return ("%d/%d/%d/%d/%d"):format(s.attack, s.defense, s.speed, s.specialAttack, s.specialDefense)
  end

  -- The lady, at her place for the game running (VERSION).
  local place = Tea.placeFor(Tea.version())
  print("[tea] game: " .. Tea.version())
  local def = data.gen2Maps[place.map]
  local lady, count = nil, 0
  for _, o in ipairs(def.objects or {}) do
    if o.gleamingNatures == Tea.TAG then lady, count = o, count + 1 end
  end
  local home = place.x == 4 and place.y == 1
  ok(lady and lady.x == place.x and lady.y == place.y and home, "between the flower boxes (%s,%s)",
    tostring(lady and lady.x),
    tostring(lady and lady.y))
  ok(count == 1, "once (%d)", count)

  local eevee = Mon.new(data, "EEVEE", 30, {})
  Mon.stampOT(game.save, eevee)
  x.set(eevee, "Hardy")
  local egg = Mon.new(data, "TOGEPI", 5, {})
  egg.isEgg = true
  game.save.party = { eevee, egg }
  game.save.player.money = 3000
  local before = line(eevee.stats)

  local function talkTo(map, tx, ty)
    world:warpToMapId(map, tx, ty + 1, "up")
    U.wait(150)
    U.tap(game, "a") U.wait(40)
  end

  -- A cup: YES, the Eevee, SPEED, JOLLY.
  talkTo(place.map, lady.x, lady.y)
  shot("hello")
  ok(pickFirst(stats, 120), "YES, the party, then the stats (%s)", tostring(topId()))
  ok(labels()[3] == "SPEED", "five stats (%s)", table.concat(labels(), ","))
  down(2)
  shot("raise")
  U.tap(game, "a") U.wait(30)
  ok(tapUntil(function() return listed() and labels()[3] == "SERIOUS" end, 30), "Speed's five natures (%s)",
    table.concat(labels(), ","))
  down(3)
  shot("nature")
  U.tap(game, "a") U.wait(40)
  shot("served")
  tapUntil(idle, 200)
  ok(x.get(eevee) == "Jolly", "Eevee is Jolly (%s)", tostring(x.get(eevee)))
  ok(game.save.player.money == 2500, "for ¥500 (money %d)", game.save.player.money)
  local s = eevee.stats
  ok(line(s) ~= before, "its stats follow (%s -> %s)", before, line(s))
  shot("after")

  -- The same nature again: free.
  talkTo(place.map, lady.x, lady.y)
  pickFirst(stats, 120)
  down(2) U.tap(game, "a") U.wait(30)
  tapUntil(function() return listed() and labels()[3] == "SERIOUS" end, 30)
  down(3) U.tap(game, "a") U.wait(30)
  shot("same")
  tapUntil(idle, 200)
  ok(x.get(eevee) == "Jolly" and game.save.player.money == 2500, "the nature it has is free (%s, %d)",
    tostring(x.get(eevee)), game.save.player.money)

  -- B on the stats: nothing.
  talkTo(place.map, lady.x, lady.y)
  pickFirst(stats, 120)
  U.tap(game, "b") U.wait(30)
  tapUntil(idle, 200)
  ok(x.get(eevee) == "Jolly" and game.save.player.money == 2500, "B: nothing charged")

  -- The Egg: refused.
  game.save.party = { egg, eevee }
  talkTo(place.map, lady.x, lady.y)
  for _ = 1, 120 do
    if topId() and topId():find("Party") then break end
    U.tap(game, "a") U.wait(6)
  end
  for _ = 1, 6 do U.tap(game, "up") U.wait(4) end
  U.tap(game, "a") U.wait(30)
  shot("egg")
  tapUntil(idle, 200)
  ok(not listed() and game.save.player.money == 2500, "an Egg drinks no tea")
  game.save.party = { eevee, egg }

  -- Gleaming House's trainer.
  local house = game.mods.exports.gleaming_house
  if house and house.markUpgrade and house.Basement then
    house.setOwned(true)
    house.markUpgrade("trainer", true)
    local TR = house.Basement.PEOPLE.trainer
    talkTo(house.Basement.ID, TR.x, TR.y)
    ok(tapUntil(listed, 40), "the trainer's rows")
    local rows = table.concat(labels(), ",")
    ok(rows:find("MINT TEA", 1, true) ~= nil, "MINT TEA among them (%s)", rows)
    local at
    for i, l in ipairs(labels()) do if l == "MINT TEA" then at = i end end
    down((at or 1) - 1)
    shot("trainer-rows")
    U.tap(game, "a") U.wait(30)
    shot("trainer-hello")
    ok(pickFirst(stats, 120), "his cup: the stats")
    U.tap(game, "a") U.wait(30)
    tapUntil(function() return listed() and labels()[1] == "HARDY" end, 30)
    down(3) U.tap(game, "a") U.wait(30)
    shot("trainer-served")
    tapUntil(function() return listed() end, 200)
    tapUntil(idle, 200, "b")
    ok(x.get(eevee) == "Adamant", "Eevee is Adamant (%s)", tostring(x.get(eevee)))
    ok(game.save.player.money == 2000, "for ¥500 (money %d)", game.save.player.money)
  else
    print("[tea] Gleaming House not installed: its trainer not checked")
  end
  finish()
end
