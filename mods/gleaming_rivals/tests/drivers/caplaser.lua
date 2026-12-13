-- Cap and Laser as trainers in the real game (docs/dev/cap-laser-plan.md,
-- pull request 1).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_rivals gleaming_moveset gleaming_evs" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/caplaser.lua
--
-- RIVAL=cap|laser and RIVAL_BATTLE=n pick the battle (default cap 6).
-- The classes CAP and LASER hold every story battle; every Pokemon, item
-- and Crystal-version move exists in the game; the portraits are Crystal's
-- Cooltrainer and Boarder pictures in Gleaming's colours.  The battle brings
-- Gleaming's set when Gleaming Moveset is installed (Crystal's stand-ins
-- without it), the nicknames and, with Gleaming EVs, the written spreads.
-- Shots in SHOT_DIR (caplaser-<n>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[caplaser] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[caplaser] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.shot(game, ("%s/caplaser-%d-%s.png"):format(out, shots, what))
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local ex = loader.exports.gleaming_rivals
    if not ok(ex and ex.CapLaserTrainer, "the mod is in") then return finish() end
    local data, world = game.data, game.world
    local Teams, Trainer = ex.CapLaserTeams, ex.CapLaserTrainer
    local moveset = loader.exports.gleaming_moveset ~= nil

    for classId, c in pairs(Trainer.CLASSES) do
      local cls = data.trainers.classes[classId]
      local count = #Teams.battles(c.key)
      ok(cls and cls.index == c.index and #cls.trainers == count, "%s: a class of %d battles (%s)", classId, count,
        cls and #cls.trainers or "none")
      local bad = {}
      for _, row in ipairs(cls and cls.trainers or {}) do
        for _, m in ipairs(row.party) do
          if not data.pokemon[m.species] then bad[#bad + 1] = row.id .. " " .. m.species end
          if m.item and not data.items[m.item] then bad[#bad + 1] = row.id .. " item " .. m.item end
          for _, mv in ipairs(m.moves or {}) do
            if not data.moves[mv] then bad[#bad + 1] = row.id .. " no move " .. mv end
          end
        end
      end
      ok(#bad == 0, "%s: every Pokemon, item and move exists (%s)", classId, table.concat(bad, "; "))
      local art = require("src.ui.gen2.BattleState").trainerArt(data, classId)
      local want = Trainer.PIC[classId]:lower()
      ok(type(art) == "string" and art:lower():find(want .. ".png", 1, true) ~= nil,
        "%s: Crystal's %s portrait (%s)", classId, want, tostring(art))
      local pal = data.gen2Palettes and data.gen2Palettes.trainers
      ok(pal and pal[classId] == Trainer.PALETTE[classId], "%s: Gleaming's colours", classId)
    end

    local Mon = require("src.battle.gen2.Mon")
    local lead = Mon.new(data, "TYPHLOSION", 70, { moves = { { id = "FLAMETHROWER", pp = 15, maxPp = 15 } } })
    Mon.stampOT(game.save, lead)
    game.save.party = { lead }

    local key = os.getenv("RIVAL") or "cap"
    local n = tonumber(os.getenv("RIVAL_BATTLE") or 6)
    local m = ex.rivalMember(key, n)
    if not ok(m ~= nil, "%s %d: a member", key, n) then return finish() end
    data.gen2Scripts["gleaming_rivals:test"] = {
      { op = "loadtrainer", class = m.class, member = m.member },
      { op = "startbattle" }, { op = "reloadmapafterbattle" }, { op = "end" },
    }
    for _ = 1, 300 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.wait(1)
    end
    world.vm:start("gleaming_rivals:test")
    local enemy
    for _ = 1, 600 do
      local top = game.stack:top()
      local b = top and (top.battle or top)
      enemy = b and (b.enemyParty or (b.enemy and b.enemy.party))
      if enemy then break end
      U.wait(1)
    end
    U.wait(240)
    shot(key .. n)
    local rows = Teams.party(key, n)
    ok(enemy and #enemy == #rows, "%s %d: %d Pokemon (%s)", key, n, #rows, enemy and #enemy or "none")
    local names = {}
    for i, mon in ipairs(enemy or {}) do
      local row = rows[i] or {}
      local want = moveset and row.gleamingMoves or row.moves
      local got = {}
      for _, mv in ipairs(mon.moves or {}) do got[#got + 1] = mv.id end
      ok(table.concat(got, " ") == table.concat(want or {}, " "), "%s %d #%d %s: %s set (%s)", key, n, i,
        tostring(mon.species), moveset and "Gleaming's" or "Crystal's", table.concat(got, " "))
      ok(mon.nickname == Teams.NICKNAMES[key][mon.species], "%s nicknamed %s", tostring(mon.species),
        tostring(mon.nickname))
      names[#names + 1] = ("%s=%s %d @%s"):format(tostring(mon.nickname), mon.species, mon.level, tostring(mon.item))
    end
    print("[caplaser] team: " .. table.concat(names, ", "))
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[caplaser] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
