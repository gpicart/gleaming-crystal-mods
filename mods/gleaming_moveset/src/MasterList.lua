-- The moves Gleaming House's Tutor Master teaches (docs/dev/polished-
-- tutors-plan.md, PR 3), as Gleaming Crystal's Tutor Master
-- (gpicart/gleaming-crystal, cart/runtime/TutorMaster.lua MOVES): Polished
-- Crystal 3.2.3's 31 tutor moves but Skill Swap (the owner's pick), then
-- Gleaming's five, each opened by one leader's badge (or the Hall of Fame).
-- Twelve of them are Crystal TMs here; who learns each is the species'
-- `tmhm` (src/Machines.lua, src/TmItems.lua).
--
-- One rule more than Gleaming's: a move opens only once the power rule
-- (Places.powerCap) lets it be had, so the Tutor Master never gives a move
-- earlier than a TM or a tutor of the world would.
--
-- Pure.
local MasterList = {}

MasterList.HOF = "HALL_OF_FAME"

-- Leader -> { region, badge, position } (Places.badges' arguments).
MasterList.LEADERS = {
  FALKNER = { "johto", "ZEPHYR", 1 }, BUGSY = { "johto", "HIVE", 2 }, WHITNEY = { "johto", "PLAIN", 3 },
  MORTY = { "johto", "FOG", 4 }, JASMINE = { "johto", "MINERAL", 5 }, CHUCK = { "johto", "STORM", 6 },
  PRYCE = { "johto", "GLACIER", 7 }, CLAIR = { "johto", "RISING", 8 },
  BROCK = { "kanto", "BOULDER", 1 }, MISTY = { "kanto", "CASCADE", 2 }, SURGE = { "kanto", "THUNDER", 3 },
  ERIKA = { "kanto", "RAINBOW", 4 }, JANINE = { "kanto", "SOUL", 5 }, SABRINA = { "kanto", "MARSH", 6 },
  BLAINE = { "kanto", "VOLCANO", 7 }, BLUE = { "kanto", "EARTH", 8 },
}

-- Gleaming's order and leaders.
MasterList.ROWS = {
  { move = "SLEEP_TALK", leader = "FALKNER" },
  { move = "HEADBUTT", leader = "BUGSY" },
  { move = "PAY_DAY", leader = "WHITNEY" },
  { move = "HYPER_VOICE", leader = "WHITNEY" },
  { move = "BATON_PASS", leader = "WHITNEY" },
  { move = "CHARM", leader = "WHITNEY" },
  { move = "FIRE_PUNCH", leader = "WHITNEY" },
  { move = "ICE_PUNCH", leader = "WHITNEY" },
  { move = "THUNDERPUNCH", leader = "WHITNEY" },
  { move = "DEFENSE_CURL", leader = "MORTY" },
  { move = "EARTH_POWER", leader = "MORTY" },
  { move = "KNOCK_OFF", leader = "JASMINE" },
  { move = "TRICK", leader = "JASMINE" },
  { move = "ICY_WIND", leader = "JASMINE" },
  { move = "SEED_BOMB", leader = "CHUCK" },
  { move = "AGILITY", leader = "PRYCE" },
  { move = "ROLLOUT", leader = "CLAIR" },
  { move = "SEISMIC_TOSS", leader = "BROCK" },
  { move = "IRON_HEAD", leader = "MISTY" },
  { move = "AQUA_TAIL", leader = "MISTY" },
  { move = "ZAP_CANNON", leader = "MISTY" },
  { move = "SWAGGER", leader = "ERIKA" },
  { move = "COUNTER", leader = "ERIKA" },
  { move = "TRICK_ROOM", leader = "ERIKA" },
  { move = "ZEN_HEADBUTT", leader = "SABRINA" },
  { move = "DOUBLE_EDGE", leader = "JANINE" },
  { move = "SUCKER_PUNCH", leader = "JANINE" },
  { move = "DREAM_EATER", leader = "BLUE" },
  { move = "BODY_SLAM", leader = MasterList.HOF },
  { move = "ENDURE", leader = MasterList.HOF },
  -- Gleaming's own five (cart/runtime/teachables/New.lua).
  { move = "SIGNAL_BEAM", leader = "BUGSY" },
  { move = "DUAL_CHOP", leader = "CLAIR" },
  { move = "DRACO_METEOR", leader = "CLAIR" },
  { move = "VACUUM_WAVE", leader = "CHUCK" },
  { move = "LAVA_PLUME", leader = "BLAINE" },
}

-- Whether `leader`'s badge is held: `has` is Places.badges(save), `hof`
-- the Hall of Fame entered.
function MasterList.beaten(leader, has, hof)
  if leader == MasterList.HOF then return hof == true end
  local b = MasterList.LEADERS[leader]
  return b ~= nil and has ~= nil and has(b[1], b[2], b[3]) == true
end

-- The rows in order, each { move, leader, open }: open when its leader is
-- beaten and `power(move) <= cap` (cap: Places.powerCap of the Johto
-- badges).
function MasterList.rows(has, hof, power, cap)
  local out = {}
  for i, r in ipairs(MasterList.ROWS) do
    local open = MasterList.beaten(r.leader, has, hof) and ((power and power(r.move) or 0) <= (cap or math.huge))
    out[i] = { move = r.move, leader = r.leader, open = open }
  end
  return out
end

return MasterList
