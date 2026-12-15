-- Gleaming Voxel: whole-screen move effects in 3D (src/ScreenFx.lua,
-- docs/dev/voxel-anims-plan.md PR 2).  What a frame's registers do to the
-- whole picture, the filtered runner the cards get, the shader's values,
-- and the wraps of the voxel mod's draw on stand-in tables, with their
-- fall back.  The real game with the voxel mod is the driver's
-- (tests/drivers/screenfx3d.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Fx = require("mods.gleaming_voxel.src.ScreenFx")
local Patch = require("mods.gleaming_voxel.src.Patch")

local function near(a, b, label) T.check(math.abs(a - b) < 1e-6, ("%s (%s ~ %s)"):format(label, a, b)) end
-- dc(c3, c2, c1, c0) as the engine's BgEffects builds a palette byte.
local function dc(a, b, c, d) return a * 64 + b * 16 + c * 4 + d end
local function bg(t)
  local r = { scx = 0, scy = 0, bgp = 0xe4, lyStart = 0, lyEnd = 0, lyBackup = {} }
  for k, v in pairs(t or {}) do r[k] = v end
  return r
end
local M = Fx.FLASH_MAX

-- flash
T.eq(dc(3, 2, 1, 0), Fx.IDENTITY, "dc builds the identity")
T.eq(Fx.flash(0xe4), nil, "rBGP at rest: nothing")
T.eq(Fx.flash(nil), nil, "no byte: nothing")
local f = Fx.flash(dc(0, 1, 2, 3))
T.eq(f.kind, "invert", "FLASH_INVERTED's byte inverts")
near(f.strength, M, "a full inversion at the softened maximum")
f = Fx.flash(dc(0, 0, 0, 0))
T.eq(f.kind, "white", "FLASH_WHITE's $00 goes white")
near(f.strength, M, "all the way (softened)")
T.eq(Fx.flash(0xff).kind, "black", "$ff goes black")
f = Fx.flash(dc(3, 2, 0, 0))
T.eq(f.kind, "white", "WHITE_HUES' first step lightens")
near(f.strength, M / 6, "by a sixth")
T.eq(Fx.flash(dc(3, 3, 2, 0)).kind, "black", "BLACK_HUES' step darkens")

-- read
T.eq(Fx.read(nil), nil, "no runner")
T.eq(Fx.read({}), nil, "a runner without bg")
T.eq(Fx.read({ bg = bg() }), nil, "a plain frame: nothing (most frames of most moves)")
local r = Fx.read({ bg = bg({ scx = 2 }) })
T.eq(r.dx, -2, "SCX 2 moves the picture 2 left")
T.eq(r.dy, 0, "and not up or down")
T.eq(Fx.read({ bg = bg({ scy = 0xfe }) }).dy, 2, "SCY -2 moves it 2 down")
r = Fx.read({ bg = bg({ bgp = dc(0, 1, 2, 3) }) })
T.eq(r.flash.kind, "invert", "a flash frame")
T.eq(r.dx, 0, "with no shake")
T.eq(r.tint, nil, "no tint: that was the cartridge's Polished palette")
T.eq(Fx.read({ bg = bg({ lcdc = "SCY", lyStart = 0x2f, lyEnd = 0x5e, lyBackup = { [0x30] = 4 } }) }), nil,
  "a one-battler window (Withdraw over the player's rows): nil")

-- cardRunner
local real = { bg = bg({ scx = 3, scy = 1, bgp = 0, lcdc = "SCY", lyStart = 0x2f, lyEnd = 0x5e }), turn = 1 }
local fx = Fx.read(real)
local card = Fx.cardRunner(real, fx)
T.eq(card.bg.scx, 0, "the card: no scroll")
T.eq(card.bg.scy, 0, "the card: no vertical scroll")
T.eq(card.bg.bgp, 0xe4, "the card: rBGP at rest, so the Pokemon keep their colours")
T.eq(card.bg.lcdc, "SCY", "the card keeps the one-battler window")
T.eq(card.bg.lyStart, 0x2f, "and its rows")
T.eq(card.turn, 1, "the rest is the runner's")
T.eq(real.bg.scx, 3, "the runner itself untouched")
T.eq(real.bg.bgp, 0, "its rBGP untouched")
T.eq(Fx.cardRunner(real, nil), real, "no fx: the runner itself")

-- CYCLE_BGPALS_INVERTED: no flash on the picture; Confuse Ray's cards
-- rotate, the others' stay at rest.
local function cyclingBg(t)
  local b = bg(t)
  b.effects = { { func = nil }, { func = "BATTLE_BG_EFFECT_CYCLE_OBPALS_GRAY_AND_YELLOW" }, { func = Fx.CYCLING } }
  return b
end
T.eq(Fx.cycling(cyclingBg()), true, "the cycling effect is seen in the pool")
T.eq(Fx.cycling(bg()), false, "a pool without effects: not cycling")
for _, byte in ipairs({ dc(0, 1, 2, 3), dc(1, 2, 0, 3), dc(2, 0, 1, 3) }) do
  local cr = Fx.read({ bg = cyclingBg({ bgp = byte }), animId = "CONFUSE_RAY" })
  T.eq(cr.flash, nil, ("cycling %02x: no flash on the 3D picture"):format(byte))
end
local cyc = { bg = cyclingBg({ bgp = dc(1, 2, 0, 3), scx = 2 }), animId = "CONFUSE_RAY" }
local cfx = Fx.read(cyc)
T.eq(cfx.cycling, "rotate", "Confuse Ray: the cards rotate")
T.eq(cfx.dx, -2, "cycling with a shake: the shake stays")
T.eq(Fx.cardRunner(cyc, cfx).bg.bgp, dc(1, 2, 0, 3), "Confuse Ray: the card keeps the real rBGP")
T.eq(Fx.cardRunner(cyc, cfx).bg.scx, 0, "and still drops the shake")
local psy = { bg = cyclingBg({ bgp = dc(2, 0, 1, 3) }), animId = "PSYBEAM" }
local pfx = Fx.read(psy)
T.eq(pfx.cycling, "rest", "Psybeam: the cards stay at rest")
T.eq(Fx.cardRunner(psy, pfx).bg.bgp, 0xe4, "Psybeam: the card at rBGP at rest")

-- The waves, through the engine's own scanline walk.
local BattleAnimView = require("src.ui.gen2.BattleAnimView")
local scan = BattleAnimView.scanlines
local whirl = bg({ lcdc = "SCY", lyStart = 0, lyEnd = 0x5e, lyBackup = {} })
for row = 0, 0x5d do whirl.lyBackup[row] = (row % 4 == 0) and 2 or ((row % 4 == 2) and 0xfe or 0) end
T.eq(Fx.wholeWindow(whirl), true, "WHIRLPOOL's window is the whole field")
T.eq(Fx.wholeWindow(bg({ lcdc = "SCY", lyStart = 0x2f, lyEnd = 0x5e })), false, "the player's rows are not")
T.eq(Fx.wholeWindow(bg({ lcdc = "SCX", lyStart = 0, lyEnd = 0x36 })), false, "the foe's rows are not")
T.eq(Fx.wholeWindow(bg({ lcdc = "BGP", lyStart = 0, lyEnd = 0x5f })), false, "a palette window is not a wave")
r = Fx.read({ bg = whirl }, scan)
T.check(r ~= nil and r.rows ~= nil, "a whole-screen wave answers rows")
T.eq(r.rows[1][2], -2, "row 1 shows the row 2 below it: the band moves up 2")
T.eq(r.rows[3][2], 2, "row 3 shows the row 2 above: down 2")
T.eq(r.rows[2][2], 0, "row 2 stays")
T.eq(r.rows[0x60][2], 0, "the text box's rows stay")
T.eq(r.rows[1][1], 0, "a vertical wave moves no row sideways")
r = Fx.read({ bg = bg({ lcdc = "SCX", lyStart = 0, lyEnd = 0x5f, lyBackup = { [4] = 3 } }) }, scan)
T.eq(r.rows[5][1], -3, "PSYCHIC: SCX 3 on a row moves its band 3 left")
T.eq(Fx.read({ bg = bg({ lcdc = "SCY", lyStart = 0, lyEnd = 0x5e }) }, scan), nil, "a whole window at rest: nil")
T.eq(Fx.read({ bg = bg({ lcdc = "SCY", lyStart = 0x2f, lyEnd = 0x5e, lyBackup = { [0x30] = 4 } }) }, scan), nil,
  "a one-battler wave stays in its card: nil")
card = Fx.cardRunner({ bg = whirl }, Fx.read({ bg = whirl }, scan))
T.eq(card.bg.lcdc, false, "the card drops a whole-screen wave")
T.eq(whirl.lcdc, "SCY", "the runner keeps it")

-- uniforms
local u = Fx.uniforms({ dx = -2, dy = 1 }, 5, 1280, 720, false)
near(u.offset[1], -10 / 1280, "x offset in texture units")
near(u.offset[2], 5 / 720, "y offset in texture units")
T.check(Fx.uniforms({ dx = 0, dy = 1 }, 5, 1280, 720, true).offset[2] < 0, "mirrored canvas: y flips")
T.eq(Fx.uniforms({ dx = 0, dy = 0, flash = { kind = "white", strength = 0.5 } }, 5, 1280, 720).veil, -0.5,
  "white is a negative veil")
T.eq(Fx.uniforms({ dx = 0, dy = 0, flash = { kind = "black", strength = 0.5 } }, 5, 1280, 720).veil, 0.5,
  "black a positive one")
T.eq(Fx.uniforms({ dx = 0, dy = 0, flash = { kind = "invert", strength = 0.7 } }, 5, 1280, 720).invert, 0.7,
  "inversion")
u = Fx.uniforms({ dx = 0, dy = 0, rows = {} }, 5, 1024, 768, false, 24)
T.eq(u.waves, 1, "waves on")
near(u.panel[1], 24 / 768, "the panel's top")
near(u.panel[2], 720 / 768, "the panel's height")
near(u.rowScale[2], 5 / 768, "a GB pixel in texture units")
T.eq(Fx.uniforms({ dx = 0, dy = 0 }, 5, 1024, 768, false, 24).waves, 0, "no rows, no waves")

-- install: the fall back.
local okInstall, why = Fx.install({ require = function() error("no such module") end }, function() return true end,
  nil, Patch, { present = function() end }, {})
T.eq(okInstall, false, "the voxel mod's modules missing: not installed")
T.check(type(why) == "string", "with a reason for the log line")
T.eq((Fx.install(nil, function() return true end, nil, Patch)), false, "no library: not installed")

-- A stand-in love.graphics for the draw.
local shaderSet, sent = {}, {}
local fakeShader = { send = function(_, name, ...) sent[name] = { ... } end }
local rowsSent
love = { graphics = {
  newShader = function() return fakeShader end,
  getShader = function() return nil end,
  setShader = function(s) shaderSet[#shaderSet + 1] = s or "none" end,
  newImage = function() rowsSent = true; return { setFilter = function() end, replacePixels = function() end } end,
}, image = { newImageData = function() return { setPixel = function() end } end } }
local drawn, presented = {}, {}
local Orientation = { draw = function(canvas) drawn[#drawn + 1] = canvas end, mirrors = function() return false end }
local GoldBattle = {}
local View = { scanlines = scan }
View.present = function(_, runner) presented[#presented + 1] = runner end
GoldBattle.render = function(s)
  View.present(View, s.anim)
  Orientation.draw("canvas", 0, 0, 1, 1)
  Orientation.draw("hud", 0, 0, 1, 1)
  return true
end
local libs = { GoldBattle = GoldBattle, CanvasOrientation = Orientation }
local V = { require = function(name) return libs[name] end }
local full = true
local Chrome = { fitScale = function() return 5 end, fitOrigin = function() return 0, 24 end }
T.eq((Fx.install(V, function() return full end, nil, Patch, View, Chrome)), true, "installs")
T.eq((Fx.install(V, function() return full end, nil, Patch, View, Chrome)), false, "only once")

local shaking = { bg = bg({ scx = 2 }) }
GoldBattle.render({ anim = shaking }, 1280, 720)
T.eq(drawn[#drawn - 1], "canvas", "the 3D picture is drawn")
T.eq(shaderSet[1], fakeShader, "through this mod's shader")
T.eq(shaderSet[2], "none", "and the shader is put back")
T.eq(#shaderSet, 2, "only the first draw of the frame (the 3D picture) takes it")
near(sent.offset[1][1], -10 / 1280, "the shake's offset sent (SCX 2: the picture 2 GB px left)")
T.eq(presented[#presented].bg.scx, 0, "the card got the filtered runner")
T.eq(Fx.state.frames, 1, "one frame drawn with the effect")

GoldBattle.render({ anim = { bg = whirl } }, 1024, 768)
T.eq(rowsSent, true, "a wave frame sends the row texture")
T.eq(presented[#presented].bg.lcdc, false, "and its card has no window")

local quiet = { bg = bg() }
GoldBattle.render({ anim = quiet }, 1280, 720)
T.eq(#shaderSet, 4, "a plain frame: the voxel mod's own draw")
T.eq(presented[#presented], quiet, "and the card gets the runner itself")

full = false
GoldBattle.render({ anim = shaking }, 1280, 720)
T.eq(#shaderSet, 4, "CARDS ONLY: the voxel mod's own draw")
T.eq(presented[#presented], shaking, "and the effect stays in the card")
T.eq(Fx.state.frame, nil, "nothing left over after the render")

View.present(View, shaking)
T.eq(presented[#presented], shaking, "present outside the voxel mod's render: untouched")

T.finish("gleaming_voxel screenfx")
