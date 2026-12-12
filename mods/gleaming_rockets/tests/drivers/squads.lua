-- Gleaming Rockets PR 2 in the real game: Crystal from the player's own
-- ROM, with gleaming_debug installed beside the mod (and, if wanted, the
-- other Gleaming mods: DRIVER_MODS="gleaming_debug gleaming_rockets
-- gleaming_abilities gleaming_evs gleaming_ai gleaming_difficulty").
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_rockets" \
--     tools/driver.sh mods/gleaming_rockets/tests/drivers/squads.lua
--
-- Checks, for each Johto place with posts: every post stands on free floor
-- and sees along free floor where no other object stands; from the
-- place's entrances nobody reaches the executive without walking into a
-- grunt or a grunt's sight; the squad is on the map when the heist is
-- there (three grunts and the waiting executive) and gone when it is not;
-- Team Rocket's song is the map's.  Then in the Slowpoke Well, real
-- battles: each grunt sees the player, fights with the mod's team, says
-- its parting line and is gone; the third brings the executive out; the
-- executive fights, gives the prize and the heist is over, the well's own
-- song back.  Screenshots in SHOT_DIR (rockets-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local WorldAPI = require("src.world.gen2.WorldAPI")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[squads] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[squads] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(name) U.shot(game, out .. "/rockets-" .. name .. ".png") end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_rockets
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local ex = loader.exports.gleaming_rockets
  local Posts, Install = require("mods.gleaming_rockets.src.Posts"), ex.Install
  local api = WorldAPI.new(game, "gleaming_rockets_driver")
  local data, save = game.data, game.save
  local ids = {}
  for i, name in ipairs(data.gen2Constants.eventFlagOrder) do ids[name] = i - 1 end
  local function world() return game.world end
  world().events:set(ids.EVENT_CLEARED_RADIO_TOWER, true)
  world().events:set(ids.EVENT_CLEARED_SLOWPOKE_WELL, true)
  world().events:set(ids.EVENT_CLEARED_ROCKET_HIDEOUT, true)
  -- Crystal's own Rockets in these places are gone once the story clears
  -- them (each by its own flag): hide them as a cleared save has them.
  local ROCKET_SPRITES = { SPRITE_ROCKET = true, SPRITE_ROCKET_GIRL = true, SPRITE_PROTON = true,
    SPRITE_PETREL = true, SPRITE_ARIANA = true, SPRITE_ARCHER = true }
  for _, placeId in ipairs({ "slowpoke_well", "underground", "hideout", "union_cave" }) do
    for _, post in ipairs(Posts.of(placeId).posts) do
      for _, o in pairs(data.gen2Maps[post.map].objects or {}) do
        if type(o) == "table" and not o[Install.TAG] and ROCKET_SPRITES[o.sprite]
          and o.eventFlag and o.eventFlag ~= 0xFFFF then
          world().events:set(o.eventFlag, true)
        end
      end
    end
  end
  save.party = { Mon.new(data, "MEWTWO", 70) }
  Mon.stampOT(save, save.party[1])
  -- Mewtwo 70's own first move is PSYCH_UP: the A taps must hit something,
  -- and Swift would miss the Ghosts and Psychic the Dark ones.
  save.party[1].moves = { { id = "THUNDERBOLT", pp = 15, maxPp = 15 } }
  -- SET style: no "change POKEMON?" question for the A taps to answer YES.
  save.options = save.options or {}
  save.options.battleStyle = "set"
  save.player.badges = { ZEPHYR = true, HIVE = true, PLAIN = true, FOG = true, STORM = true, MINERAL = true,
    GLACIER = true }

  local function warp(mapId, x, y, facing)
    local done, err = api:warpTo(mapId, x, y, facing)
    U.wait(40)
    return done, err
  end
  local seenTeam
  local function settle()
    -- The after-battle script starts a few frames after the battle closes,
    -- so the overworld must stay idle for a while before we call it done.
    local quiet = 0
    for _ = 1, 900 do
      local w = world()
      if game.stack:top() == game.overworld and not (w.vm and w.vm:running()) then
        quiet = quiet + 1
        if quiet >= 30 then return true end
        U.wait(2)
      else
        quiet = 0
        -- The driver's party is not built to beat a full squad: one hit each.
        local top = game.stack:top()
        local b = top and (top.battle or top.core)
        if b and not seenTeam then
          seenTeam = {}
          for i, m in ipairs(b.enemyParty or {}) do
            seenTeam[i] = tostring(m.species) .. " " .. tostring(m.level) .. " " .. tostring(m.item)
          end
        end
        if b then
          for _, m in ipairs(b.enemyParty or {}) do if (m.hp or 0) > 1 then m.hp = 1 end end
          if b.enemy and (b.enemy.hp or 0) > 1 then b.enemy.hp = 1 end
          -- ... and the driver's Mewtwo never falls asleep or faints.
          if b.player and b.player.maxHp then b.player.hp, b.player.status = b.player.maxHp, nil end
        end
        U.tap(game, "a")
        U.wait(4)
      end
    end
    return false
  end

  for _, placeId in ipairs({ "slowpoke_well", "underground", "hideout", "union_cave" }) do
    local spec = Posts.of(placeId)
    local mapId = spec.posts[1].map
    ok(ex.force(placeId), "%s: heist forced", placeId)
    warp(mapId, spec.entrances[1].x, spec.entrances[1].y, "up")
    local w = world()
    if ok(w.map and w.map.id == mapId, "%s: on %s", placeId, mapId) then
      local map = w.map
      local def = map.def
      local stops = {}
      for _, wp in ipairs(def.warps or {}) do stops[wp.x .. "," .. wp.y] = true end
      -- Other objects standing on the map now.
      local others = {}
      for _, o in pairs(def.objects or {}) do
        if type(o) == "table" and not o[Install.TAG] and w.events:objectVisible(o.eventFlag) then
          others[o.x .. "," .. o.y] = true
        end
      end
      local zone = {}
      for slot, post in ipairs(spec.posts) do
        ok(map:isWalkable(post.x, post.y) and not others[post.x .. "," .. post.y],
          "%s %d: (%d,%d) is free floor", placeId, slot, post.x, post.y)
        for _, c in ipairs(Posts.sight(post)) do
          ok(map:isWalkable(c[1], c[2]) and not others[c[1] .. "," .. c[2]],
            "%s %d: sees (%d,%d) along free floor", placeId, slot, c[1], c[2])
          if slot < 4 then zone[c[1] .. "," .. c[2]] = true end
        end
        if slot < 4 then zone[post.x .. "," .. post.y] = true end
      end
      -- Nobody reaches the executive without a grunt's eyes on them.
      local exec = spec.posts[4]
      local seen, queue = {}, {}
      for _, e in ipairs(spec.entrances) do
        local k = e.x .. "," .. e.y
        if not zone[k] then seen[k] = true queue[#queue + 1] = { e.x, e.y, true } end
      end
      local reached = false
      while #queue > 0 do
        local c = table.remove(queue, 1)
        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
          local x, y = c[1] + d[1], c[2] + d[2]
          local k = x .. "," .. y
          if x == exec.x and y == exec.y then reached = true end
          if not seen[k] and not zone[k] and map:isWalkable(x, y) and not others[k]
            and (not stops[c[1] .. "," .. c[2]] or c[3]) then
            seen[k] = true
            queue[#queue + 1] = { x, y, false }
          end
        end
      end
      ok(not reached, "%s: nobody reaches the executive past the grunts", placeId)
      -- The squad on the map.
      ex.sync()
      warp(mapId, spec.entrances[1].x, spec.entrances[1].y, "up")
      w = world()
      for slot = 1, 3 do
        local post = spec.posts[slot]
        local npc = w:npcAtCell(post.x, post.y)
        ok(npc and npc.def and npc.def[Install.TAG] == placeId .. ":" .. slot, "%s: grunt %d stands at (%d,%d)",
          placeId, slot, post.x, post.y)
      end
      local waiting = w:npcAtCell(exec.x, exec.y)
      ok(waiting and waiting.def and waiting.def[Install.TAG] == placeId .. ":wait", "%s: the executive waits", placeId)
      local rocket
      for i, n in ipairs(data.gen2Constants.musicOrder) do if n == "Music_RocketTheme" then rocket = i - 1 end end
      ok(w.map.def.music == rocket, "%s: Team Rocket's song (%s)", placeId, tostring(w.map.def.music))
      local post = spec.posts[1]
      -- A cell off the grunt's line, so the picture has no battle in it.
      warp(mapId, post.x + (post.facing == "right" and 2 or 1), post.y + (post.facing == "down" and 3 or 1), "up")
      shot(placeId)
      -- Union Cave's doors open right in front of a grunt, who may already
      -- have seen the player: let that battle play out before moving on
      -- (the next force() starts a fresh squad).
      settle()
    end
  end

  -- No heist in a place: nobody there.
  ex.force("union_cave")
  warp("SLOWPOKE_WELL_B1F", 17, 15, "up")
  local npc = world():npcAtCell(15, 10)
  ok(not (npc and npc.def and npc.def[Install.TAG]), "the heist elsewhere: the well is empty")

  -- Real battles in the well.
  ex.force("slowpoke_well")
  -- Is the squad member with tag `tag` standing on the map now?
  local function present(tag)
    for _, n in ipairs(world().npcs or {}) do
      if n.def and n.def[Install.TAG] == tag then return n end
    end
    return nil
  end
  local function fight(slot, fromX, fromY, step)
    warp("SLOWPOKE_WELL_B1F", fromX, fromY, step)
    U.tap(game, step)
    local engaged = false
    for _ = 1, 400 do
      U.wait(2)
      local top = game.stack:top()
      if top ~= game.overworld then engaged = true break end
      U.tap(game, "a")
    end
    ok(engaged, "grunt/executive %d sees the player and the battle opens", slot)
    if slot == 1 then
      U.wait(90)
      shot("greeting")
    end
    seenTeam = nil
    ok(settle(), "slot %d: the battle and the lines end", slot)
    ok(seenTeam and #seenTeam >= 2, "slot %d's team: %s", slot, table.concat(seenTeam or {}, ", "))
  end
  fight(1, 15, 12, "up")
  local rec = ex.today().record
  ok(rec.beaten[1] == true, "grunt 1 beaten in the record")
  ok(not present("slowpoke_well:1"), "grunt 1 is gone")
  fight(2, 14, 8, "up")
  fight(3, 11, 6, "left")
  ok(present("slowpoke_well:4") and not present("slowpoke_well:wait"),
    "the three down: the executive comes out to fight")
  shot("executive")
  local bagBefore = {}
  for k, v in pairs(save.inventory or {}) do bagBefore[k] = v end
  fight(4, 5, 6, "up")
  rec = ex.today().record
  ok(rec.done == true, "the executive beaten: the heist is over")
  local prize = ex.Squad.prize(rec.period, save.player.id)
  ok((tonumber(save.inventory[prize[1]]) or 0) > (tonumber(bagBefore[prize[1]]) or 0), "the prize %s x%d is in the bag",
    prize[1], prize[2])
  ok(not present("slowpoke_well:4"), "the executive is gone")
  ok(world().map.def.music ~= nil and world().map.def.music ~= 86, "the well's own song is back")
  shot("after")
  return finish()
end
