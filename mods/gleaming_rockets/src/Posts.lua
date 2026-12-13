-- Where each squad stands (docs/dev/events-plan.md, PRs 2 and 3; the
-- pictures painted over Crystal's own maps).
--
-- One row per place that has its squad: `posts` (slots 1 to 3 the grunts,
-- 4 the executive), each { map, x, y, facing, sight }, and `entrances`,
-- the cells the player comes in by (the driver checks from them that
-- every post is reached, stands on free floor, sees along free floor, and
-- that nobody reaches the executive without passing a grunt).
local Posts = {}

Posts.BY_PLACE = {
  slowpoke_well = {
    -- From the well's ladder: the narrow way north, the corridor's turn,
    -- the passage west, the executive in the old Slowpoke room.
    entrances = { { map = "SLOWPOKE_WELL_B1F", x = 17, y = 15 } },
    posts = {
      { map = "SLOWPOKE_WELL_B1F", x = 15, y = 10, facing = "down", sight = 1 },
      { map = "SLOWPOKE_WELL_B1F", x = 14, y = 6, facing = "down", sight = 1 },
      { map = "SLOWPOKE_WELL_B1F", x = 9, y = 6, facing = "right", sight = 1 },
      { map = "SLOWPOKE_WELL_B1F", x = 5, y = 4, facing = "down", sight = 1 },
    } },
  underground = {
    -- The corridor from the Underground's stairs: a grunt in each of its
    -- three narrows, the executive at its west end.
    entrances = { { map = "GOLDENROD_UNDERGROUND_SWITCH_ROOM_ENTRANCES", x = 23, y = 3 } },
    posts = {
      { map = "GOLDENROD_UNDERGROUND_SWITCH_ROOM_ENTRANCES", x = 19, y = 4, facing = "down", sight = 1 },
      { map = "GOLDENROD_UNDERGROUND_SWITCH_ROOM_ENTRANCES", x = 13, y = 4, facing = "down", sight = 1 },
      { map = "GOLDENROD_UNDERGROUND_SWITCH_ROOM_ENTRANCES", x = 7, y = 4, facing = "down", sight = 1 },
      { map = "GOLDENROD_UNDERGROUND_SWITCH_ROOM_ENTRANCES", x = 2, y = 4, facing = "right", sight = 3 },
    } },
  hideout = {
    -- The office room south of the long hall: its one door, the way down
    -- to the room, the gap between the plants, the executive by the desk.
    entrances = { { map = "TEAM_ROCKET_BASE_B1F", x = 27, y = 2 } },
    posts = {
      { map = "TEAM_ROCKET_BASE_B1F", x = 19, y = 8, facing = "up", sight = 2 },
      { map = "TEAM_ROCKET_BASE_B1F", x = 7, y = 10, facing = "right", sight = 1 },
      { map = "TEAM_ROCKET_BASE_B1F", x = 13, y = 11, facing = "left", sight = 2 },
      { map = "TEAM_ROCKET_BASE_B1F", x = 16, y = 13, facing = "up", sight = 2 },
    } },
  union_cave = {
    -- A grunt beside each door (Route 33's and Route 32's), so nobody
    -- crosses the cave without a fight; the third at the foot of the
    -- ladder's pocket, the executive beside the ladder.
    entrances = { { map = "UNION_CAVE_1F", x = 17, y = 31 }, { map = "UNION_CAVE_1F", x = 17, y = 3 } },
    posts = {
      { map = "UNION_CAVE_1F", x = 16, y = 31, facing = "right", sight = 1 },
      { map = "UNION_CAVE_1F", x = 16, y = 3, facing = "right", sight = 1 },
      { map = "UNION_CAVE_1F", x = 4, y = 24, facing = "down", sight = 1 },
      { map = "UNION_CAVE_1F", x = 3, y = 19, facing = "right", sight = 1 },
    } },
  radio_tower = {
    -- Taken whole: a grunt on the landing of each staircase up (1F, 2F,
    -- and 3F's to the studio side), so nobody climbs past them; the
    -- executive at the end of the studio's corridor on 5F.
    entrances = { { map = "RADIO_TOWER_1F", x = 2, y = 7 }, { map = "RADIO_TOWER_1F", x = 3, y = 7 } },
    posts = {
      { map = "RADIO_TOWER_1F", x = 15, y = 1, facing = "down", sight = 2 },
      { map = "RADIO_TOWER_2F", x = 0, y = 1, facing = "down", sight = 2 },
      { map = "RADIO_TOWER_3F", x = 17, y = 1, facing = "down", sight = 2 },
      { map = "RADIO_TOWER_5F", x = 16, y = 6, facing = "up", sight = 3 },
    },
    -- The stairs each grunt stands on the landing of (the only way up).
    guards = { { 15, 0 }, { 0, 0 }, { 17, 0 } } },
  power_plant = {
    -- One at the door, one at the only way from the offices to the
    -- generators, one at the corner of the corridor, the executive by the
    -- manager among the generators.
    entrances = { { map = "POWER_PLANT", x = 2, y = 17 }, { map = "POWER_PLANT", x = 3, y = 17 } },
    posts = {
      { map = "POWER_PLANT", x = 1, y = 16, facing = "right", sight = 3 },
      { map = "POWER_PLANT", x = 10, y = 4, facing = "left", sight = 3 },
      { map = "POWER_PLANT", x = 11, y = 5, facing = "up", sight = 1 },
      { map = "POWER_PLANT", x = 15, y = 11, facing = "left", sight = 2 },
    } },
  game_corner = {
    -- The way up to the back row and the back row itself: the executive
    -- at its end.
    entrances = { { map = "CELADON_GAME_CORNER", x = 14, y = 13 }, { map = "CELADON_GAME_CORNER", x = 15, y = 13 } },
    posts = {
      { map = "CELADON_GAME_CORNER", x = 8, y = 2, facing = "right", sight = 3 },
      { map = "CELADON_GAME_CORNER", x = 12, y = 1, facing = "left", sight = 2 },
      { map = "CELADON_GAME_CORNER", x = 15, y = 1, facing = "left", sight = 2 },
      { map = "CELADON_GAME_CORNER", x = 17, y = 1, facing = "left", sight = 1 },
    } },
  mt_moon = {
    -- One where Route 3's side opens, one on the slope down to Route 4's
    -- side, one at the east part of the top room, the executive beside the
    -- ladder down to Mt. Moon Square.
    entrances = { { map = "MOUNT_MOON", x = 3, y = 3 }, { map = "MOUNT_MOON", x = 15, y = 15 } },
    posts = {
      { map = "MOUNT_MOON", x = 6, y = 4, facing = "up", sight = 2 },
      { map = "MOUNT_MOON", x = 6, y = 7, facing = "right", sight = 1 },
      { map = "MOUNT_MOON", x = 9, y = 5, facing = "up", sight = 2 },
      { map = "MOUNT_MOON", x = 13, y = 4, facing = "left", sight = 2 },
    } },
}

-- Crystal's standing movements (SPRITEMOVEDATA_STANDING_*).
Posts.MOVEMENT = { down = 6, up = 7, left = 8, right = 9 }
Posts.FACING = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }

function Posts.of(placeId) return Posts.BY_PLACE[placeId] end

-- The cells a post sees, in a line the way it faces.
function Posts.sight(post)
  local d, out = Posts.FACING[post.facing or "down"], {}
  for k = 1, post.sight or 0 do out[k] = { post.x + d[1] * k, post.y + d[2] * k } end
  return out
end

return Posts
