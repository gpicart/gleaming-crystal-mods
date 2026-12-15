-- Gleaming House's Tutor Master list (src/MasterList.lua,
-- docs/dev/polished-tutors-plan.md PR 3): Gleaming's 35 moves, each open
-- with its leader's badge (or the Hall of Fame) and the power rule.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local MasterList = require("mods.gleaming_moveset.src.MasterList")
local Places = require("mods.gleaming_moveset.src.Places")
local Machines = require("mods.gleaming_moveset.src.Machines")

-- The table.
T.eq(#MasterList.ROWS, 35, "Polished's 30 and Gleaming's five")
local seen = {}
for _, r in ipairs(MasterList.ROWS) do
  T.check(not seen[r.move], "once: " .. r.move)
  seen[r.move] = true
  T.check(r.leader == MasterList.HOF or MasterList.LEADERS[r.leader] ~= nil, "a known leader: " .. r.leader)
end
T.check(not seen.SKILL_SWAP, "no Skill Swap (the owner's pick)")
for _, move in ipairs(Machines.TUTORS) do
  T.check(seen[move], "every tutor move of the mod: " .. move)
end

-- Badges from a save, as Places.badges reads them.
local function save(johto, kanto, hof)
  local p = { badges = {}, kantoBadges = {} }
  for i = 1, johto or 0 do p.badges[i] = true end
  for i = 1, kanto or 0 do p.kantoBadges[i] = true end
  return { player = p, hallOfFame = hof and { count = 1 } or nil }
end
local POWER = { HYPER_VOICE = 90, EARTH_POWER = 90, KNOCK_OFF = 65, IRON_HEAD = 80, AQUA_TAIL = 90,
  SEED_BOMB = 80, DRACO_METEOR = 130, DUAL_CHOP = 80, LAVA_PLUME = 80, VACUUM_WAVE = 40, SLEEP_TALK = 0,
  PAY_DAY = 40, BODY_SLAM = 85 }
local function power(move) return POWER[move] or 0 end
local function openSet(s)
  local has = Places.badges(s)
  local out = {}
  for _, r in ipairs(MasterList.rows(has, s.hallOfFame ~= nil, power, Places.powerCap(Places.johtoCount(has)))) do
    if r.open then out[r.move] = true end
  end
  return out
end

local none = openSet(save(0))
T.check(next(none) == nil, "nothing without badges")
local one = openSet(save(1))
T.check(one.SLEEP_TALK and not one.HEADBUTT, "Falkner's badge: Sleep Talk")
local three = openSet(save(3))
T.check(three.PAY_DAY and three.CHARM and not three.HYPER_VOICE, "Whitney's: Hyper Voice waits for the power rule")
local five = openSet(save(5))
T.check(five.KNOCK_OFF and not five.EARTH_POWER, "five: Knock Off, Earth Power (90) still waits")
local eight = openSet(save(8))
T.check(eight.HYPER_VOICE and eight.EARTH_POWER and eight.DRACO_METEOR and eight.VACUUM_WAVE,
  "eight Johto: every Johto leader's move")
T.check(not eight.SEISMIC_TOSS and not eight.BODY_SLAM, "no Kanto move, no Hall of Fame move")
local all = openSet(save(8, 8, true))
for _, r in ipairs(MasterList.ROWS) do T.check(all[r.move], "all badges and the Hall: " .. r.move) end

T.check(MasterList.beaten(MasterList.HOF, nil, true), "the Hall of Fame")
T.check(not MasterList.beaten("NOBODY", function() return true end, true), "an unknown leader is never beaten")

T.finish("gleaming_moveset master list")
