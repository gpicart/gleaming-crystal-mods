-- Gleaming UI's map name sign in the real game (src/Sign.lua): Crystal from
-- the player's own ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_ui \
--     tools/driver.sh mods/gleaming_ui/tests/drivers/sign.lua [<voxel mod folder>]
--
-- The player is warped into places of each kind (a route, a town, a cave, a
-- tower, the sea): the engine puts its sign up and the card is drawn, not
-- Crystal's board; it slides up, stands and slides down over Crystal's own
-- time; a text box hides it; SIGN CRYSTAL brings the board back.  With
-- Gmarc's Gen 2 Voxel Mod given as an extra folder the same runs in 3D.
-- On Gold or Silver (VERSION=gold) it checks there is no SIGN row.  Shots
-- in SHOT_DIR (sign-<n>-<place>.png, sign-*-3d.png in 3D).
local U = require("tests.drivers.util")
local Pipelines = require("src.render.Pipelines")
local MapNameSign = require("src.world.gen2.MapNameSign")
local GameVersion = require("src.core.GameVersion")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[sign] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[sign] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_ui
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local row = nil
  for _, o in ipairs(loader.optionSchemas.gleaming_ui or {}) do
    if o.key == "sign" then row = o end
  end
  if GameVersion.engine() ~= "crystal" then
    ok(row == nil, "no SIGN row on %s", GameVersion.get())
    return finish()
  end
  ok(row and row.default == "gleaming", "SIGN is GLEAMING by default")
  local function setSign(v)
    loader.modOptions.gleaming_ui = loader.modOptions.gleaming_ui or {}
    loader.modOptions.gleaming_ui.sign = v
  end
  local Sign = require("mods.gleaming_ui.src.Sign")
  if not game.save then U.newGame(game) U.wait(30) end
  local world = game.world
  if not ok(world and world.map, "the Crystal world booted") then return finish() end
  local voxel = loader.mods.gmarcs_gen2_voxel_mod
  local three = voxel ~= nil and voxel.state == "loaded"
  local suffix = three and "-3d" or ""
  if three then Pipelines.setLevel("voxel", 1) U.wait(30) end
  print("[sign] " .. (three and "3D, over the voxel mod's frame" or "2D"))

  -- Crystal's board, counted through its own text call.
  local boards = 0
  local textX = MapNameSign.textX
  MapNameSign.textX = function(...)
    boards = boards + 1
    return textX(...)
  end

  local function enter(id)
    world:warpToMapId("PLAYERS_HOUSE_2F", 3, 3, "down")
    U.wait(40)
    local m = world.maps[id]
    local wp = m and m.warps and m.warps[1]
    world:warpToMapId(id, wp and wp.x or 5, (wp and wp.y or 4) + 1, "down")
    for _ = 1, 300 do
      U.wait(1)
      if world.mapSign and world.mapSign.shown then return true end
    end
    return false
  end

  local places = {
    { "ROUTE_29", "route", "Route 29" }, { "LAKE_OF_RAGE", "town", "Lake of Rage" },
    { "UNION_CAVE_1F", "cave", "Union Cave" }, { "SPROUT_TOWER_1F", "building", "Sprout Tower" },
    { "ROUTE_41", "water", "Route 41" }, { "ILEX_FOREST", "route", "Ilex Forest" },
  }
  for i, p in ipairs(places) do
    local id, kind, name = p[1], p[2], p[3]
    setSign("gleaming")
    local up = enter(id)
    ok(up, "%s: the engine puts its sign up", id)
    if up then
      local def = world.map.def
      ok(Sign.kind(def.environment, world:currentLandmarkId()) == kind, "%s: a %s", id, kind)
      ok(Sign.name(world.mapSign.name) == name, "%s: \"%s\"", id, Sign.name(world.mapSign.name))
      local drawn, b = Sign.state.drawn, boards
      if i == 1 then
        U.wait(4)
        U.shot(game, ("%s/sign-0-slide%s.png"):format(out, suffix))
      end
      U.wait(30)
      ok(Sign.state.drawn > drawn and boards == b, "%s: the card is drawn, not the board", id)
      U.shot(game, ("%s/sign-%d-%s%s.png"):format(out, i, id:lower(), suffix))
    end
  end
  ok(Sign.state.error == nil, "no draw error (%s)", tostring(Sign.state.error))

  -- It stays Crystal's time: 60 ticks of two frames.
  enter("ROUTE_29")
  local frames = 0
  while world.mapSign and frames < 400 do U.wait(1) frames = frames + 1 end
  ok(frames > 100 and frames < 130, "it is gone after Crystal's time (%d frames)", frames)

  -- A text box hides it (the engine stops drawing it).
  enter("ROUTE_29")
  world:showText("Hello.")
  U.wait(4)
  local before = Sign.state.drawn
  U.wait(10)
  U.shot(game, ("%s/sign-8-text%s.png"):format(out, suffix))
  ok(world.mapSign == nil or Sign.state.drawn == before, "a text box hides it")
  for _ = 1, 20 do U.tap(game, "a") U.wait(4) if not world.textbox then break end end

  -- SIGN CRYSTAL: the board.
  setSign("crystal")
  local drawn, b = Sign.state.drawn, boards
  enter("ROUTE_29")
  U.wait(30)
  ok(boards > b and Sign.state.drawn == drawn, "SIGN CRYSTAL: Crystal's board")
  U.shot(game, ("%s/sign-9-crystal%s.png"):format(out, suffix))
  setSign("gleaming")
  finish()
end
