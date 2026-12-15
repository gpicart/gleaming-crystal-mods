-- Gleaming EVs: Mr. Efficient (src/Efficient.lua), Gleaming Crystal's EV
-- man in Goldenrod's Pokemon Center: his talk on a stand-in for the engine,
-- his lines, the editor's rules (src/EffortView.lua) and his place on the
-- map with the mod loaded by gen1recomp's loader (tests/modkit).  The real
-- game is the driver's (tests/drivers/mr_efficient.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Efficient = require("mods.gleaming_evs.src.Efficient")
local EffortView = require("mods.gleaming_evs.src.EffortView")
local Goldenrod = require("mods.gleaming_evs.src.Goldenrod")

local MOD = "mods/gleaming_evs"

local function evs(hp, atk, def, spe, spa, spd)
  return { hp = hp, attack = atk, defense = def, speed = spe, specialAttack = spa, specialDefense = spd }
end

-- A stand-in for the engine: the player's answers, money, what was said.
local function env(opts)
  local e = { said = {}, asked = {}, money_ = opts.money or 3000, paid = 0 }
  local answers = opts.answers or {}
  e.say = function(text) e.said[#e.said + 1] = text end
  e.yesNo = function(text)
    e.asked[#e.asked + 1] = text
    local a = table.remove(answers, 1)
    return a == nil and true or a
  end
  e.scope = opts.scope
  e.price = opts.price
  e.money = function() return e.money_ end
  e.pay = function(n) e.money_ = e.money_ - n e.paid = e.paid + n end
  e.pickMon = function() return opts.mon end
  e.get = function(m) return EffortView.copy(m.evs) end
  e.edit = function(_, current) e.edited = current return opts.edit end
  e.set = function(m, new) m.evs = new end
  e.name = function() return "TYPHLOSION" end
  return e
end
local function mon() return { evs = evs(0, 0, 0, 0, 0, 0) } end

do
  local m = mon()
  local e = env({ mon = m, edit = evs(0, 252, 0, 252, 0, 4) })
  T.eq(Efficient.talk(e), "set", "YES, a Pokemon, new EVs, YES: set")
  T.eq(m.evs.attack .. "/" .. m.evs.speed .. "/" .. m.evs.specialDefense, "252/252/4", "the EVs written")
  T.eq(e.paid, 500, "¥500 taken")
  T.check(e.asked[1]:find("¥500", 1, true) ~= nil, "he says the price")
  T.eq(e.said[#e.said], "Done! TYPHLOSION\nis all set.", "and he is done")
end
do
  local m = mon()
  local e = env({ mon = m, edit = nil })
  T.eq(Efficient.talk(e), "same", "the editor left with nothing changed")
  T.eq(e.paid, 0, "no charge")
  T.eq(e.said[#e.said], Efficient.TEXT.none, "nothing changed, so no charge")
  local c = env({ mon = m, edit = evs(4, 0, 0, 0, 0, 0), answers = { true, false } })
  T.eq(Efficient.talk(c), "same", "NO at the confirmation")
  T.eq(c.paid .. "/" .. m.evs.hp, "0/0", "nothing paid, nothing written")
end
do
  T.eq(Efficient.talk(env({ mon = mon(), answers = { false } })), "no", "NO to his offer")
  T.eq(Efficient.talk(env({ mon = nil })), "no", "B on the party menu")
  T.eq(Efficient.talk(env({ mon = { isEgg = true, evs = evs(0, 0, 0, 0, 0, 0) } })), "egg", "an Egg is refused")
  local poor = env({ mon = mon(), money = 499 })
  T.eq(Efficient.talk(poor), "poor", "¥499: not enough")
  T.eq(Efficient.talk(env({ mon = mon(), scope = function() return false end })), "scope",
    "no STAT SCOPE yet (Gleaming Unlocks)")
  local casual = env({ mon = mon(), edit = evs(4, 0, 0, 0, 0, 0), price = function(n) return n / 5 end })
  Efficient.talk(casual)
  T.eq(casual.paid, 100, "CASUAL's price")
end

-- He is there with CASUAL and Whitney's badge only; his own call.
do
  local Call = require("mods.gleaming_evs.src.Call")
  T.check(Efficient.open({ player = { badges = { PLAINBADGE = true } } }, true), "CASUAL and the PLAINBADGE")
  T.check(not Efficient.open({ player = { badges = { PLAINBADGE = true } } }, false), "no CASUAL: not there")
  T.check(not Efficient.open({ player = { badges = {} } }, true), "no PLAINBADGE: not there")
  T.eq(Efficient.PALETTE, 12, "painted red (PAL_NPC_PINK)")
  T.eq(Call.who(function(k) return k == "elm" end, { kris = 31 }).key, "elm", "Elm without Kris")
  for _, key in ipairs({ "kris", "elm" }) do
    for l in (Call.LINES[key]:gsub("[\f\v]", "\n") .. "\n"):gmatch("(.-)\n") do
      T.check(#l:gsub("\195\169", "e"):gsub("{PLAYER}", "PLAYERNAME") <= 18, "the call's line fits: " .. l)
    end
  end
end

-- Every line fits Crystal's text box: 18 glyphs (the yen sign and an accented e are one).
for key in pairs(Efficient.TEXT) do
  local filled = Efficient.line(key, { PRICE = "500", NAME = "TYPHLOSION" })
  for l in (filled:gsub("[\f\v]", "\n") .. "\n"):gmatch("(.-)\n") do
    local n = #l:gsub("\195\169", "e"):gsub("\194\165", "Y")
    T.check(n <= 18, "the line fits: " .. l)
  end
end

-- The editor's rules (the same as Gleaming House's EFFORT).
do
  local e = evs(0, 252, 0, 0, 0, 0)
  T.eq(EffortView.change(e, 1, "right").hp, 4, "right adds 4")
  T.eq(EffortView.change(e, 2, "right").attack, 252, "never past 252")
  T.eq(EffortView.change(evs(252, 252, 6, 0, 0, 0), 4, "right").speed, 0, "never past 510")
  T.eq(EffortView.change(e, 2, "select").attack, 0, "SELECT to 0")
end

-- ---------------------------------------------------------- the mod

local data = T.fixtures.fresh()
data.items = data.items or {}
data.items.CALCIUM = data.items.CALCIUM
  or { id = "CALCIUM", name = "CALCIUM", price = 9800, pocket = "ITEM", index = 39 }
data.gen2Maps = data.gen2Maps or {}
data.gen2Maps.GOLDENROD_POKECENTER_1F = { id = "GOLDENROD_POKECENTER_1F", objects = {} }
data.gen2Sprites = data.gen2Sprites or {}
data.gen2Sprites.SPRITE_GENTLEMAN = {}

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_evs
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
T.eq(Efficient.NPC.x .. "," .. Efficient.NPC.y, "9,3", "his cell: the right wall, above the Hyper Trainer")
T.eq(Goldenrod.SCRIPT, "gleaming_evs:mr_efficient", "his script")
run.release()
T.finish("gleaming_evs mr. efficient")
