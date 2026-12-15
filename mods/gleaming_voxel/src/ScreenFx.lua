-- Whole-screen move effects in the 3D battle of Gmarc's Gen 2 Voxel Mod
-- (docs/dev/voxel-anims-plan.md, pull request 2): shakes, flashes, fades
-- and waves.  A port of the Gleaming Crystal cartridge's
-- compat/VoxelScreenFx.lua, without its Polished-only pink tint.
--
-- A Gen 2 move animation moves and recolours the WHOLE Game Boy screen
-- through its background registers: a scroll (`bg.scx`, `bg.scy`: the
-- screen shakes) and a palette byte (`bg.bgp`: the screen flashes or
-- fades).  WHIRLPOOL and PSYCHIC also give every scanline of the field its
-- own scroll (a wave over rows $00-$5e or $5f).  In 2D the engine's
-- BattleAnimView.present puts the whole battle panel through them.  In the
-- voxel mod's 3D battle, `present` is called once per side with only that
-- side's picture (lib/GoldBattle.lua sideTexture), so the registers acted
-- inside each Pokemon's card: the Pokemon shook in its card, turned black
-- on a dark fade, and the field got nothing.
--
-- Here, on a frame with such an effect, the finished 3D canvas is drawn
-- through a shader of this mod's (offset, wave bands, flash): the voxel
-- mod's GoldBattle.render is wrapped to know the frame, and its
-- CanvasOrientation.draw to draw the canvas.  The cards are drawn without
-- the whole-screen part meanwhile (a wrap of the engine's
-- BattleAnimView.present hands them a runner with a filtered `bg`), so a
-- Pokemon never moves twice and keeps its own colours.  The HUD and the
-- text box are drawn after the 3D picture and stay still.  No change to
-- the voxel mod or the engine; with the mod's functions not as expected,
-- or a shader that does not compile, nothing changes (one log line).
local ScreenFx = {}

-- rBGP at rest: %11100100.
ScreenFx.IDENTITY = 0xe4
-- A full flash of a whole monitor is much harsher than of a 160 by 144
-- panel: the strongest flash stops at this much (plan, decision 2).
ScreenFx.FLASH_MAX = 0.7

local function signed(value)
  value = (value or 0) % 256
  return value < 0x80 and value or value - 256
end

-- The shade an rBGP byte gives colour `index` (0 to 3).
function ScreenFx.shade(byte, index)
  return math.floor(byte / (4 ^ index)) % 4
end

-- What a palette byte does to the whole picture: nil at rest, else
-- { kind = "invert" | "white" | "black", strength = 0..FLASH_MAX }.
-- A byte that puts colour 0 darker than colour 3 is an inversion
-- (FLASH_INVERTED's %00011011), by how far apart the two ends land; any
-- other byte darkens or lightens by its mean shade against the identity
-- (the engine's BattleAnimView.palVeil: FLASH_WHITE's $00 is full white,
-- BLACK_HUES' steps darken, WHITE_HUES' lighten).
function ScreenFx.flash(byte)
  if byte == nil or byte == ScreenFx.IDENTITY then return nil end
  local s0, s3 = ScreenFx.shade(byte, 0), ScreenFx.shade(byte, 3)
  if s0 > s3 then
    return { kind = "invert", strength = (s0 - s3) / 3 * ScreenFx.FLASH_MAX }
  end
  local sum = 0
  for index = 0, 3 do sum = sum + ScreenFx.shade(byte, index) end
  local veil = (sum - 6) / 6
  if veil == 0 then return nil end
  return { kind = veil > 0 and "black" or "white", strength = math.abs(veil) * ScreenFx.FLASH_MAX }
end

-- CYCLE_BGPALS_INVERTED (Confuse Ray, Psybeam, Outrage, ...) rotates rBGP
-- through three bytes that all put colour 0 at black: on the Game Boy the
-- white field turns black while the Pokemon's colours rotate.  Read as
-- flashes, the three strobe the whole 3D picture (the cartridge's
-- playtest, 2026-11-25), so the picture takes no flash while it runs.  The
-- cards keep their colours at rest, except for the moves in ROTATE, where
-- the rotation is the effect itself and nothing lands on the picture
-- (plan, decision 7).
ScreenFx.CYCLING = "BATTLE_BG_EFFECT_CYCLE_BGPALS_INVERTED"
ScreenFx.ROTATE = { CONFUSE_RAY = true }
function ScreenFx.cycling(bg)
  local effects = type(bg) == "table" and bg.effects
  if type(effects) ~= "table" then return false end
  for _, st in pairs(effects) do
    if type(st) == "table" and st.func == ScreenFx.CYCLING then return true end
  end
  return false
end

-- The scanline window covers the whole battle field (WHIRLPOOL's $00-$5e,
-- PSYCHIC's $00-$5f), not one battler's rows ($2f-$5e or $00-$36, which
-- stay in that battler's card).
ScreenFx.WHOLE_END = 0x5e
function ScreenFx.wholeWindow(bg)
  return (bg.lcdc == "SCX" or bg.lcdc == "SCY") and (bg.lyStart or 0) == 0
    and (bg.lyEnd or 0) >= ScreenFx.WHOLE_END
end

-- Each scanline's own move, without the whole-screen scroll (dx, dy carry
-- that), or nil when no row moves.  `scanlines` is the engine's
-- BattleAnimView.scanlines.
function ScreenFx.rows(bg, scanlines)
  if not ScreenFx.wholeWindow(bg) then return nil end
  local scy = signed(bg.scy)
  local rows, any = {}, false
  for row = 0, 143 do rows[row] = { 0, 0 } end
  for _, line in ipairs(scanlines(bg)) do
    local rdx, rdy = line.dx or 0, -((line.src or line.dest) - line.dest - scy)
    if line.dest >= 0 and line.dest <= 143 then
      rows[line.dest] = { rdx, rdy }
      if rdx ~= 0 or rdy ~= 0 then any = true end
    end
  end
  return any and rows or nil
end

-- What the animation `runner` does to the whole screen this frame, or nil
-- (most frames of most moves).  Love-free.  The answer:
--   dx, dy   where the picture moves, in GB pixels (-SCX, -SCY, as the
--            engine's present draws the panel)
--   flash    ScreenFx.flash of rBGP
--   rows     a whole-screen wave: [0..143] = { dx, dy } per GB scanline,
--            on top of dx and dy
--   cycling  "rotate" or "rest" while CYCLE_BGPALS_INVERTED runs
function ScreenFx.read(runner, scanlines)
  local bg = type(runner) == "table" and runner.bg
  if type(bg) ~= "table" then return nil end
  local dx, dy = -signed(bg.scx), -signed(bg.scy)
  local cycling = ScreenFx.cycling(bg)
  local flash = not cycling and ScreenFx.flash(bg.bgp) or nil
  local rows = scanlines and ScreenFx.rows(bg, scanlines) or nil
  if dx == 0 and dy == 0 and not flash and not rows and not cycling then return nil end
  if cycling then cycling = ScreenFx.ROTATE[tostring(runner.animId)] and "rotate" or "rest" end
  return { dx = dx, dy = dy, flash = flash, rows = rows, cycling = cycling or nil }
end

-- The runner the cards are drawn with while the 3D picture takes `fx`:
-- the same runner seen through a `bg` with no scroll and rBGP at rest (the
-- real one while CYCLE_BGPALS_INVERTED runs for a move in ROTATE), and
-- without a whole-screen wave.  The runner itself is untouched (the
-- animation's logic reads the real registers).  Effects on one battler
-- (its own window of rows) stay in its card (plan, decision 5).
function ScreenFx.cardRunner(runner, fx)
  if not fx or type(runner) ~= "table" or type(runner.bg) ~= "table" then return runner end
  local bgp = fx.cycling == "rotate" and runner.bg.bgp or ScreenFx.IDENTITY
  local bg = setmetatable({ scx = 0, scy = 0, bgp = bgp }, { __index = runner.bg })
  if fx.rows then bg.lcdc = false end
  return setmetatable({ bg = bg }, { __index = runner })
end

-- The shader's values for `fx`.  `scale` is one GB pixel in window pixels
-- (Chrome.fitScale), `winW`/`winH` the window, `mirrored` the voxel mod's
-- CanvasOrientation.mirrors() (the canvas drawn upside down: a move down is
-- a move up in texture space), `panelY` the top of the GB panel in the
-- window (Chrome.fitOrigin): scanline r is the band panelY + r * scale.
function ScreenFx.uniforms(fx, scale, winW, winH, mirrored, panelY)
  local u = { offset = { 0, 0 }, invert = 0, veil = 0, waves = 0, panel = { 0, 1 },
    rowScale = { 0, 0 }, mirrored = mirrored and 1 or 0 }
  if winW and winW > 0 and winH and winH > 0 then
    local oy = fx.dy * scale / winH
    u.offset = { fx.dx * scale / winW, mirrored and -oy or oy }
    if fx.rows then
      u.waves = 1
      u.panel = { (panelY or 0) / winH, 144 * scale / winH }
      u.rowScale = { scale / winW, (mirrored and -scale or scale) / winH }
    end
  end
  local f = fx.flash
  if f and f.kind == "invert" then u.invert = f.strength
  elseif f and f.kind == "white" then u.veil = -f.strength
  elseif f and f.kind == "black" then u.veil = f.strength end
  return u
end

-- With a wave, each GB scanline's band moves by its row's own offset too
-- (bands, not a smooth sine: decision 4), read from a 144 by 1 texture
-- (red = dx + 128, green = dy + 128).  The texel `offset` away is clamped:
-- a shake repeats the border pixel rather than showing a bar (decision 6).
-- Then the inversion and the fade (veil > 0 towards black, < 0 towards
-- white).  The canvas holds premultiplied colour.
ScreenFx.SHADER = [[
extern vec2 offset;
extern float invert;
extern float veil;
extern float waves;
extern Image rows;
extern vec2 panel;
extern vec2 rowScale;
extern float mirrored;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec2 off = offset;
  if (waves > 0.0) {
    float y = mirrored > 0.0 ? 1.0 - tc.y : tc.y;
    float v = (y - panel.x) / panel.y;
    if (v >= 0.0 && v < 1.0) {
      vec4 r = Texel(rows, vec2((floor(v * 144.0) + 0.5) / 144.0, 0.5));
      off += vec2(floor(r.r * 255.0 + 0.5) - 128.0, floor(r.g * 255.0 + 0.5) - 128.0) * rowScale;
    }
  }
  vec4 c = Texel(tex, clamp(tc - off, vec2(0.0), vec2(1.0)));
  vec3 rgb = c.rgb;
  rgb = mix(rgb, vec3(c.a) - rgb, invert);
  if (veil > 0.0) { rgb = rgb * (1.0 - veil); }
  else { rgb = mix(rgb, vec3(c.a), -veil); }
  return vec4(rgb, c.a) * color;
}
]]

-- Counts for the driver: frames the 3D picture took an effect, cards drawn
-- with the filtered runner, the last frame's fx.
ScreenFx.state = { frames = 0, cardFrames = 0 }

local shader
local function getShader(log)
  if shader ~= nil then return shader or nil end
  local ok, made = pcall(love.graphics.newShader, ScreenFx.SHADER)
  if ok then shader = made
  else
    shader = false
    if log then log("whole-screen move effects off (the shader: %s)", tostring(made)) end
  end
  return shader or nil
end

local rowData, rowImage
local function rowsImage(rows)
  if not rowData then rowData = love.image.newImageData(144, 1, "rgba8") end
  local function byte(v) return math.max(0, math.min(255, (v or 0) + 128)) / 255 end
  for row = 0, 143 do
    local r = rows and rows[row] or { 0, 0 }
    rowData:setPixel(row, 0, byte(r[1]), byte(r[2]), 0, 1)
  end
  if rowImage then rowImage:replacePixels(rowData)
  else
    rowImage = love.graphics.newImage(rowData)
    rowImage:setFilter("nearest", "nearest")
  end
  return rowImage
end

local function send(s, u, rows)
  s:send("waves", u.waves)
  if u.waves > 0 then
    s:send("rows", rowsImage(rows))
    s:send("panel", u.panel)
    s:send("rowScale", u.rowScale)
    s:send("mirrored", u.mirrored)
  end
  s:send("offset", u.offset)
  s:send("invert", u.invert)
  s:send("veil", u.veil)
end

-- `V` is the voxel mod's library (exports.lib, V.require); `on()` says
-- whether BATTLE FX is FULL; `log(fmt, ...)` one line; `Patch` this mod's;
-- `BattleAnimView` and `Chrome` the engine's (a test gives its own).
-- Returns true when installed, else false and why.
function ScreenFx.install(V, on, log, Patch, BattleAnimView, Chrome)
  if type(V) ~= "table" or type(V.require) ~= "function" then return false, "the voxel mod has no library" end
  local okB, GoldBattle = pcall(V.require, "GoldBattle")
  local okO, Orientation = pcall(V.require, "CanvasOrientation")
  if not (okB and okO and type(GoldBattle) == "table" and type(Orientation) == "table"
      and type(GoldBattle.render) == "function" and type(Orientation.draw) == "function") then
    return false, "the voxel mod's GoldBattle or CanvasOrientation is not as in 1.0.19"
  end
  BattleAnimView = BattleAnimView or require("src.ui.gen2.BattleAnimView")
  Chrome = Chrome or require("src.ui.gen2.Chrome")
  if type(BattleAnimView.present) ~= "function" then return false, "the engine's BattleAnimView.present is missing" end
  local state = ScreenFx.state

  local fresh = Patch.wrap(GoldBattle, "render", "gleaming_voxel.screenfx", function(render, s, winW, winH, ...)
    local fx
    if on() and getShader(log) then
      local okRead, read = pcall(ScreenFx.read, s and s.anim, BattleAnimView.scanlines)
      fx = okRead and read or nil
    end
    local before = state.frame
    state.frame = fx and { fx = fx, winW = winW, winH = winH } or nil
    local ok, a, b = pcall(render, s, winW, winH, ...)
    state.frame = before
    if not ok then error(a, 0) end
    return a, b
  end)
  if not fresh then return false, "already on" end

  Patch.wrap(Orientation, "draw", "gleaming_voxel.screenfx", function(draw, canvas, x, y, sx, sy, ...)
    local frame = state.frame
    local s = frame and getShader(log)
    if not s then return draw(canvas, x, y, sx, sy, ...) end
    state.frame = nil  -- the 3D picture only: one draw per battle frame
    local G = love.graphics
    local mirrored = type(Orientation.mirrors) == "function" and Orientation.mirrors() or false
    local okScale, scale = pcall(Chrome.fitScale, frame.winW, frame.winH)
    scale = okScale and scale or 1
    local okOrigin, _, panelY = pcall(Chrome.fitOrigin, frame.winW, frame.winH, scale)
    local u = ScreenFx.uniforms(frame.fx, scale, frame.winW, frame.winH, mirrored,
      okOrigin and panelY or 0)
    local previous = G.getShader()
    local ok, err = pcall(function()
      send(s, u, frame.fx.rows)
      G.setShader(s)
      draw(canvas, x, y, sx, sy)
    end)
    G.setShader(previous)
    if not ok then error(err, 0) end
    state.frames = state.frames + 1
    state.last = frame.fx
  end)

  Patch.wrap(BattleAnimView, "present", "gleaming_voxel.screenfx", function(present, self, runner, ...)
    local frame = state.frame
    if frame and runner then
      state.cardFrames = state.cardFrames + 1
      return present(self, ScreenFx.cardRunner(runner, frame.fx), ...)
    end
    return present(self, runner, ...)
  end)
  return true
end

return ScreenFx
