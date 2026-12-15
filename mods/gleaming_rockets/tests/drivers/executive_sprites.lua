-- Gleaming Rockets, the executives' map sprites, in the real game.
-- Crystal from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_rockets" \
--     tools/driver.sh mods/gleaming_rockets/tests/drivers/executive_sprites.lua
--
-- Checks that the four records are in the game and the story's five
-- executives stand on Crystal's maps in them (Proton on the tower's 4F,
-- Archer and Ariana on its 5F, Ariana and Petrel in the hideout), the
-- heist's executive too; CRYSTAL puts Crystal's sprites back.  Shoots each
-- one (executive-sprites-*.png in SHOT_DIR) for a look.
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[executive-sprites] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[executive-sprites] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_rockets
  ok(entry ~= nil and entry.state == "loaded", "gleaming_rockets loaded (%s)", tostring(entry and entry.state))
  local world, data = game.world, game.data
  if not ok(world and world.map and data.gen2Sprites, "the Crystal world booted") then return finish() end
  local exports = loader.exports and loader.exports.gleaming_rockets or {}
  local Sprites = exports.Sprites
  if not ok(Sprites ~= nil, "the mod exports Sprites") then return finish() end

  local function setOption(key, value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_rockets = loader.modOptions.gleaming_rockets or {}
    loader.modOptions.gleaming_rockets[key] = value
  end
  local function flag(name, value)
    for i, n in ipairs(data.gen2Constants.eventFlagOrder) do
      if n == name then world.events:set(i - 1, value) return end
    end
    print("[executive-sprites] no flag " .. name)
  end
  local function objectAt(mapId, x, y, wanted)
    for _, o in ipairs(data.gen2Maps[mapId].objects or {}) do
      if o.x == x and o.y == y and (not wanted or wanted(o)) then return o end
    end
  end

  for _, person in ipairs(Sprites.ORDER) do
    local def = data.gen2Sprites[Sprites.name(person)]
    ok(def ~= nil and def.paletteId == Sprites.PALETTE_ID[person], "%s's record on palette %s", person,
      tostring(def and def.paletteId))
  end

  -- Who stands where (pret/pokecrystal maps/*.asm).
  local story = {
    { "RADIO_TOWER_4F", 14, 1, "PROTON", 12, 3, "down" },
    { "RADIO_TOWER_5F", 13, 5, "ARCHER", 15, 7, "up" },
    { "RADIO_TOWER_5F", 17, 2, "ARIANA", 15, 4, "right" },
    { "TEAM_ROCKET_BASE_B2F", 20, 16, "ARIANA", 20, 13, "down" },
    { "TEAM_ROCKET_BASE_B3F", 8, 3, "PETREL", 8, 6, "up" },
  }
  for _, s in ipairs(story) do
    local o = objectAt(s[1], s[2], s[3], function(o) return o.sprite == Sprites.name(s[4]) end)
    ok(o ~= nil, "%s at %d,%d on %s wears %s", s[4], s[2], s[3], s[1], Sprites.name(s[4]))
  end

  -- On the maps, shown as the story shows them.
  flag("EVENT_RADIO_TOWER_ROCKET_TAKEOVER", false)
  flag("EVENT_RADIO_TOWER_CIVILIANS_AFTER", true)
  flag("EVENT_TEAM_ROCKET_BASE_B2F_EXECUTIVE", false)
  flag("EVENT_TEAM_ROCKET_BASE_B2F_GRUNT_WITH_EXECUTIVE", true)
  flag("EVENT_TEAM_ROCKET_BASE_B3F_EXECUTIVE", false)
  local shots = { { "RADIO_TOWER_4F", 12, 3, "down", "proton" }, { "RADIO_TOWER_5F", 15, 6, "up", "tower-5f" },
    { "TEAM_ROCKET_BASE_B2F", 18, 15, "right", "ariana-b2f" } }
  -- Past the map's name sign.
  local function shoot(s)
    world:warpToMapId(s[1], s[2], s[3], s[4])
    U.wait(200)
    U.shot(game, out .. "/executive-sprites-" .. s[5] .. ".png")
  end
  for _, s in ipairs(shots) do shoot(s) end

  -- A heist's executive, waiting at the well.
  if exports.force and exports.Install then
    flag("EVENT_CLEARED_RADIO_TOWER", true)
    local forced = exports.force("slowpoke_well")
    local heist = exports.today and exports.today()
    if ok(forced and heist, "a heist forced at the well") then
      if exports.sync then exports.sync() end
      local m = exports.Squad.member(heist.period, game.save.player and game.save.player.id or 0, 4)
      local wait = exports.Install.object(data.gen2Maps, "slowpoke_well", "wait")
      ok(wait and wait.sprite == Sprites.name(m.person), "the well's executive is %s in %s (%s)", m.person,
        Sprites.name(m.person), tostring(wait and wait.sprite))
      if wait then
        shoot({ "SLOWPOKE_WELL_B1F", wait.x, wait.y + 3, "up", "heist" })
      end
    end
  end

  -- CRYSTAL: Crystal's sprites back from the next map on.
  setOption("executives", "crystal")
  shoot({ "RADIO_TOWER_5F", 15, 6, "up", "crystal" })
  ok(objectAt("RADIO_TOWER_5F", 13, 5, function(o) return o.sprite == "SPRITE_ROCKET" end) ~= nil,
    "CRYSTAL: the boss is Crystal's Rocket")
  local girl = objectAt("RADIO_TOWER_5F", 17, 2)
  ok(girl and girl.sprite == "SPRITE_ROCKET_GIRL" and girl.palette ~= 0,
    "CRYSTAL: the tower's executive is Crystal's Rocket girl, red (%s %s)", tostring(girl and girl.sprite),
    tostring(girl and girl.palette))
  -- Last: Lance's scene on the hideout's B3F starts on arrival.
  setOption("executives", "names")
  shoot({ "TEAM_ROCKET_BASE_B3F", 8, 6, "up", "petrel-b3f" })
  finish()
end
