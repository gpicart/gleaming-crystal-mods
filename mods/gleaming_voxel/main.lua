-- Gleaming Voxel: fixes for Gmarc's Gen 2 Voxel Mod on Gold, Silver and
-- Crystal, and CUT's animation, which the game is missing in 2D too.
-- Without the voxel mod only CUT's animation is on.
--
--   * CUT splits the tree or blows the grass away as Crystal does, in 2D
--     and in 3D (src/Cut.lua);
--   * the 3 key steps the 3D view's angles, as the voxel mod means it
--     (src/Hotkey.lua);
--   * the labs' bookcases stand two cells deep, as deep as the game blocks
--     them (src/Bookcases.lua);
--   * in the overworld, Fly's bird and leaves are drawn, hidden people stay
--     hidden, sitters sit on their seat and the gates' doors are at floor
--     level (src/Overworld.lua);
--   * a move's effects in a 3D battle are drawn in front of the Pokemon's
--     cards, without their shadows (src/FxCard.lua);
--   * a move that shakes, flashes, fades or waves the screen does it to the
--     whole 3D picture, not inside the Pokemon's cards (src/ScreenFx.lua),
--     with the BATTLE FX option (FULL / CARDS ONLY);
--   * in 3D battles: Surf's water under its crest (src/SurfWater.lua),
--     Black/White sprites sharp and at their true size (src/Frames.lua),
--     the arena on level ground at the player's height (src/Arena.lua).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Arena = require(src .. "Arena")
  local Bookcases = require(src .. "Bookcases")
  local Cut = require(src .. "Cut")
  local Frames = require(src .. "Frames")
  local FxCard = require(src .. "FxCard")
  local Hotkey = require(src .. "Hotkey")
  local Overworld = require(src .. "Overworld")
  local Patch = require(src .. "Patch")
  local ScreenFx = require(src .. "ScreenFx")
  local SurfWater = require(src .. "SurfWater")
  local VOXEL_ID = "gmarcs_gen2_voxel_mod"

  local function say(fmt, ...) mod.log:info(fmt, ...) end

  -- CUT's animation, with or without the voxel mod.
  local okWorld, World = pcall(require, "src.world.gen2.World")
  if okWorld and Cut.install(World, Patch) then
    say("CUT splits the tree or blows the grass away")
  else
    say("CUT keeps the game's look (no gen 2 world here)")
  end

  local voxel = mod.find and mod.find(VOXEL_ID)
  local exports = voxel and voxel.exports
  if type(exports) ~= "table" then
    say("Gmarc's Gen 2 Voxel Mod is not on: only CUT's animation")
    return
  end

  -- The 3 key, from the start: it works on the title screen's options too.
  local lib = exports.lib
  local okState, VoxelState = false, nil
  if type(lib) == "table" and type(lib.require) == "function" then
    okState, VoxelState = pcall(lib.require, "VoxelState")
  end
  if okState and type(VoxelState) == "table" and Hotkey.install(require("src.core.Game2"), Patch,
      require("src.core.Input"), require("src.render.Pipelines"), VoxelState.nextHotkeyLevel) then
    say("the 3 key steps the 3D view")
  end

  -- The overworld: Fly's bird, hidden people, seats, the gates' doors.
  if type(lib) == "table" and type(lib.require) == "function" then
    for _, fix in ipairs(Overworld.install(lib, Patch)) do
      say("%s: %s", fix.name, fix.ok and "on" or ("left as the voxel mod has it (" .. tostring(fix.why) .. ")"))
    end
  end

  -- Move effects in front of the battle cards.
  local okFx, whyFx = FxCard.install(lib, Patch)
  mod.exports = mod.exports or {}
  mod.exports.FxCard = FxCard   -- read by tests/drivers/fx3d.lua
  if okFx then
    say("move effects are drawn in front of the battle cards")
  else
    say("move effects stay where the voxel mod draws them (%s)", tostring(whyFx))
  end

  -- BATTLE FX: FULL puts a move's whole-screen effects on the 3D picture;
  -- CARDS ONLY leaves them inside the Pokemon's cards, the voxel mod's own
  -- look (docs/dev/voxel-anims-plan.md, decision 3).
  mod.options:define({
    { key = "battleFx", type = "choice", label = "BATTLE FX", default = "full",
      choices = { { "FULL", "full" }, { "CARDS ONLY", "cards" } } },
  })
  local function fullFx() return mod.options:get("battleFx") ~= "cards" end
  local fxOk, fxWhy = ScreenFx.install(lib, fullFx, say, Patch)
  if fxOk then
    say("moves shake, flash and wave the whole 3D picture (BATTLE FX)")
  else
    say("whole-screen move effects stay in the cards (%s)", tostring(fxWhy))
  end
  -- The driver's counts (a mod's tables are its own copy).
  mod.exports.screenFx = function()
    local st = ScreenFx.state
    return { installed = fxOk == true, frames = st.frames, cardFrames = st.cardFrames, last = st.last }
  end

  -- Surf's water, the Black/White frames and the level arena: each wraps
  -- one table of the voxel mod's library and leaves the battle as it was
  -- when that table is not the expected shape.
  mod.exports.Arena, mod.exports.Frames, mod.exports.SurfWater = Arena, Frames, SurfWater  -- tests/drivers/battle3d.lua
  if type(lib) == "table" and type(lib.require) == "function" then
    local function fix(ok, done, kept)
      if ok then say(done) else say(kept) end
    end
    fix(SurfWater.install(lib, Patch, say), "Surf draws its water in 3D",
      "Surf keeps the voxel mod's crest (its GoldBattle changed)")
    fix(Frames.install(lib, Patch), Frames.TRUE_SIZE and "Black/White sprites drawn sharp, at their true size"
      or "Black/White sprites drawn sharp (the voxel mod's BattleScene changed: at its size)",
      "Black/White sprites keep the voxel mod's size (its BattleSprites changed)")
    fix(Arena.install(lib, Patch), "the 3D battle arena stays on level ground",
      "the 3D battle arena keeps the voxel mod's choice (its BattleArena changed)")
  end

  -- The bookcases, once the game's data is loaded and before a map is built.
  local done = false
  mod.events:on("game.ready", function(payload)
    local data = payload and payload.game and payload.game.data
    if done or not data then return end
    done = true
    local ok, why = Bookcases.install(exports.profileExtensions, data.gen2Tilesets)
    if ok then
      say("the labs' bookcases stand two cells deep")
    else
      say("the labs' bookcases keep the voxel mod's shape (%s)", tostring(why))
    end
  end)
end
