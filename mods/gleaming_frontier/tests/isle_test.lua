-- Gleaming Frontier PR 3 (docs/dev/frontier-plan.md): Trial Isle
-- (src/Isle.lua).  Pure Lua, no ROM: the maps, the scripts and the people
-- against small stand-ins of the game's tables.  The real island (the
-- registered map, the sailors, the lobby, a save on it) is the driver's
-- (tests/drivers/isle.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Isle = require("mods.gleaming_frontier.src.Isle")

-- The two maps: whole grids, their own numbers in Olivine's group.
do
  local recs = Isle.records()
  T.eq(#recs, 2, "two maps")
  local seen = {}
  for _, r in ipairs(recs) do
    T.eq(#r.blocks, r.width * r.height, r.id .. ": a whole grid")
    T.eq(r.group, 1, r.id .. ": in Olivine's group")
    T.check(r.map >= 100 and r.map <= 109, r.id .. ": numbered from 100")
    T.check(not seen[r.map], r.id .. ": a number of its own")
    seen[r.map] = true
    for _, k in ipairs({ "warps", "coordEvents", "bgEvents", "callbacks", "connections", "sceneScripts", "objects" }) do
      T.check(type(r[k]) == "table", r.id .. " has " .. k)
    end
  end
  local isle = Isle.island()
  for _, b in ipairs(isle.blocks) do T.check(b >= 0 and b <= 255, "a block is a byte") end
  local function blockAt(x, y) return isle.blocks[math.floor(y / 2) * isle.width + math.floor(x / 2) + 1] end
  T.eq(blockAt(Isle.DOOR.x, Isle.DOOR.y), 0x17, "the tower's door is on a door block")
  T.eq(blockAt(Isle.ANNEX_DOOR.x, Isle.ANNEX_DOOR.y), 0x17, "so is the annex's")
  T.eq(blockAt(Isle.SIGN.x, Isle.SIGN.y), 0x45, "the sign is on the sign block")
  T.eq(blockAt(Isle.ARRIVE.x, Isle.ARRIVE.y), 0x01, "the boat lands on sand")
  T.eq(blockAt(Isle.SAILOR.x, Isle.SAILOR.y), 0x01, "the sailor stands on sand")
  T.eq(isle.warps[1].destMap, Isle.LOBBY, "the door leads to the lobby")
  T.eq(isle.warps[1].destMapNum, Isle.LOBBY_MAP, "by its number")
  T.eq(isle.bgEvents[1].scriptKey, Isle.KEY .. ":sign", "the sign reads its script")
  T.eq(isle.objects[1].scriptKey, Isle.KEY .. ":back", "the island's sailor sails back")
end

-- Every script's text is written, every jump lands.
do
  local s = Isle.scripts()
  for k, rows in pairs(s) do
    for _, r in ipairs(rows) do
      if r.text then
        local name = r.text:sub(#Isle.KEY + 2)
        T.check(Isle.TEXT[name] ~= nil, k .. ": the text " .. name .. " is written")
      end
      if r.script then T.check(s[r.script] ~= nil, k .. ": " .. r.script .. " exists") end
    end
  end
  local go = s[Isle.KEY .. ":go"]
  local warp
  for _, r in ipairs(go) do if r.op == "warpfacing" then warp = r end end
  T.eq(warp.group, Isle.GROUP, "the port's sailor sails to the island's group")
  T.eq(warp.map, Isle.MAP, "and number")
  T.eq(go[3].verb, Isle.CAN_SAIL, "after asking for the badges")
end

-- Four badges of the sixteen.
do
  local held = {}
  local function has(name) return held[name] == true end
  T.eq(Isle.badges(has), 0, "no badge")
  held.ZEPHYR, held.HIVE, held.PLAIN = true, true, true
  T.eq(Isle.badges(has), 3, "three")
  held.BOULDER = true
  T.eq(Isle.badges(has), 4, "a Kanto badge counts too")
  T.eq(#Isle.BADGE_NAMES, 16, "of sixteen")
end

-- The landmark: once, after the game's last.
do
  local lm = { order = {}, landmarks = {} }
  for i = 1, 96 do lm.order[i] = "L" .. i end
  lm.landmarks[lm.order[28]] = { x = 36, y = 60 }
  local index = Isle.addLandmark(lm)
  T.eq(index, 96, "the next index")
  T.eq(lm.order[97], Isle.LANDMARK_ID, "in the order")
  T.eq(lm.landmarks[Isle.LANDMARK_ID].name, "TRIAL ISLE", "named")
  T.eq(Isle.addLandmark(lm), 96, "again: the same")
  T.eq(#lm.order, 97, "and only once")
end

-- apply: the port's sailor, the lobby from its template and its nurse,
-- once however many maps are entered.
do
  local function data()
    local tpl = { width = 8, height = 5, tileset = "TILESET_BATTLE_TOWER_INSIDE", tilesetId = 22,
      borderBlock = 0, music = 101, palette = "PALETTE_DAY", environment = "INDOOR", blocks = {},
      warps = { { x = 7, y = 9, destMap = "BATTLE_TOWER_OUTSIDE", destWarp = 3 },
        { x = 8, y = 9, destMap = "BATTLE_TOWER_OUTSIDE", destWarp = 4 },
        { x = 7, y = 0, destMap = "BATTLE_TOWER_ELEVATOR", destWarp = 1 } },
      objects = { { index = 1, x = 7, y = 6, sprite = "SPRITE_RECEPTIONIST" },
        { index = 2, x = 14, y = 3, sprite = "SPRITE_YOUNGSTER" } } }
    for i = 1, 40 do tpl.blocks[i] = i end
    local d = { gen2Maps = {
      OLIVINE_PORT = { objects = { { index = 1 }, { index = 7 } } },
      BATTLE_TOWER_1F = tpl,
      OLIVINE_POKECENTER_1F = { objects = {
        { index = 1, sprite = "SPRITE_NURSE", x = 3, y = 1, scriptKey = "nurse" } } },
    }, gen2Landmarks = { order = { "A" }, landmarks = {} } }
    for _, r in ipairs(Isle.records()) do d.gen2Maps[r.id] = r end
    return d
  end
  local d = data()
  T.check(Isle.apply(d), "applied")
  Isle.apply(d)
  local port = d.gen2Maps.OLIVINE_PORT
  T.eq(#port.objects, 3, "one sailor in the port, however often")
  local sailor = port.objects[3]
  T.eq(sailor.index, 8, "after the port's own")
  T.eq(sailor.x, Isle.PORT_SAILOR.x, "at the pier's end")
  local lobby = d.gen2Maps[Isle.LOBBY]
  T.eq(lobby.blocks[40], 40, "the lobby is the template's room")
  T.eq(#lobby.warps, 2, "two doors out, no elevator yet")
  T.eq(lobby.warps[1].destMap, Isle.ID, "to the island")
  T.eq(#lobby.objects, 1, "only the nurse, however often")
  T.eq(lobby.objects[1].sprite, "SPRITE_NURSE", "she is a nurse")
  T.eq(lobby.objects[1].scriptKey, "nurse", "with a nurse's script")
  T.eq(lobby.objects[1].x, Isle.NURSE.x, "behind the counter, left of the middle")
  T.eq(lobby.deskAt.x, 7, "the middle is the run's receptionist's")
  T.eq(d.gen2Maps[Isle.ID].landmark, 1, "the island carries its landmark")
  T.check(d.gen2Scripts[Isle.KEY .. ":go"] ~= nil, "the scripts are in")
  T.eq(d.gen2Text[Isle.KEY .. ":sign"], Isle.TEXT.sign, "and the texts")
  T.eq(Isle.apply({}), false, "no game data: nothing")
end

T.finish("gleaming_frontier isle")
