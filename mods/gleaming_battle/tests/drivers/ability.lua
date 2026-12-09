-- Gleaming Battle with Gleaming Abilities (docs/dev/abilities-plan.md, pull
-- request 10) in the real game.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_battle gleaming_abilities" \
--     tools/driver.sh mods/gleaming_battle/tests/drivers/ability.lua [<voxel mod folder>]
--
-- A wild Snubbull (Intimidate) against a Gyarados (Intimidate), on the flat
-- screen and, with the voxel mod, in 3D: each ability's line brings its
-- tab on that Pokemon's card, the tab is gone at the menu; START's INFO
-- writes both abilities (the foe's shown).  A Pokemon whose ability has not
-- shown reads "Ability ?" on INFO.  ABILITIES OFF: no tab, no ability on
-- INFO.  Shots in SHOT_DIR (ability-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[ability] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[ability] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader.exports.gleaming_battle
  local ab = loader.exports.gleaming_abilities
  if not ok(exports and ab, "gleaming_battle and gleaming_abilities loaded") then return finish() end
  ok(exports.abilities == true, "the tab and INFO's line are in place")
  local data, save, world = game.data, game.save, game.world
  local Pipelines = require("src.render.Pipelines")
  local voxel = loader.mods.gmarcs_gen2_voxel_mod
  local has3d = voxel ~= nil and voxel.state == "loaded"
  local function setAbilities(v)
    loader.modOptions.gleaming_abilities = loader.modOptions.gleaming_abilities or {}
    loader.modOptions.gleaming_abilities.abilities = v
  end
  local function mk(sp, lv, slot)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    m.abilitySlot = slot
    return m
  end
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local n = 0
  local function shot(name)
    n = n + 1
    U.shot(game, ("%s/ability-%d-%s.png"):format(out, n, name))
  end
  local function screenUp()
    for _ = 1, 900 do
      local top = game.stack:top()
      if top and top.battle then return top end
      U.wait(1)
    end
  end
  local function leave(screen)
    screen.battle.enemy.hp = 0
    for _ = 1, 1500 do
      local inside = false
      for _, st in ipairs(game.stack.states or {}) do if st == screen then inside = true end end
      if not inside then return end
      U.tap(game, "a")
      U.wait(2)
    end
  end

  -- One battle: Gyarados against a Snubbull of `foeSlot`; answers the tabs
  -- seen ({ player = n, enemy = n } frames) and the screen at the menu.
  local function fight(label, foeSlot, wantShots)
    save.party = { mk("GYARADOS", 30, 1) }
    local wild = Mon.new(data, "SNUBBULL", 20, { wild = true })
    wild.abilitySlot = foeSlot
    ok(world:startBattle({ wild = wild }), "%s: a wild battle starts", label)
    local screen = screenUp()
    if not ok(screen ~= nil, "%s: the battle screen is up", label) then return nil end
    local seen, shotFor = { player = 0, enemy = 0 }, {}
    local before = exports.tabDrawn()
    for f = 1, 2500 do
      if screen.phase == "menu" then break end
      local t = rawget(screen, "gleamingAbilityTab")
      if t then
        seen[t.side] = seen[t.side] + 1
        if wantShots and not shotFor[t.side] and seen[t.side] > 30 then
          shotFor[t.side] = true
          shot(label .. "-tab-" .. t.side)
        end
      end
      if f % 40 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    seen.drawn = exports.tabDrawn() - before
    ok(screen.phase == "menu", "%s: reached the battle menu", label)
    U.wait(20)
    return screen, seen
  end

  local function infoOf(screen)
    return exports.infoModel(screen)
  end

  local function round(label, mode)
    if has3d then Pipelines.setLevel("voxel", mode == "3d" and 1 or 0) end
    U.wait(30)
    setAbilities(true)
    local screen, seen = fight(label, 1, true)
    if not screen then return end
    ok(seen.player > 0 and seen.enemy > 0, "%s: a tab for each Intimidate (%d/%d frames)", label, seen.player,
      seen.enemy)
    ok(seen.drawn > 0, "%s: the tab was drawn (%d)", label, seen.drawn)
    ok(rawget(screen, "gleamingAbilityTab") == nil or screen.phase == "menu", "%s: no tab at the menu", label)
    -- INFO on START.
    U.tap(game, "start")
    U.wait(30)
    local model = infoOf(screen)
    ok(model.sides.player.ability == "Intimidate", "%s: INFO, the player's ability (%s)", label,
      tostring(model.sides.player.ability))
    ok(model.sides.enemy.ability == "Intimidate", "%s: INFO, the foe's, shown (%s)", label,
      tostring(model.sides.enemy.ability))
    shot(label .. "-info")
    U.tap(game, "b")
    U.wait(20)
    leave(screen)
    U.wait(60)

    -- A foe whose ability says nothing on entry (Snubbull's Run Away).
    local s2 = fight(label .. "-quiet", 2, false)
    if s2 then
      U.tap(game, "start")
      U.wait(30)
      local m2 = infoOf(s2)
      ok(m2.sides.enemy.ability == "Ability ?", "%s: INFO, a foe's ability not shown yet (%s)", label,
        tostring(m2.sides.enemy.ability))
      shot(label .. "-info-unknown")
      U.tap(game, "b")
      U.wait(20)
      leave(s2)
      U.wait(60)
    end

    -- ABILITIES OFF.
    setAbilities(false)
    local s3, seen3 = fight(label .. "-off", 1, false)
    if s3 then
      ok(seen3.player == 0 and seen3.enemy == 0, "%s: OFF, no tab", label)
      U.tap(game, "start")
      U.wait(30)
      ok(infoOf(s3).sides.player.ability == nil, "%s: OFF, no ability on INFO", label)
      U.tap(game, "b")
      U.wait(20)
      leave(s3)
      U.wait(60)
    end
    setAbilities(true)
  end

  round("flat", "flat")
  if has3d then round("3d", "3d") else print("[ability] no voxel mod: the 3D round is skipped") end
  finish()
end
