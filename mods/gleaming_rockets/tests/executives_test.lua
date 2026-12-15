-- Gleaming Rockets, executives plan PR 1 (docs/dev/rocket-executives-plan.md):
-- EXECUTIVES, Crystal's four Rocket executives by name and portrait.
-- Checks the names on a class table shaped as the import writes it, both
-- ways; who each story row is; the scenes' speakers; the portrait's
-- colours on a stand-in for LOVE's ImageData; the heists' names.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = dofile(ENGINE .. "/src/link/Json.lua")
local Executives = require("mods.gleaming_rockets.src.Executives")
local Squad = require("mods.gleaming_rockets.src.Squad")
local Teams = require("mods.gleaming_rockets.src.Teams")
local Rotation = require("mods.gleaming_rockets.src.Rotation")

local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "rb"))
local manifest = Json.decode(f:read("*a"), 64 * 1024 * 1024)
f:close()
local order = {}
for _, c in ipairs(manifest.constants.trainerClassOrder) do order[c] = true end

-- ---------------------------------------------------------- who is who

for _, class in ipairs(Executives.CLASSES) do T.check(order[class], class .. " is a Crystal class") end
for _, person in ipairs(Executives.ORDER) do
  local p = Executives.PEOPLE[person]
  T.check(p and order[p.pic], person .. " uses a Crystal picture")
end
local seen = {}
for id, person in pairs(Executives.STORY) do
  T.check(id:match("^EXECUTIVE[MF]_%d$") ~= nil, id .. " is an executive row")
  T.check(Executives.PEOPLE[person] ~= nil, id .. " is one of the four")
  T.eq(Executives.PEOPLE[person].pic, id:match("^(EXECUTIVE[MF])"), id .. " keeps its class's picture")
  seen[person] = true
end
for _, person in ipairs(Executives.ORDER) do T.check(seen[person], person .. " is met in the story") end
T.eq(Executives.STORY.EXECUTIVEM_1, "ARCHER", "the tower's boss is Archer")
T.eq(Executives.STORY.EXECUTIVEF_2, "ARIANA", "the hideout's B2F is Ariana")
for key, person in pairs(Executives.SPEAKERS) do
  T.check(key:match("^%x%x:%x%x%x%x$") ~= nil, key .. " is a text's bank:address")
  T.check(Executives.PEOPLE[person] ~= nil, key .. " is said by one of the four")
end
T.eq(Executives.label("PETREL"), "EXECUTIVE PETREL", "the tab's name")

-- ---------------------------------------------------------- names

local function classes()
  local out = {}
  for _, c in ipairs({ "EXECUTIVEM", "EXECUTIVEF" }) do
    local rows = {}
    for n = 1, (c == "EXECUTIVEM" and 4 or 2) do rows[n] = { id = c .. "_" .. n, name = "EXECUTIVE", party = {} } end
    rows[#rows + 1] = { id = "GLEAMING_ROCKETS_" .. c .. "_1", name = "EXECUTIVE", party = {} }
    out[c] = { name = "ROCKET", index = c == "EXECUTIVEM" and 51 or 55, trainers = rows }
  end
  out.GRUNTM = { name = "ROCKET", trainers = { { id = "GRUNTM_1", name = "GRUNT" } } }
  return out
end

local cs = classes()
Executives.apply(cs, true)
T.eq(cs.EXECUTIVEM.name, "EXECUTIVE", "NAMES: the class reads EXECUTIVE")
T.eq(cs.EXECUTIVEM.trainers[1].name, "ARCHER", "NAMES: the boss is ARCHER")
T.eq(cs.EXECUTIVEM.trainers[3].name, "PETREL", "NAMES: the fake director is PETREL")
T.eq(cs.EXECUTIVEF.trainers[1].name, "ARIANA", "NAMES: the tower's executive is ARIANA")
T.eq(cs.EXECUTIVEM.trainers[5].name, "EXECUTIVE", "a heist's row is left to Install")
T.eq(cs.GRUNTM.name, "ROCKET", "the grunts untouched")
T.eq(Executives.of(Executives.row(cs.EXECUTIVEM, "EXECUTIVEM_2")), "PROTON", "the row of a battle -> Proton")
Executives.apply(cs, false)
T.eq(cs.EXECUTIVEM.name, "ROCKET", "CRYSTAL: Crystal's class name back")
T.eq(cs.EXECUTIVEM.trainers[1].name, "EXECUTIVE", "CRYSTAL: Crystal's name back")
T.eq(Executives.of(cs.EXECUTIVEM.trainers[1]), nil, "CRYSTAL: nobody")

T.eq(Executives.heistName("ARCHER", true), "ARCHER", "a heist's executive by name")
T.eq(Executives.heistName("ARCHER", false), "EXECUTIVE", "CRYSTAL: Crystal's name")
local people = {}
for p = 0, 3 do
  local m = Squad.member(p, 99, 4)
  people[m.person] = true
  T.eq(Executives.PEOPLE[m.person].pic, m.class, m.person .. " in the heists keeps his or her class")
end
for _, person in ipairs(Executives.ORDER) do T.check(people[person], person .. " leads a heist") end

-- ---------------------------------------------------------- heist aces

for person, line in pairs(Executives.SIGNATURE) do
  T.check(Teams.BY_ID[line] ~= nil, person .. "'s signature is one of the lines")
  local rows = Teams.rows(Rotation.hash, 77, true, 40, 8, line)
  local ace = rows[#rows]
  T.eq(ace.species, Teams.stage(Teams.BY_ID[line], ace.level).species, person .. "'s ace is the signature line")
end

-- ---------------------------------------------------------- portraits

local class = { name = "EXECUTIVE" }
Executives.dress(class, "ARCHER")
T.eq(class.pic, "gleaming_rockets/executives/archer.png", "Archer's portrait for his battle")
T.check(class.trueColor == true, "in its own colours")
Executives.dress(class, nil)
T.eq(class.pic, nil, "nobody: Crystal's picture")

T.eq(Executives.shade(1, 1, 1), 0, "white")
T.eq(Executives.shade(2 / 3, 2 / 3, 2 / 3), 1, "light")
T.eq(Executives.shade(1 / 3, 1 / 3, 1 / 3), 2, "dark")
T.eq(Executives.shade(0, 0, 0), 3, "black")

local skin = { 206, 140, 41 }
local function same(a, b) return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
T.check(same(Executives.paint("PROTON", 28, 2, 2, skin), Executives.PEOPLE.PROTON.hair), "Proton's hair green")
T.check(same(Executives.paint("PROTON", 28, 30, 2, skin), Executives.PEOPLE.PROTON.suit), "Proton's suit dark")
T.check(same(Executives.paint("ARCHER", 28, 30, 2, skin), Executives.PEOPLE.ARCHER.suit), "Archer's suit light")
T.check(same(Executives.paint("ARIANA", 20, 12, 2, skin), Executives.PEOPLE.ARIANA.hair), "Ariana's hair red")
T.check(same(Executives.paint("ARIANA", 28, 12, 1, skin), skin), "the skin is the class's light colour")
T.check(not same(Executives.paint("PETREL", 28, 12, 2, skin), Executives.PEOPLE.PETREL.suit),
  "the face's dark shade is no suit")

-- A stand-in for LOVE's ImageData.
local function image(w, h)
  local px = {}
  return {
    getWidth = function() return w end, getHeight = function() return h end,
    getPixel = function(_, x, y) local p = px[y * w + x] or { 1, 1, 1, 1 } return p[1], p[2], p[3], p[4] end,
    setPixel = function(_, x, y, r, g, b, a) px[y * w + x] = { r, g, b, a } end,
  }
end
local src = image(56, 56)
src:setPixel(28, 2, 1 / 3, 1 / 3, 1 / 3, 1)
src:setPixel(28, 40, 0, 0, 0, 1)
local out = Executives.portrait("PETREL", src, skin, image)
local r, g, b = out:getPixel(28, 2)
T.eq(math.floor(r * 255 + 0.5) .. "," .. math.floor(g * 255 + 0.5) .. "," .. math.floor(b * 255 + 0.5),
  "144,88,184", "Petrel's hair purple in the portrait")
r = out:getPixel(28, 40)
T.eq(r, 0, "the outline stays black")
r = out:getPixel(0, 0)
T.check(r > 0.9, "the background stays white")

T.finish("gleaming_rockets executives")
