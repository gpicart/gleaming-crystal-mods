-- Gleaming Comforts' CASUAL in the real game, Crystal from the player's own
-- ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_comforts \
--     tools/driver.sh mods/gleaming_comforts/tests/drivers/casual.lua
--
-- Checks: the mod's OPTIONS page (START > MODS) ends with CASUAL, OFF;
-- Falkner beaten with CASUAL off pays Crystal's prize (the class's base x
-- the last Pokemon's level, four quarters), and with it on twice that, the
-- battle's own line saying the doubled sum; exports.price halves.
-- Screenshots in SHOT_DIR (casual-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")
local Prize = require("src.battle.gen2.Prize")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[casual] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[casual] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(name) ok(U.shot(game, out .. "/" .. name), "shot %s", name) end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_comforts
  local function setOption(key, value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end

  -- The OPTIONS page, scrolled to its last row.
  do
    local manager = Screens.push(game, "ManagerState")
    manager = manager or game.stack:top()
    manager:openOptions({ id = "gleaming_comforts" })
    U.wait(30)
    local rows = manager.optionRows or {}
    local last, labels = nil, {}
    for _, row in ipairs(rows) do
      if row.label == "CASUAL" then last = row end
      labels[#labels + 1] = tostring(row.label)
    end
    ok(last ~= nil and labels[#labels - 1] == "CASUAL", "CASUAL is the page's last row, before RESET DEFAULTS (%s)",
      table.concat(labels, ", "))
    ok(last and last.value and last.value() == "OFF",
      "and it reads OFF (%s)", tostring(last and last.value and last.value()))
    for i, row in ipairs(rows) do
      if row == last then manager.cursor = i end
    end
    U.tap(game, "up")
    U.wait(6)
    U.tap(game, "down")
    U.wait(20)
    shot("casual-1-options-off.png")
    U.tap(game, "right")
    U.wait(20)
    ok(exports.casual() == true and last.value() == "ON", "right turns it ON (%s)", tostring(last.value()))
    shot("casual-1-options-on.png")
    setOption("casual", false)
    game.stack:pop()
    U.wait(30)
  end

  -- Every prize the engine pays, as the battle asked for it (before the
  -- mod's doubling) and as it was paid.
  local paid = {}
  local shown = false
  local inner = Prize.award
  Prize.award = function(s, opts, ...)
    local r = inner(s, opts, ...)
    paid[#paid + 1] = { base = opts and opts.baseMoney, level = opts and opts.level, total = r and r.total }
    return r
  end
  -- The battle screen printing the prize line.
  local BattleState = require("src.ui.gen2.BattleState")
  local showPages = BattleState.showPages
  BattleState.showPages = function(self, text, ...)
    if tostring(text):find("for winning", 1, true) then shown = true end
    return showPages(self, text, ...)
  end
  local lines = {}
  local message = Prize.message
  Prize.message = function(...)
    local text = message(...)
    lines[#lines + 1] = tostring(text)
    return text
  end

  -- Next to Falkner, his battle won with the buttons: the real script, the
  -- real prize.  His flag is cleared before each fight.
  local function toFalkner()
    world:warpToMapId("VIOLET_GYM", 5, 3, "up")
    U.wait(200)
    world = game.world
    for _, npc in ipairs(world.npcs or {}) do
      local sprite = npc.def and tostring(npc.def.sprite or "")
      if sprite:find("FALKNER") then
        world:warpToMapId("VIOLET_GYM", npc.cellX, npc.cellY + 1, "up")
        U.wait(200)
        world = game.world
        return npc
      end
    end
    return nil
  end

  local function fight(tag)
    local lead = Mon.new(data, "TYPHLOSION", 70)
    Mon.stampOT(save, lead)
    save.party = { lead }
    save.player.money = 0
    for i, name in ipairs(data.gen2Constants.eventFlagOrder or {}) do
      if name == "EVENT_BEAT_FALKNER" then game.world.events:set(i - 1, false) end
    end
    ok(toFalkner() ~= nil, "next to Falkner (%s)", tag)
    local n = #paid
    local snapped = false
    shown = false
    U.tap(game, "a")
    for _ = 1, 900 do
      if shown and not snapped then
        U.wait(90)
        shot("casual-" .. tag .. ".png")
        snapped = true
      end
      if snapped and not game.world.battleActive and game.stack:top() == nil and U.frame() % 2 == 0 then
        U.wait(120)
        if not game.world.battleActive then break end
      end
      U.tap(game, "a")
      U.wait(12)
    end
    U.wait(60)
    local r = paid[n + 1]
    if r then r.money = save.player.money end
    return r
  end

  setOption("casual", false)
  local plain = fight("2-off")
  if ok(plain ~= nil, "CASUAL off: Falkner paid") then
    local want = (plain.base or 0) * (plain.level or 0) * 4
    ok(plain.total == want and plain.money == want, "CASUAL off: Crystal's prize, %d x %d x 4 = %d (%s, wallet %s)",
      plain.base or 0, plain.level or 0, want, tostring(plain.total), tostring(plain.money))
  end

  setOption("casual", true)
  local casual = fight("3-on")
  if ok(casual ~= nil, "CASUAL on: Falkner paid") then
    local want = (casual.base or 0) * (casual.level or 0) * 4 * 2
    ok(casual.total == want and casual.money == want, "CASUAL on: twice Crystal's, %d (%s, wallet %s)", want,
      tostring(casual.total), tostring(casual.money))
    ok(lines[#lines] and lines[#lines]:find(tostring(want), 1, true) ~= nil, "the battle's line says %d (%s)", want,
      tostring(lines[#lines]):gsub("\n", " "))
  end
  ok(exports.price(9800) == 4900 and exports.price(150) == 100, "exports.price halves (%s, %s)",
    tostring(exports.price(9800)), tostring(exports.price(150)))
  setOption("casual", false)
  ok(exports.price(9800) == 9800, "and OFF leaves it (%s)", tostring(exports.price(9800)))

  Prize.award, Prize.message, BattleState.showPages = inner, message, showPages
  finish()
end
