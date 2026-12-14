-- Gleaming Celebi, PR 2: Celebi comes down at the Ilex Forest shrine.
--
--   * src/Descent.lua is Crystal's movement (engine/events/celebi.asm): 160
--     updates of 2 frames, in from the right above the screen, a spiral
--     that narrows, then hovering one tile left of the player, facing left;
--   * src/Art.lua decodes SpecialCelebiGFX's 2bpp tiles into 4 drawings, in
--     .OAMData_Celebi's layout, and refuses ROMs it does not know;
--   * src/Show.lua runs the engine's special first, then parks the script
--     for the 320 frames, and only with a drawing and the option on;
--   * loaded by gen1recomp's own loader, the mod wraps CelebiShrineEvent
--     and declares the ROM as an optional import.
--
-- No ROM: the drawing in the game is the driver's (tests/drivers/descent.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")

local MOD = "mods/gleaming_celebi"
package.path = MOD .. "/?.lua;" .. package.path
local Descent = require("src.Descent")
local Art = require("src.Art")
local Show = require("src.Show")

-- ------------------------------------------------------------ the movement
T.eq(Descent.FRAMES, 320, "320 frames, Crystal's 160 loops of DelayFrames 2")
local path = Descent.path()
T.eq(#path, 160, "one position per sprite update")
T.check(path[1].x < -16 or path[1].x >= 160, "it starts off the screen")
T.check(path[1].y < 0, "above the screen")
local last = path[#path]
T.eq(last.x, 48, "it ends one tile left of the player (x 48)")
T.eq(last.y, 58, "on the player's row (y 58)")
T.eq(last.face, "left", "facing left, as .FreezeCelebiPosition leaves it")
local minX, maxX, frozen = 999, -999, nil
for i, p in ipairs(path) do
  if p.x > -16 and p.x < 160 then
    minX, maxX = math.min(minX, p.x), math.max(maxX, p.x)
  end
  if not frozen and p.x == last.x and p.y == last.y then frozen = i end
end
T.check(minX < 16 and maxX > 100, ("it circles the whole screen (x %d..%d)"):format(minX, maxX))
T.check(frozen and frozen < 140, "it hovers well before the battle (from update " .. tostring(frozen) .. ")")
local faces = {}
for _, p in ipairs(path) do faces[p.face] = true end
T.check(faces.left and faces.right, "it turns to the side it flies towards")
T.eq(path[1].frame, 0, "first drawing first")
T.eq(path[4].frame, 1, "each drawing held 3 updates")
T.eq(path[13].frame, 0, "4 drawings, then again")
T.eq(Descent.at(0), path[1], "frame 0 is the first update")
T.eq(Descent.at(319), path[160], "frame 319 is the last")
T.eq(Descent.at(9999), path[160], "past the end: the last")
T.eq(Descent.sineWave(0, 0x80), 0, "sin 0 = 0")
T.eq(Descent.sineWave(16, 0x80), 0x80, "sin pi/2 at amplitude $80")
T.eq(Descent.sineWave(48, 0x3a), 256 - 0x3a, "sin 3pi/2 is negative in 8 bits")

-- ------------------------------------------------------------ the drawing
-- A made-up tile set: drawing f's tile t is filled with colour (t % 3) + 1,
-- with the outline colour 3 on its first row.
local bytes = {}
for _ = 0, 3 do
  for t = 0, 3 do
    local c = (t % 3) + 1
    for y = 0, 7 do
      local colour = y == 0 and 3 or c
      local lo = colour % 2 == 1 and 0xff or 0
      local hi = colour >= 2 and 0xff or 0
      bytes[#bytes + 1] = string.char(lo, hi)
    end
  end
end
local set = Art.decode(table.concat(bytes))
T.check(set and set[0] and set[3], "4 drawings decoded")
T.eq(set[0][1 * 16 + 0 + 1], 1, "top-left tile at the top left")
T.eq(set[0][1 * 16 + 8 + 1], 2, "top-right tile at the top right")
T.eq(set[0][9 * 16 + 0 + 1], 3, "bottom-left tile at the bottom left")
T.eq(set[0][9 * 16 + 8 + 1], 1, "bottom-right tile at the bottom right")
T.check(Art.valid(set), "a set with outline and body is a drawing")
T.check(not Art.valid(Art.decode(string.rep("\0", Art.BYTES))), "blank bytes are not")
T.eq(Art.decode("short"), nil, "too few bytes: nothing")
T.eq(Art.fromRom(string.rep("\0", 0x200000), "0123"), nil, "an unknown ROM: nothing")
T.eq(Art.OFFSETS["301899b8087289a6436b0a241fbbb474"], 0x499a2, "Crystal 1.1: SpecialCelebiGFX at $499a2")
local own = Art.own()
T.check(Art.valid(own), "the mod's own drawing is a drawing, 4 of them")
for f = 0, 3 do
  T.eq(#Art.OWN[f], 16, ("own drawing %d: 16 rows"):format(f))
  local wide = true
  for _, row in ipairs(Art.OWN[f]) do wide = wide and #row == 16 and row:match("^[%.123]+$") ~= nil end
  T.check(wide, ("own drawing %d: 16 columns of . 1 2 3"):format(f))
end
T.check(table.concat(Art.OWN[0]) ~= table.concat(Art.OWN[2]), "its wings move")

-- ------------------------------------------------------------ the show
local function vmStub()
  local vm = { writes = {} }
  vm.writeVarFn = function(k, v) vm.writes[#vm.writes + 1] = { k, v } end
  return vm
end
local engineRan = 0
local function original(vm) engineRan = engineRan + 1 vm.armed = true end

local on = true
local show = Show.new({ art = function() return set end, enabled = function() return on end })
local Specials = require("src.script.gen2.Specials")
local block = Specials.block
local parked
Specials.block = function(_, start)
  start(function() parked = "done" end)
  parked = parked or "parked"
  -- The engine would yield here; the test plays the frames itself.
  for _ = 1, Descent.FRAMES do show:tick() end
end
local vm = vmStub()
show:special(original)(vm)
T.eq(engineRan, 1, "the engine's special runs first (the battle type)")
T.check(vm.armed, "its state is kept")
T.eq(parked, "done", "the script waited the 320 frames")
T.eq(show.stats.started, 1, "the descent played once")
T.check(not show:active(), "and is over")

parked = nil
on = false
show:special(original)(vmStub())
T.eq(parked, nil, "CELEBI EVENT off: no wait")
on = true
local bare = Show.new({ art = function() return nil end, enabled = function() return true end })
bare:special(original)(vmStub())
T.eq(parked, nil, "no drawing (no ROM imported): no wait")
T.eq(engineRan, 3, "the engine's special ran each time")
Specials.block = block

-- ------------------------------------------------------------ the manifest
local f = assert(io.open(MOD .. "/manifest.json", "rb"))
local manifest = Json.decode(f:read("*a"))
f:close()
local import = manifest.optional_imports and manifest.optional_imports[1]
T.check(import and import.id == Art.IMPORT, "the ROM is an optional import, id " .. Art.IMPORT)
T.check(not manifest.required_imports, "never required: the mod's own drawing stands in")
for _, md5 in ipairs(import.md5) do
  T.check(Art.OFFSETS[md5] ~= nil, "every ROM the import accepts has its offset (" .. md5 .. ")")
end

-- ------------------------------------------------------------ in the loader
local GameVersion = require("src.core.GameVersion")
local before = GameVersion.get()
GameVersion.set("crystal")
local engineSpecial = Specials.ALL.CelebiShrineEvent
local run = T.sdk.loadMods({ MOD }, { data = T.fixtures.fresh(), generation = 2 })
local entry = run.mods.gleaming_celebi
T.check(entry ~= nil and entry.state == "loaded",
  "the mod loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
T.check(Specials.ALL.CelebiShrineEvent ~= engineSpecial, "CelebiShrineEvent is wrapped")
local exported = run.loader.exports.gleaming_celebi.descent()
T.check(type(exported) == "table" and exported.special, "descent() is exported")
-- No ROM imported here: the mod's own drawing comes down.
local v = vmStub()
local waited = 0
Specials.block = function(_, start)
  start(function() end)
  for _ = 1, Descent.FRAMES do waited = waited + 1 exported:tick() end
end
Specials.ALL.CelebiShrineEvent(v)
Specials.block = block
T.eq(#v.writes, 1, "the engine's battle type is set")
T.eq(waited, Descent.FRAMES, "without the ROM, the descent still plays")
T.eq(run.loader.exports.gleaming_celebi.drawing(), "own", "with the mod's own drawing")
T.check(not exported:active(), "and is over")
run.release()
GameVersion.set(before)

T.finish("gleaming_celebi descent")
