-- Where each squad stands (docs/dev/events-plan.md, PR 2; the picture
-- gpicart approved on 2026-12-09, painted over Crystal's own maps).
--
-- One row per place that has its squad: `posts` (slots 1 to 3 the grunts,
-- 4 the executive), each { map, x, y, facing, sight }, and `entrances`,
-- the cells the player comes in by (the driver checks from them that
-- every post is reached, stands on free floor, sees along free floor, and
-- that nobody reaches the executive without passing a grunt).
--
-- The Radio Tower (taken whole) and the Kanto places come in PR 3.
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
