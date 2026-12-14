-- Gleaming Rivals: Cap's and Laser's battles on the way
-- (docs/dev/cap-laser-plan.md, pull request 2; src/Encounters.lua).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_rivals" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/encounter.lua
--
-- RIVAL=cap|laser and RIVAL_BATTLE=n pick the battle (default cap 1);
-- RIVAL_CELL=k its k-th trigger cell (default the first with a free cell
-- beside it); RIVAL_ALSO=1 its second place (Laser's Route 26).
-- The save is put where the battle is the active one (the battles before
-- it won, its `when` holding) with a strong party; the player steps off
-- the trigger cell and back on: he walks up next to the player, battles
-- with battle n's team, says his line and leaves; the battle is won and
-- the cells are quiet.
--
-- RIVAL_LATE=1: the battle's `lapse` holds too (it was walked past), and
-- the player walks on Cherrygrove City: a few steps in he comes in from
-- off screen, says his late line and battles with his team raised to the
-- player's highest level.
-- Shots in SHOT_DIR (encounter-<key><n>-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[encounter] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[encounter] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local key = os.getenv("RIVAL") or "cap"
  local n = tonumber(os.getenv("RIVAL_BATTLE") or "1") or 1
  local late = os.getenv("RIVAL_LATE") == "1"
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.shot(game, ("%s/encounter-%s%d-%d-%s.png"):format(out, key, n, shots, what))
  end
  local DELTA = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
  local OPP = { up = "down", down = "up", left = "right", right = "left" }

  local run = function()
    U.wait(60)
    local ex = game.mods.exports.gleaming_rivals
    if not ok(ex and ex.Encounters, "the encounters are in") then return finish() end
    local E = ex.Encounters
    local rival = E.byKey(key)
    local b = rival and rival.battles[n]
    if not ok(b ~= nil, "%s has a battle %d", key, n) then return finish() end
    local world, save, data = game.world, game.save, game.data
    local events = world.events
    local ids = require("src.core.gen2.FlagIds").events(data.gen2Constants)
    save.player.badges = save.player.badges or {}
    local function apply(cond)
      if cond and cond.event then
        ok(ids[cond.event] ~= nil, "%s is one of Crystal's events", cond.event)
        events:set(ids[cond.event], true)
      end
      if cond and cond.badge then save.player.badges[cond.badge] = true end
    end
    events:set(ids.EVENT_GOT_A_POKEMON_FROM_ELM, true)
    for m = 1, n - 1 do
      apply(rival.battles[m].when)
      events:set(E.wonFlag(key, m), true)
    end
    apply(b.when)
    if late then apply(b.lapse) end
    local env = ex.rivalEnv()
    if late then
      ok(E.owed(rival, env) == n, "battle %d is owed", n)
    else
      ok(E.active(rival, n, env), "battle %d is the active one", n)
    end

    -- One strong Pokemon (no switch question after each faint); for a catch-up, its highest level is what his team
    -- is raised to.
    local Mon = require("src.battle.gen2.Mon")
    local level = late and 45 or 100
    local function make(species, lv, moves)
      local list = {}
      for i, id in ipairs(moves) do list[i] = { id = id, pp = 40, maxPp = 40 } end
      local m = Mon.new(data, species, lv, { moves = list })
      Mon.stampOT(save, m)
      return m
    end
    save.party = {
      make("MEWTWO", level, { "ICE_BEAM", "PSYCHIC_M", "THUNDERBOLT", "FLAMETHROWER" }),
    }
    local before = 0
    for _, row in ipairs(ex.CapLaserTeams.party(key, n)) do before = math.max(before, row.level) end

    local function rivalNpc()
      for _, npc in ipairs(world.npcs or {}) do
        local tag = npc.def and npc.def.gleamingRivals
        if tag and (tag:find(":" .. key .. ":" .. n .. ":", 1, true) or tag == E.TAG .. ":late") then return npc end
      end
      return nil
    end

    if late then
      world:warpToMapId("CHERRYGROVE_CITY", 17, 9, "left")
      U.wait(60)
      ok(E.state.late and E.state.late.key == key and E.state.late.n == n, "his catch-up waits on Cherrygrove")
      for _ = 1, 6 do
        if world:scriptRunning() then break end
        U.hold(game, "left", 12)
        U.wait(10)
      end
    else
      local p = b
      if os.getenv("RIVAL_ALSO") == "1" and b.also then p = b.also end
      local trig = {}
      for _, t in ipairs(p.triggers) do trig[t[1] .. "," .. t[2]] = true end
      world:warpToMapId(p.map, p.triggers[1][1], p.triggers[1][2], "down")
      U.wait(60)
      -- A trigger cell with a free cell beside it that is no trigger.
      local function freeAway(cell)
        for _, dir in ipairs({ "left", "right", "up", "down" }) do
          local d = DELTA[dir]
          local x, y = cell[1] + d[1], cell[2] + d[2]
          if world.map:isWalkableCell(x, y) and not trig[x .. "," .. y] then
            local busy = false
            for _, npc in ipairs(world.npcs or {}) do if npc.cellX == x and npc.cellY == y then busy = true end end
            if not busy then return dir end
          end
        end
        return nil
      end
      local want = tonumber(os.getenv("RIVAL_CELL") or "")
      local cell, away
      for i, t in ipairs(p.triggers) do
        if (not want or want == i) and not cell then
          local dir = freeAway(t)
          if dir then cell, away = t, dir end
        end
      end
      cell = cell or p.triggers[1]
      world:warpToMapId(p.map, cell[1], cell[2], "down")
      U.wait(60)
      ok(rivalNpc() ~= nil or p.hidden, "he stands at his place")
      if p.hidden then ok(rivalNpc() == nil or rivalNpc().hidden, "out of sight") end
      shot("waits")
      if not ok(away ~= nil, "a free cell beside the trigger") then return finish() end
      U.hold(game, away, 12)
      U.wait(20)
      ok(not world:scriptRunning(), "off the trigger: nothing")
      U.hold(game, OPP[away], 12)
      U.wait(10)
    end
    ok(world:scriptRunning(), "the scene starts")

    local Music = require("src.core.Music")
    local heard = {}
    local function listen(stage)
      local song = Music.current()
      if song and heard[#heard] ~= song then
        heard[#heard + 1] = song
        print(("[encounter] music (%s): %s"):format(stage, song))
      end
    end
    local mapSong = Music.current()
    print("[encounter] map song: " .. tostring(mapSong))
    local walked, inBattle, foe = false, false, nil
    local walkUpSong, battleSong, afterSong
    for _ = 1, 4000 do
      listen(inBattle and "battle" or "scene")
      local top0 = game.stack:top()
      if inBattle and not (top0 and top0.battle) and top0 == game.overworld and world:scriptRunning()
          and afterSong ~= ex.CapLaserTrainer.encounterSong(key) then
        -- reloadmapafterbattle gives the map its song a moment first.
        afterSong = Music.current()
      end
      local top = game.stack:top()
      local battle = top and top.battle
      if battle and not inBattle then
        inBattle = true
        U.wait(120)
        battleSong = Music.current()
        shot("battle")
        foe = battle.enemyParty
      end
      local r = rivalNpc()
      if not walked and not inBattle and r and not r.moving and world:scriptRunning() and not r.hidden
          and math.abs(r.cellX - world.player.cellX) + math.abs(r.cellY - world.player.cellY) == 1 then
        walked = true
        walkUpSong = Music.current()
        U.wait(60)
        shot("walks-up")
      end
      U.tap(game, "a")
      U.wait(6)
      if events:get(E.wonFlag(key, n)) and not world:scriptRunning()
          and game.stack:top() == game.overworld then break end
    end
    ok(walked, "he walked up next to the player")
    if not late then
      ok(walkUpSong == ex.CapLaserTrainer.encounterSong(key), "his encounter song plays as he walks up (%s, %s)",
        tostring(ex.CapLaserTrainer.encounterSong(key)), tostring(walkUpSong))
    end
    local wantBattle = ex.CapLaserTrainer.battleMusic(key, n)
    if not late then
      ok(afterSong == ex.CapLaserTrainer.encounterSong(key), "his song plays again for his words after (%s)",
        tostring(afterSong))
    end
    ok(battleSong == wantBattle, "his battle song plays in the battle (%s, %s)",
      tostring(wantBattle), tostring(battleSong))
    ok(inBattle, "they battled")
    local team = ex.CapLaserTeams.party(key, n)
    if foe then
      ok(#foe == #team, "his team has %d (%d)", #team, #foe)
      local top = 0
      for _, mon in ipairs(foe) do top = math.max(top, mon.level or 0) end
      local names = {}
      for i, mon in ipairs(foe) do
        names[i] = (mon.nickname or "?") .. "=" .. tostring(mon.species) .. ":" .. mon.level
      end
      print("[encounter] team: " .. table.concat(names, ", "))
      if late then
        local want = math.max(level, before)
        ok(top == want, "raised: his highest is %d, the player's %d, never lowered (%d)", want, level, top)
      end
    end
    local won = events:get(E.wonFlag(key, n))
    if late and not won and not b.canLose then
      -- A catch-up lost at a low level: whited out, still owed.
      ok(E.owed(rival, ex.rivalEnv()) == n, "lost: whited out, and still owed")
    else
      ok(won, "battle %d is won", n)
    end
    local r = rivalNpc()
    ok(r == nil or r.hidden, "he left")
    ok(not E.active(rival, n, ex.rivalEnv()), "not active any more")
    ok(E.state.scene == nil, "the scene is over")
    shot("after")
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[encounter] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
