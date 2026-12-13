-- Gleaming Rivals PR 2 in the real game: Kris as a trainer.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_rivals gleaming_scaling gleaming_difficulty gleaming_abilities gleaming_evs gleaming_ai" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/trainer.lua
--
-- RIVAL_MEETING=n picks the battle (default 1: meeting 1 with LEVEL
-- SCALING ALL and DIFFICULTY ULTRA; any other: that meeting on HARD);
-- NB_GENDER=female plays as the girl (Kris is then Chris).
-- The classes KRIS and CHRIS hold every meeting's three teams (NORMAL and
-- HARD), every HARD move is one Crystal lets that Pokemon have (Gleaming
-- Difficulty's Legal) and every item exists; the portrait is Crystal's own
-- picture of that protagonist.  With the player's Cyndaquil, meeting 1 is
-- Kris's Chikorita at level 5, untouched by LEVEL SCALING ALL and
-- DIFFICULTY ULTRA, nicknamed SPROUT.  Meeting n on HARD brings the HARD
-- team, nicknamed, Azumarill with HUGE POWER.  Shots in SHOT_DIR
-- (trainer-<n>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local root = os.getenv("GLEAMING_MODS_ROOT") or "."
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[trainer] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[trainer] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.shot(game, ("%s/trainer-%d-%s.png"):format(out, shots, what))
  end

  local run = function()
    local wantGender = os.getenv("NB_GENDER")
    if wantGender then game.save.player = game.save.player or {} game.save.player.gender = wantGender end
    local loader = game.mods
    loader.modOptions = loader.modOptions or {}
    local n = tonumber(os.getenv("RIVAL_MEETING") or 1)
    if n == 1 then
      loader.modOptions.gleaming_scaling = { levelScaling = "all", scaleFrom = "party" }
      loader.modOptions.gleaming_difficulty = { difficulty = "ultra" }
    else
      loader.modOptions.gleaming_scaling = { levelScaling = "off" }
      loader.modOptions.gleaming_difficulty = { difficulty = "hard" }
    end
    U.wait(60)
    local ex = loader.exports.gleaming_rivals
    if not ok(ex and ex.KrisTrainer, "the mod is in") then return finish() end
    local data, world = game.data, game.world
    local KrisTeams, KrisTrainer = ex.KrisTeams, ex.KrisTrainer

    -- The rosters.
    local Legal = dofile(root .. "/mods/gleaming_difficulty/src/Legal.lua")
    for classId, c in pairs(KrisTrainer.CLASSES) do
      local cls = data.trainers.classes[classId]
      ok(cls and cls.index == c.index and #cls.trainers == 45, "%s: a class of 45 teams (%s)", classId,
        cls and #cls.trainers or "none")
      local bad = {}
      for _, row in ipairs(cls and cls.trainers or {}) do
        for _, m in ipairs(row.party) do
          if not data.pokemon[m.species] then bad[#bad + 1] = row.id .. " " .. m.species end
          if m.item and not data.items[m.item] then bad[#bad + 1] = row.id .. " item " .. m.item end
          for _, mv in ipairs(m.moves or {}) do
            if not data.moves[mv] then
              bad[#bad + 1] = row.id .. " no move " .. mv
            elseif not Legal.how(data.pokemon, m.species, m.level, mv) then
              bad[#bad + 1] = ("%s %s %d %s"):format(row.id, m.species, m.level, mv)
            end
          end
        end
      end
      ok(#bad == 0, "%s: every Pokemon, item and move is Crystal's and legal (%s)", classId,
        table.concat(bad, "; "))
      local art = require("src.ui.gen2.BattleState").trainerArt(data, classId)
      ok(type(art) == "string" and art:lower():find(classId:lower() .. ".png", 1, true) ~= nil,
        "%s: Crystal's own portrait (%s)", classId, tostring(art))
      local pal = data.gen2Palettes and data.gen2Palettes.trainers
      local row = ({ KRIS = "FALKNER", CHRIS = "PLAYER" })[classId]
      ok(pal and pal[classId] ~= nil and pal[classId] == pal[row],
        "%s: portrait painted with Crystal's %s colours", classId, row)
    end

    -- The player got Cyndaquil, raised to 40: LEVEL SCALING would follow it.
    local Mon = require("src.battle.gen2.Mon")
    local lead = Mon.new(data, "TYPHLOSION", 40, { moves = { { id = "FLAMETHROWER", pp = 15, maxPp = 15 } } })
    Mon.stampOT(game.save, lead)
    game.save.party = { lead }
    local ids = require("src.core.gen2.FlagIds").events(data.gen2Constants)
    world.events:set(ids.EVENT_GOT_CYNDAQUIL_FROM_ELM, true)
    local who = KrisTrainer.classFor(game.save.player and game.save.player.gender)

    local function battle(meeting, name)
      local m = ex.member(meeting)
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
      shot(name)
      return m, enemy
    end

    if n == 1 then
      local m1, e1 = battle(1, "meeting-1")
      ok(m1.id == who .. "1_CHIKORITA", "meeting 1: Kris took Chikorita (%s)", m1.id)
      ok(e1 and #e1 == 1 and e1[1].species == "CHIKORITA" and e1[1].level == 5,
        "meeting 1: Chikorita at 5 with SCALING ALL and ULTRA (%s %s)", e1 and e1[1] and e1[1].species,
        e1 and e1[1] and tostring(e1[1].level))
      ok(e1 and e1[1].nickname == "SPROUT", "meeting 1: nicknamed SPROUT (%s)", e1 and tostring(e1[1].nickname))
      local evs = 0
      for _, v in pairs(e1 and e1[1].statExp or {}) do evs = evs + (tonumber(v) or 0) end
      ok(evs == 0, "meeting 1: no EVs (%d)", evs)
      return finish()
    end
    local mn, en = battle(n, "meeting-" .. n)
    ok(mn.id == ("%s%d_CHIKORITA_HARD"):format(who, n), "meeting %d on HARD: the HARD team (%s)", n, mn.id)
    local want = KrisTeams.party(n, "CHIKORITA", true)
    ok(en and #en == #want, "meeting %d: %d Pokemon (%s)", n, #want, en and #en or "none")
    local names, abil = {}, nil
    local ab = loader.exports.gleaming_abilities
    for i, mon in ipairs(en or {}) do
      names[#names + 1] = tostring(mon.nickname) .. "=" .. tostring(mon.species) .. " " .. tostring(mon.level)
      ok(mon.nickname == KrisTeams.NICKNAMES[mon.species], "meeting %d: %s nicknamed %s", n, mon.species,
        tostring(mon.nickname))
      ok(want[i] and mon.species == want[i].species, "meeting %d: #%d is %s", n, i, want[i] and want[i].species)
      if mon.species == "AZUMARILL" and ab and ab.of then abil = ab.of(mon) end
    end
    print("[trainer] team: " .. table.concat(names, ", "))
    if ab and n >= 5 then ok(abil == "HUGE_POWER", "meeting %d: Azumarill's HUGE POWER (%s)", n, tostring(abil)) end
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[trainer] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
