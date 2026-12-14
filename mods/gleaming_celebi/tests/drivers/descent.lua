-- Gleaming Celebi, PR 2: Celebi comes down at the Ilex Forest shrine, in the
-- real game, from the player's own ROM.
--
--   mkdir -p mods/gleaming_celebi/baseroms
--   cp <Crystal 1.1 ROM> mods/gleaming_celebi/baseroms/crystal.gbc
--   CRYSTAL_ROM=<Crystal 1.1 ROM> CELEBI_IMPORT=1 tools/driver.sh mods/gleaming_celebi/tests/drivers/descent.lua
--
-- The copy is what the launcher's import on the mod's page leaves (baseroms/
-- is never committed); CELEBI_IMPORT=1 tells the run it is there.  Without
-- both, the run checks the mod's own drawing.
--
-- With the ball placed in the shrine (Crystal's own script):
--   * with the drawing: Celebi comes down for 320 frames, drawn over the map
--     (descent-1.png .. descent-4.png), in Crystal's spiral, and the battle
--     with Celebi, level 30, starts only after it;
--   * without it, the same with the mod's own drawing;
--   * with CELEBI EVENT off: straight to the battle, as gen1recomp has it.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local imported = os.getenv("CELEBI_IMPORT") == "1"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[celebi] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[celebi] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_celebi
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_celebi
  local show = exports.descent()
  local function setOption(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_celebi = loader.modOptions.gleaming_celebi or {}
    loader.modOptions.gleaming_celebi.celebi = value
  end

  local mon = Mon.new(data, "TYPHLOSION", 60)
  Mon.stampOT(save, mon)
  mon.hp = mon.maxHp
  save.party = { mon }
  save.inventory = save.inventory or {}

  local battles = {}
  local start = world.startBattle
  world.startBattle = function(self, opts, ...)
    battles[#battles + 1] = { opts = opts or {}, started = show.stats.started, finished = show.stats.finished,
      at = show.playing and show.playing.t }
    return start(self, opts, ...)
  end

  local ids = require("src.core.gen2.FlagIds").events(data.gen2Constants)
  local shrine
  for _, b in ipairs(data.gen2Maps.ILEX_FOREST.bgEvents or {}) do
    if b.kind == 1 then shrine = b end
  end
  if not ok(shrine ~= nil, "the Ilex Forest shrine") then return finish() end

  -- Place the ball: Crystal's script asks, takes it, steps the player down,
  -- runs the special and starts the battle.  Shots at the four moments of
  -- the mock (frames 20, 80, 170, 300) when `shots`.
  local function placeBall(shots)
    world.events:set(ids.EVENT_FOREST_IS_RESTLESS, true)
    save.inventory.GS_BALL = 1
    world:warpToMapId("ILEX_FOREST", shrine.x, shrine.y + 1, "up")
    U.wait(200)
    if world.player.facing ~= "up" then U.tap(game, "up") U.wait(20) end
    local before = #battles
    local seen, maxT = {}, 0
    local want = { 20, 80, 170, 300 }
    U.tap(game, "a")
    for _ = 1, 2400 do
      if #battles > before then break end
      local p = show.playing
      if p then
        maxT = math.max(maxT, p.t)
        for i, t in ipairs(want) do
          if shots and not seen[i] and p.t >= t then
            seen[i] = true
            U.shot(game, ("%s/descent-%d.png"):format(out, i))
          end
        end
        U.wait(1)
      else
        U.tap(game, "a")
        U.wait(4)
      end
    end
    return battles[#battles] ~= nil and #battles > before and battles[#battles] or nil, maxT
  end
  -- The battle screen's foe, then the battle won.
  local function leaveBattle(opts)
    local screen
    for _ = 1, 900 do
      local top = game.stack:top()
      if top and top.battle then screen = top break end
      U.wait(1)
    end
    if not screen then return nil, nil end
    local wild = opts and (opts.wild or opts.mon or opts.enemy)
    local bt = screen.battle
    local enemy = type(wild) == "table" and wild
      or (bt and (bt.enemyMon or (bt.enemy and (bt.enemy.mon or bt.enemy.active))))
    local species, level = enemy and enemy.species, enemy and enemy.level
    for f = 1, 2000 do
      if screen.phase == "menu" then break end
      if f % 40 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    -- Celebi's battle cannot be run from: FIGHT with the first move until
    -- it is over.
    for _ = 1, 3000 do
      local top = game.stack:top()
      if not (top and top.battle) then break end
      U.tap(game, "a")
      U.wait(6)
    end
    -- The shrine's script after the battle (Crystal's lines), to its end.
    for _ = 1, 120 do
      local idle = not (world.vm and world.vm:running()) and game.stack:top() == game.overworld
      if idle and not world:busy() then break end
      U.tap(game, "a")
      U.wait(12)
    end
    U.wait(30)
    if not species then
      local keys = {}
      for k, v in pairs(opts or {}) do keys[#keys + 1] = k .. "=" .. tostring(v) end
      print("[celebi] battle opts: " .. table.concat(keys, " "))
    end
    return species, level
  end

  -- ------------------------------------------------------------ the descent
  local started = show.stats.started
  local b, maxT = placeBall(true)
  ok(b ~= nil, "the shrine started a battle")
  ok(show.stats.started == started + 1, "Celebi came down once (%d)", show.stats.started - started)
  ok(b and b.finished == show.stats.finished and maxT >= 310, "the battle started after the 320 frames (%d)", maxT)
  ok(show.stats.drawn > 0, "Celebi was drawn over the map (%d frames)", show.stats.drawn)
  local want = imported and "rom" or "own"
  ok(exports.drawing() == want, "with %s drawing (%s)", imported and "Crystal's" or "the mod's own",
    tostring(exports.drawing()))
  local species, level = leaveBattle(b and b.opts)
  ok(tostring(species):upper():find("CELEBI") ~= nil and tonumber(level) == 30, "against Celebi, level 30 (%s %s)",
    tostring(species), tostring(level))

  -- ------------------------------------------------------------ option off
  setOption(false)
  started = show.stats.started
  b = placeBall(false)
  ok(b ~= nil and show.stats.started == started, "CELEBI EVENT off: straight to the battle")
  leaveBattle(b and b.opts)
  setOption(true)
  return finish()
end
