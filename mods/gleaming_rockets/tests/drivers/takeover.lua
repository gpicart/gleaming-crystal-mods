-- Gleaming Rockets PR 3 in the real game: Crystal from the player's own
-- ROM, with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_rockets" \
--     tools/driver.sh mods/gleaming_rockets/tests/drivers/takeover.lua
--
-- Checks, for the Radio Tower and the three Kanto places: every post stands
-- on free floor and sees along free floor where no other object stands;
-- the Radio Tower's grunts stand on the only landing of each staircase
-- up; in the Kanto places nobody reaches the executive without walking
-- into a grunt or a grunt's sight; the squad, Team Rocket's song and the
-- people's frightened lines while the heist is there.  Then the Radio
-- Tower taken back floor by floor in real battles: each grunt fights and
-- leaves, the executive on 5F gives the prize, the tower's song is back
-- and the receptionist and the director say thanks.  Screenshots in
-- SHOT_DIR (rockets-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local WorldAPI = require("src.world.gen2.WorldAPI")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[takeover] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[takeover] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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
  local People = require("mods.gleaming_rockets.src.People")
  local api = WorldAPI.new(game, "gleaming_rockets_driver")
  local data, save = game.data, game.save
  local ids = {}
  for i, name in ipairs(data.gen2Constants.eventFlagOrder) do ids[name] = i - 1 end
  local function world() return game.world end
  -- A save past the Radio Tower and Kanto's power: the tower's Rockets
  -- gone, its people back, the Card Key's shutter open.
  for _, n in ipairs({ "EVENT_CLEARED_RADIO_TOWER", "EVENT_RADIO_TOWER_ROCKET_TAKEOVER",
    "EVENT_USED_THE_CARD_KEY_IN_THE_RADIO_TOWER", "EVENT_RADIO_TOWER_BLACKBELT_BLOCKS_STAIRS",
    "EVENT_RESTORED_POWER_TO_KANTO", "EVENT_MT_MOON_RIVAL" }) do
    world().events:set(ids[n], true)
  end
  for _, n in ipairs({ "EVENT_GOLDENROD_CITY_CIVILIANS", "EVENT_RADIO_TOWER_CIVILIANS_AFTER" }) do
    world().events:set(ids[n], false)
  end
  -- Crystal's own Rockets in these places are gone once the story clears
  -- them (each by its own flag): hide them as a cleared save has them.
  local ROCKET_SPRITES = { SPRITE_ROCKET = true, SPRITE_ROCKET_GIRL = true, SPRITE_PROTON = true,
    SPRITE_PETREL = true, SPRITE_ARIANA = true, SPRITE_ARCHER = true }
  local PLACES = { "radio_tower", "power_plant", "game_corner", "mt_moon" }
  -- Rival's Mt. Moon battle already fought.
  world().mapScenes = world().mapScenes or {}
  world().mapScenes.MOUNT_MOON = 1
  for _, placeId in ipairs(PLACES) do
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

  local rocket
  for i, n in ipairs(data.gen2Constants.musicOrder) do if n == "Music_RocketTheme" then rocket = i - 1 end end
  -- Is the squad member with tag `tag` standing on the map now?
  local function present(tag)
    for _, n in ipairs(world().npcs or {}) do
      if n.def and n.def[Install.TAG] == tag then return n end
    end
    return nil
  end
  -- The objects standing on the map now that are not the mod's.
  local function others(w)
    local cells = {}
    for _, o in pairs(w.map.def.objects or {}) do
      if type(o) == "table" and not o[Install.TAG] and w.events:objectVisible(o.eventFlag) then
        cells[o.x .. "," .. o.y] = true
      end
    end
    return cells
  end
  local function free(w, x, y, other) return w.map:isWalkable(x, y) and not other[x .. "," .. y] end

  for _, placeId in ipairs(PLACES) do
    local spec = Posts.of(placeId)
    ok(ex.force(placeId), "%s: heist forced", placeId)
    local zone, single = {}, true
    for slot, post in ipairs(spec.posts) do
      if post.map ~= spec.posts[1].map then single = false end
      warp(post.map, spec.entrances[1].map == post.map and spec.entrances[1].x or post.x,
        spec.entrances[1].map == post.map and spec.entrances[1].y or post.y + 1, "up")
      local w = world()
      if ok(w.map and w.map.id == post.map, "%s %d: on %s", placeId, slot, post.map) then
        local other = others(w)
        ok(w.map:isWalkable(post.x, post.y), "%s %d: (%d,%d) is free floor", placeId, slot, post.x, post.y)
        for _, c in ipairs(Posts.sight(post)) do
          ok(free(w, c[1], c[2], other), "%s %d: sees (%d,%d) along free floor", placeId, slot, c[1], c[2])
          if slot < 4 then zone[c[1] .. "," .. c[2]] = true end
        end
        if slot < 4 then zone[post.x .. "," .. post.y] = true end
        local npc = w:npcAtCell(post.x, post.y)
        local tag = placeId .. ":" .. (slot < 4 and slot or "wait")
        ok(npc and npc.def and npc.def[Install.TAG] == tag, "%s: %s stands at (%d,%d)", placeId, tag, post.x, post.y)
        ok(w.map.def.music == rocket, "%s: Team Rocket's song on %s", placeId, post.map)
        local guard = spec.guards and spec.guards[slot]
        if guard then
          -- The stairs' only open neighbour is the grunt's cell.
          local open = {}
          for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            local x, y = guard[1] + d[1], guard[2] + d[2]
            if w.map:isWalkable(x, y) then open[#open + 1] = x .. "," .. y end
          end
          ok(#open == 1 and open[1] == post.x .. "," .. post.y, "%s %d: the only way to the stairs (%d,%d) (%s)",
            placeId, slot, guard[1], guard[2], table.concat(open, " "))
        end
      end
    end
    if single then
      -- Nobody reaches the executive without a grunt's eyes on them.
      local w = world()
      local other, exec = others(w), spec.posts[4]
      local stops = {}
      for _, wp in ipairs(w.map.def.warps or {}) do stops[wp.x .. "," .. wp.y] = true end
      local seen, queue, reached = {}, {}, false
      for _, e in ipairs(spec.entrances) do
        local k = e.x .. "," .. e.y
        if not zone[k] then seen[k] = true queue[#queue + 1] = { e.x, e.y, true } end
      end
      while #queue > 0 do
        local c = table.remove(queue, 1)
        for _, d in ipairs({ { 1, 0, "right" }, { -1, 0, "left" }, { 0, 1, "down" }, { 0, -1, "up" } }) do
          local x, y = c[1] + d[1], c[2] + d[2]
          local k = x .. "," .. y
          -- A cave's edges are one-way walls a plain walkable test misses.
          local step = w.map:stepPermitted(c[1], c[2], d[3])
          if x == exec.x and y == exec.y and step and not reached then
            reached = true
            local path, p = {}, c
            while p do path[#path + 1] = p[1] .. "," .. p[2] p = p[4] end
            print("[takeover] path to the executive: " .. table.concat(path, " <- "))
          end
          if step and not seen[k] and not zone[k] and free(w, x, y, other)
            and (not stops[c[1] .. "," .. c[2]] or c[3]) then
            seen[k] = true
            queue[#queue + 1] = { x, y, false, c }
          end
        end
      end
      ok(not reached, "%s: nobody reaches the executive past the grunts", placeId)
    end
    -- The people's frightened lines: Crystal's own person at each cell.
    for i, row in ipairs((People.of(placeId) or {}).people or {}) do
      local found
      for _, o in pairs(data.gen2Maps[row.map].objects or {}) do
        if type(o) == "table" and not o[Install.TAG] and o.x == row.x and o.y == row.y
          and world().events:objectVisible(o.eventFlag) then found = o end
      end
      ok(found and found.scriptKey == Install.key(placeId, "people", i), "%s: %s at %s (%d,%d) is frightened",
        placeId, found and found.sprite or "nobody", row.map, row.x, row.y)
    end
    local post = spec.posts[1]
    -- A cell off the grunt's line (the tower's 1F: by the counter).
    if placeId == "radio_tower" then
      warp(post.map, 11, 3, "up")
    else
      warp(post.map, post.x + (post.facing == "right" and 2 or 1), post.y + (post.facing == "down" and 3 or 1), "up")
    end
    shot(placeId)
    settle()
  end

  -- The Radio Tower taken back, floor by floor.
  ex.force("radio_tower")
  local function fight(slot, map, fromX, fromY, step, placeId)
    placeId = placeId or "radio_tower"
    warp(map, fromX, fromY, step)
    U.tap(game, step)
    local engaged = false
    for _ = 1, 400 do
      U.wait(2)
      if game.stack:top() ~= game.overworld then engaged = true break end
      U.tap(game, "a")
    end
    ok(engaged, "%s %d sees the player and the battle opens", placeId, slot)
    seenTeam = nil
    ok(settle(), "%s %d: the battle and the lines end", placeId, slot)
    ok(seenTeam and #seenTeam >= 2, "%s %d's team: %s", placeId, slot, table.concat(seenTeam or {}, ", "))
    ok(ex.today().record.beaten[slot] == true, "%s %d beaten in the record", placeId, slot)
    ok(not present(placeId .. ":" .. slot), "%s %d is gone", placeId, slot)
  end
  fight(1, "RADIO_TOWER_1F", 14, 3, "right")
  fight(2, "RADIO_TOWER_2F", 1, 3, "left")
  fight(3, "RADIO_TOWER_3F", 16, 3, "right")
  warp("RADIO_TOWER_5F", 15, 2, "down")
  ok(present("radio_tower:4") and not present("radio_tower:wait"), "the three down: the executive waits no more on 5F")
  shot("radio_tower-executive")
  local bagBefore = {}
  for k, v in pairs(save.inventory or {}) do bagBefore[k] = v end
  fight(4, "RADIO_TOWER_5F", 16, 2, "down")
  local rec = ex.today().record
  ok(rec.done == true, "the executive beaten: the tower is free")
  local prize = ex.Squad.prize(rec.period, save.player.id)
  ok((tonumber(save.inventory[prize[1]]) or 0) > (tonumber(bagBefore[prize[1]]) or 0), "the prize %s x%d is in the bag",
    prize[1], prize[2])
  ok(world().map.def.music ~= rocket, "the tower's own song is back")
  local director = world():npcAtCell(3, 6)
  ok(director and director.def.scriptKey == Install.key("radio_tower", "thanks", 2), "the director thanks you")
  warp("RADIO_TOWER_1F", 3, 6, "up")
  local desk = world():npcAtCell(5, 6)
  ok(desk and desk.def.scriptKey == Install.key("radio_tower", "thanks", 1), "the receptionist thanks you")
  local lucky = world():npcAtCell(8, 6)
  ok(lucky and lucky.def.scriptKey ~= Install.key("radio_tower", "people", 2) and lucky.def.scriptKey ~= nil,
    "the Lucky Number is back")
  shot("radio_tower-after")

  -- The Game Corner: up the back row one grunt after another, and the
  -- executive gives the coins back with the prize.
  ex.force("game_corner")
  fight(1, "CELADON_GAME_CORNER", 10, 3, "up", "game_corner")
  fight(2, "CELADON_GAME_CORNER", 10, 2, "up", "game_corner")
  fight(3, "CELADON_GAME_CORNER", 12, 1, "right", "game_corner")
  ok(present("game_corner:4"), "the Game Corner's executive comes out")
  local coinsBefore = world():coins() or 0
  fight(4, "CELADON_GAME_CORNER", 15, 1, "right", "game_corner")
  ok(ex.today().record.done == true, "the Game Corner is free")
  ok((world():coins() or 0) == math.min(coinsBefore + Install.COIN_PRIZE, 9999), "%d coins back (%d before, %d now)",
    Install.COIN_PRIZE, coinsBefore, world():coins() or 0)
  local clerk = world():npcAtCell(5, 2)
  ok(clerk and clerk.def.scriptKey == Install.key("game_corner", "thanks", 1), "the coin clerk thanks you")
  shot("game_corner-after")
  return finish()
end
