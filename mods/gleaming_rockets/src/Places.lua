-- The places Team Rocket takes, one at a time (docs/dev/events-plan.md,
-- decision 10).
--
-- Each row: `id` (the mod's own key, kept in the save), `name` (what the
-- lines, the AGENDA and the news say), `maps` (Crystal's map constants the
-- place spans; the first is where the squad stands first), `event` (the
-- story's event flag that must be set before the place can be drawn, by
-- its name in constants/event_flags.asm, or nil), `kanto` (only once the
-- Hall of Fame is entered).
--
-- The squads' posts, lines and the people's lines are added by the
-- following pull requests; this file only says where and when.
local Places = {}

-- Nothing happens before the Radio Tower is free.
Places.START_EVENT = "EVENT_CLEARED_RADIO_TOWER"

Places.LIST = {
  { id = "slowpoke_well", name = "Slowpoke Well", event = "EVENT_CLEARED_SLOWPOKE_WELL",
    maps = { "SLOWPOKE_WELL_B1F" } },
  { id = "underground", name = "Underground",
    maps = { "GOLDENROD_UNDERGROUND_SWITCH_ROOM_ENTRANCES", "GOLDENROD_UNDERGROUND_WAREHOUSE" } },
  { id = "hideout", name = "Rocket Hideout", event = "EVENT_CLEARED_ROCKET_HIDEOUT",
    maps = { "TEAM_ROCKET_BASE_B1F", "TEAM_ROCKET_BASE_B2F", "TEAM_ROCKET_BASE_B3F" } },
  { id = "radio_tower", name = "Radio Tower",
    maps = { "RADIO_TOWER_1F", "RADIO_TOWER_2F", "RADIO_TOWER_3F", "RADIO_TOWER_4F", "RADIO_TOWER_5F" } },
  { id = "union_cave", name = "Union Cave", maps = { "UNION_CAVE_1F" } },
  { id = "power_plant", name = "Power Plant", kanto = true, event = "EVENT_RESTORED_POWER_TO_KANTO",
    maps = { "POWER_PLANT" } },
  { id = "game_corner", name = "Game Corner", kanto = true, maps = { "CELADON_GAME_CORNER" } },
  { id = "mt_moon", name = "Mt. Moon", kanto = true, maps = { "MOUNT_MOON" } },
}

Places.BY_ID = {}
for _, place in ipairs(Places.LIST) do Places.BY_ID[place.id] = place end

-- Whether `mapId` is one of the place's maps.
function Places.on(place, mapId)
  if type(place) ~= "table" or mapId == nil then return false end
  for _, id in ipairs(place.maps) do if id == mapId then return true end end
  return false
end

-- The place that spans `mapId`, or nil.
function Places.at(mapId)
  for _, place in ipairs(Places.LIST) do if Places.on(place, mapId) then return place end end
  return nil
end

-- The rows that can be drawn now, in order.  `ctx` = { kanto = bool,
-- event = function(name) -> bool }.
function Places.eligible(ctx)
  ctx = ctx or {}
  local out = {}
  for _, place in ipairs(Places.LIST) do
    if (not place.kanto or ctx.kanto) and (not place.event or (ctx.event and ctx.event(place.event))) then
      out[#out + 1] = place
    end
  end
  return out
end

return Places
