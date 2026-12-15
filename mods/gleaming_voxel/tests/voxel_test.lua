-- Gleaming Voxel: the deep lab bookcase and the 3 key, on stand-in tables
-- shaped like Gmarc's Gen 2 Voxel Mod's (its lab_bookcase as version
-- 1.0.19 has it).  The real game with the mod is the driver's
-- (tests/drivers/lab.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Bookcases = require("mods.gleaming_voxel.src.Bookcases")
local FxCard = require("mods.gleaming_voxel.src.FxCard")
local Hotkey = require("mods.gleaming_voxel.src.Hotkey")
local Patch = require("mods.gleaming_voxel.src.Patch")

local function bookcase()
  return {
    id = "lab_bookcase",
    surfaces = {
      { depth = 1, height = 24, orientation = "horizontal", rect = { 0, 0, 16, 8 }, z = 0 },
      { depth = 8, height = 0, orientation = "vertical", rect = { 0, 8, 16, 24 }, z = 0 },
    },
    tiles = { { 5, 7 }, { 3, 4 }, { 3, 4 }, { 19, 20 } },
    voxelEdits = {},
  }
end

-- The bookcase, deepened.
local native = bookcase()
local deep = Bookcases.deepen(native)
T.check(deep ~= nil, "Gmarc's bookcase is the known shape")
T.eq(deep.surfaces[2].depth, 32, "the front stands two cells deep")
T.eq(native.surfaces[2].depth, 8, "the mod's own asset is not touched")
T.eq(deep.surfaces[1].height, 24, "the top stays at the front's height")
local tops, rows = {}, {}
for _, e in ipairs(deep.voxelEdits) do
  T.eq(e.y, 24, "every added voxel is on the top")
  tops[e.z] = (tops[e.z] or 0) + 1
  rows[e.z] = math.floor(e.i / 16)
end
local covered = true
for z = 7, 31 do covered = covered and tops[z] == 16 end
T.check(covered, "the top covers every row from the drawn band's edge to the new front, 16 wide")
T.eq(rows[31], 7, "the front edge wears the band's last row")
T.eq(rows[20], 4, "the middle wears the band's plain row")
T.eq(Bookcases.deepen({ id = "lab_bookcase", surfaces = {} }), nil, "an unknown shape is left alone")
T.eq(Bookcases.deepen({ id = "lab_worktable", surfaces = bookcase().surfaces }), nil, "other assets are left alone")

-- The extension spec and the install.
local profile = {
  tilesets = { TILESET_LAB = { ground = { 16 }, wall = { 1, 17 } } },
  buildings = { TILESET_LAB = { { id = "lab_paper_bin", surfaces = {}, tiles = { { 1 } } }, bookcase() } },
}
local spec = Bookcases.spec(profile)
T.check(spec and spec.schema == "voxel.extension.v1", "an extension spec")
T.eq(spec.tilesetPrefix, "GLEAMING_VOXEL_", "under this mod's prefix")
T.eq(spec.tilesets.GLEAMING_VOXEL_LAB.wall[2], 17, "with the lab's own pins")
T.eq(#spec.buildings.GLEAMING_VOXEL_LAB, 2, "and all its buildings")
T.eq(spec.buildings.GLEAMING_VOXEL_LAB[2].surfaces[2].depth, 32, "the bookcase deep")
T.eq(Bookcases.spec({ tilesets = {}, buildings = {} }), nil, "no lab, no spec")

local registered
local api = { apiVersion = 1 }
function api.current(_) return profile end
function api.register(_, id, s) registered = { id = id, spec = s } return true end
local tilesets = {
  TILESET_LAB = { id = "TILESET_LAB" },
  TILESET_POKECENTER = { id = "TILESET_POKECENTER" },
}
T.eq(Bookcases.install(api, tilesets), true, "installed")
T.eq(registered and registered.id, "gleaming_voxel", "registered once, as gleaming_voxel")
T.eq(tilesets.TILESET_LAB.id, "GLEAMING_VOXEL_LAB", "the lab's record carries the new name")
T.eq(tilesets.TILESET_POKECENTER.id, "TILESET_POKECENTER", "other records keep theirs")
registered = nil
local cart = { CART_LAB = { id = "GLEAMING_LAB" } }
local okCart = Bookcases.install(api, cart)
T.eq(okCart, false, "a cartridge that renamed its records is left alone")
T.eq(registered, nil, "and nothing is registered")
T.eq(Bookcases.install({ apiVersion = 2 }, tilesets), false, "another API version: nothing")

-- The 3 key.
local level = 3
local Pipelines = {
  get = function(id) return id == "voxel" and {} or nil end,
  level = function() return level end,
  setLevel = function(_, n) level = n end,
  syncOptions = function(options) options.pipelines = { voxel = level } end,
  canToggle = function(_, top, world) return top ~= nil and top == world end,
}
local function nextLevel(n) return n + 1 end
local persisted = 0
local Game2 = {}
Game2.__index = Game2
function Game2:hotkey(key) self.engine = key return true end
function Game2:pipelineGate() return self.top, self.world end
function Game2.persistOptions(_) persisted = persisted + 1 end
T.eq(Hotkey.install(Game2, Patch, { hotkeyKey = function(k) return k end }, Pipelines, nextLevel), true, "wrapped")
T.eq(Hotkey.install(Game2, Patch, { hotkeyKey = function(k) return k end }, Pipelines, nextLevel), false,
  "wrapped once")
local world = {}
local game = setmetatable({ options = { tilt = 2, gbcfx = 1 }, top = world, world = world }, Game2)
T.eq(game:hotkey("3"), true, "3 in free roam")
T.eq(level, 4, "steps the view")
T.eq(game.engine, nil, "and the engine's TILT is not asked")
T.eq(game.options.tilt, 0, "TILT off")
T.eq(game.options.gbcfx, 0, "GBC FX off")
T.eq(persisted, 1, "the options written")
game.top = {}
game:hotkey("3")
T.eq(level, 4, "in a menu the view stays")
T.eq(game.engine, "3", "and 3 is the engine's")
game.engine = nil
game.top = world
game:hotkey("4")
T.eq(game.engine, "4", "other keys are the engine's")

-- Move effects in front of the cards: the pull.
local arena = { player = { 0, 0 }, enemy = { 0, -64 } }   -- midpoint (0, -32)
local function gap(eye)
  -- along the ray to the player's feet: card at t, billboard at t * dMid / dNear
  local t = math.sqrt(eye[1] ^ 2 + eye[2] ^ 2 + eye[3] ^ 2)
  local dNear, dMid = eye[3], eye[3] + 32
  return t * dMid / dNear - t
end
local low, raised = { 0, 10, 48 }, { 0, 60, 48 }
local pLow, pRaised = FxCard.pull(low, arena, 0, 0), FxCard.pull(raised, arena, 0, 0)
T.check(math.abs(pLow - (gap(low) + FxCard.MARGIN)) < 1e-6,
  "a low camera: the gap to the player's feet plus the margin")
T.check(math.abs(pRaised - (gap(raised) + FxCard.MARGIN)) < 1e-6, "a raised camera: the same along its steeper ray")
T.check(pRaised > pLow, "a raised camera pulls further (" .. pLow .. " < " .. pRaised .. ")")
T.check(math.abs(FxCard.pull(low, arena, 0, 3) - pLow - 3) < 1e-6, "on top of the mod's own pull")
local behind = { 0, 10, -112 }   -- the enemy is the nearer card
T.check(math.abs(FxCard.pull(behind, arena, 0, 0) - (gap({ 0, 10, 48 }) + FxCard.MARGIN)) < 1e-6,
  "from the other side, the gap to the enemy's feet")
T.eq(FxCard.pull(nil, arena, 0, 2), 2, "no eye: the mod's own pull")
T.eq(FxCard.pull(low, {}, 0, 2), 2, "no arena: the mod's own pull")
T.eq(FxCard.pull({ 0, 10, -32 }, arena, 0, 0), FxCard.MARGIN, "an eye over the midpoint: the margin")

-- The install, on stand-in BattleScene / Voxel3D tables.
T.eq(FxCard.install(nil, Patch), false, "no voxel lib: nothing")
T.eq(FxCard.install({ require = function() return {} end }, Patch), false, "the mod's tables missing: nothing")
local drawn, shadows = {}, true
local Voxel3D = { eye = low }
function Voxel3D.draw(_, _, model, pull) drawn[#drawn + 1] = { model = model, pull = pull, shadows = shadows } end
function Voxel3D.drawAmbient(mesh, texture, model)
  shadows = false
  Voxel3D.draw(mesh, texture, model)
  shadows = true
end
local fxModel = { "fx" }
local Scene = { fxCard = function() return fxModel end }
local V = { require = function(name) return ({ BattleScene = Scene, Voxel3D = Voxel3D })[name] end }
T.eq(FxCard.install(V, Patch), true, "installed on the voxel mod's tables")
T.eq(FxCard.install(V, Patch), false, "and only once")
local model = Scene.fxCard(arena, 0, {})
T.eq(model, fxModel, "fxCard still answers the mod's matrix")
Voxel3D.draw("mesh", "tex", { "card" }, 1)
Voxel3D.draw("mesh", "tex", model, 1)
T.eq(#drawn, 2, "one draw each")
T.eq(drawn[1].pull, 1, "a card keeps its own pull")
T.check(drawn[1].shadows, "and its shadows")
T.check(math.abs(drawn[2].pull - (1 + pLow)) < 1e-6, "the effects billboard is pulled in front")
T.eq(drawn[2].shadows, false, "without cast shadows")
T.eq(FxCard.ambient, 1, "counted as drawn ambient")
Voxel3D.drawAmbient = function() end   -- the mod's early return: no shader yet
drawn = {}
Voxel3D.draw("mesh", "tex", model, 1)
T.eq(#drawn, 1, "no shader for drawAmbient: still drawn once")
T.check(math.abs(drawn[1].pull - (1 + pLow)) < 1e-6, "and still pulled")

T.finish("gleaming_voxel")
