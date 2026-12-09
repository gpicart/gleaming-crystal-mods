-- The category mark in the battle move box (src/Ui.lua): the three marks'
-- shape, when the mark is drawn and where, through the battle.overlay hook
-- on the engine's real hook chain, with love.graphics stood in for.
package.path = "./?.lua;" .. package.path
local Ui = require("mods.gleaming_split.src.Ui")
local FakeMod = dofile("mods/gleaming_split/tests/FakeMod.lua")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end

-- Each mark is 16x8, uses only the palette's letters, and the three differ.
for name, rows in pairs(Ui.MARKS) do
  check(#rows == 8, "%s has 8 rows", name)
  for i, line in ipairs(rows) do
    check(#line == 16, "%s row %d is 16 pixels", name, i)
    for c in line:gmatch(".") do
      check(c == "." or Ui.COLORS[c] ~= nil, "%s uses an unknown colour %s", name, c)
    end
  end
end
check(table.concat(Ui.MARKS.physical) ~= table.concat(Ui.MARKS.special), "physical and special differ")
check(table.concat(Ui.MARKS.special) ~= table.concat(Ui.MARKS.status), "special and status differ")

-- love.graphics, recording the pixels drawn.
local function newGraphics()
  local G = { pixels = {}, color = { 1, 1, 1, 1 } }
  function G.getColor() return G.color[1], G.color[2], G.color[3], G.color[4] end
  function G.setColor(r, g, b, a) G.color = { r, g, b, a } end
  function G.rectangle(mode, x, y, w, h)
    assert(mode == "fill" and w == 1 and h == 1)
    G.pixels[#G.pixels + 1] = { x = x, y = y, color = G.color }
  end
  return G
end

local G = newGraphics()
_G.love = { graphics = G }

local mod = FakeMod.new()
dofile("mods/gleaming_split/main.lua")(mod)

local data = {
  moves = {
    CRUNCH = { id = "CRUNCH", type = "DARK", power = 80 },
    SHADOW_BALL = { id = "SHADOW_BALL", type = "GHOST", power = 80 },
    GROWL = { id = "GROWL", type = "NORMAL", power = 0 },
    SURF = { id = "SURF", type = "WATER", power = 95 },
  },
  type_chart = { types = {
    DARK = { category = "special" }, GHOST = { category = "physical" },
    NORMAL = { category = "physical" }, WATER = { category = "special" } } },
}
local function state(index, extra)
  local s = {
    phase = "moves", moveIndex = index, game = { data = data },
    battle = { player = {}, moveDisabled = function(_, _, id) return extra and extra.disabled == id end },
    playerMoves = function()
      return { { id = "CRUNCH" }, { id = "SHADOW_BALL" }, { id = "GROWL" }, { id = "SURF" } }
    end,
    bottomUIVisible = function() return not (extra and extra.hidden) end,
  }
  for k, v in pairs(extra or {}) do s[k] = v end
  return s
end
local function draw(s)
  G.pixels = {}
  mod.hooks:call("battle.overlay", function() end, s)
  return G.pixels
end
-- The mark the pixels drew, read back by its fill colours.
local function markOf(pixels)
  if #pixels == 0 then return nil end
  for name, rows in pairs(Ui.MARKS) do
    local count = 0
    for _, line in ipairs(rows) do
      count = count + #line:gsub("%.", "")
    end
    local plate = Ui.COLORS[rows[2]:sub(2, 2)]
    for _, p in ipairs(pixels) do
      if math.floor(p.color[1] * 255 + 0.5) == plate[1] and math.floor(p.color[3] * 255 + 0.5) == plate[3]
          and count == #pixels then
        return name
      end
    end
  end
  return "?"
end

local px = draw(state(1))
check(markOf(px) == "physical", "Crunch shows the physical mark (%s)", tostring(markOf(px)))
local minX, minY, maxX, maxY = 999, 999, -1, -1
for _, p in ipairs(px) do
  minX, minY = math.min(minX, p.x), math.min(minY, p.y)
  maxX, maxY = math.max(maxX, p.x), math.max(maxY, p.y)
end
check(minX == 8 and minY == 88 and maxX == 23 and maxY == 95,
  "the mark fills tiles 1-2 of row 11: %d,%d-%d,%d", minX, minY, maxX, maxY)
check(G.color[1] == 1 and G.color[4] == 1, "the colour is put back")
check(markOf(draw(state(2))) == "special", "Shadow Ball shows the special mark")
check(markOf(draw(state(3))) == "status", "Growl shows the status mark")
check(markOf(draw(state(4))) == "special", "Surf shows the special mark")

-- Not drawn: another phase, the box hidden, a capture screen, a disabled
-- move (Crystal prints "Disabled!" there), no such move, SPLIT off.
check(#draw(state(1, { phase = "menu" })) == 0, "not in the main menu")
check(#draw(state(1, { hidden = true })) == 0, "not while the bottom UI is hidden")
check(#draw(state(1, { captureScreen = "naming" })) == 0, "not on a capture screen")
check(#draw(state(1, { disabled = "CRUNCH" })) == 0, "not on a disabled move")
check(#draw(state(9)) == 0, "not past the last move")
mod.options:set("split", false)
check(#draw(state(1)) == 0, "not with SPLIT off")
mod.options:set("split", true)
check(#draw(state(1)) > 0, "back with SPLIT on")

-- Gleaming Battle draws the move box in 3D with the category on its own
-- tab: no mark in Crystal's box while it says so.
local drawsBox = true
mod.others.gleaming_battle = { drawsMoveBox = function() return drawsBox end }
mod.emit("game.ready")
check(#draw(state(1)) == 0, "not while Gleaming Battle draws the move box")
drawsBox = false
check(#draw(state(1)) > 0, "drawn when it does not (the flat screen, BATTLE HUD CRYSTAL)")
mod.others.gleaming_battle = { drawsMoveBox = function() error("boom") end }
mod.emit("game.ready")
check(#draw(state(1)) > 0, "drawn when its answer fails")

-- The mark for a mod that draws it itself.
local rows, inks = mod.exports.mark("special")
check(rows == Ui.MARKS.special and inks == Ui.COLORS, "exports.mark gives the rows and colours")
check(mod.exports.mark("nothing") == nil, "no mark for no category")

print(("%d checks, %d failed"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
