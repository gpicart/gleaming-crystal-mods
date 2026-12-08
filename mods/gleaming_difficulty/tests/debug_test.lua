-- Gleaming Difficulty's rows in the debug menu (src/Debug.lua), against a
-- small fake of gleaming_debug's API (a mod's tests never use another mod's
-- folder): the boss spread, the boss moves, the boss list and a team's
-- preview as the battle's hook builds it.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local Debug = require("mods.gleaming_difficulty.src.Debug")
local Difficulty = require("mods.gleaming_difficulty.src.Difficulty")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end
local function eq(got, want, what)
  check(got == want, "%s: got %s, want %s", what, tostring(got), tostring(want))
end

-- ------------------------------------------------------------ pure

eq(Debug.pretty("LT_SURGE"), "Lt Surge", "a class id")
eq(Debug.pretty("LT.SURGE"), "Lt.Surge", "a name with a period")
eq(Debug.pretty("PSYCHIC_M"), "Psychic", "Psychic's move id")
eq(Debug.pretty("MINT_BERRY"), "Mint Berry", "an item")
eq(Debug.shareText(0), "None", "no spread")
eq(Debug.shareText(2, 2), "2/3 (2 badges)", "two thirds")
eq(Debug.shareText(3, 8), "Full (8 badges)", "full")

local data = {
  pokemon = { MILTANK = { name = "MILTANK" }, CLEFAIRY = { name = "CLEFAIRY" }, PIDGEY = { name = "PIDGEY" } },
  trainers = { classes = {
    WHITNEY = { index = 3, name = "WHITNEY", trainers = {
      { id = "WHITNEY1", name = "WHITNEY", party = { { species = "CLEFAIRY", level = 18 },
        { species = "MILTANK", level = 20 } } } } },
    YOUNGSTER = { index = 22, name = "YOUNGSTER", trainers = {
      { id = "JOEY1", name = "JOEY", party = { { species = "PIDGEY", level = 4 } } } } },
    RIVAL1 = { index = 9, name = "RIVAL", trainers = {
      { id = "RIVAL1_1_CHIKORITA", name = "?", party = { { species = "PIDGEY", level = 5 } } },
      { id = "RIVAL1_1_CYNDAQUIL", name = "?", party = { { species = "PIDGEY", level = 5 } } } } },
    EXECUTIVEM = { index = 51, name = "EXECUTIVE", trainers = {
      { id = "EXECUTIVEM_1", name = "EXECUTIVE", party = { { species = "PIDGEY", level = 30 } } } } },
    EXECUTIVEF = { index = 52, name = "EXECUTIVE", trainers = {
      { id = "EXECUTIVEF_1", name = "EXECUTIVE", party = { { species = "PIDGEY", level = 30 } } } } },
  } },
}

local bosses = Debug.bosses(data, Difficulty.isBoss)
eq(#bosses, 4, "Whitney, the rival and the two executives; no Youngster")
eq(bosses[1].label, "Whitney", "in the game's class order, a class named as its trainer")
eq(bosses[2].label, "Rival 1", "the rival")
eq(#bosses[2].members, 2, "his two teams")
eq(bosses[2].members[1].name, "1 Chikorita", "told apart by their id")
eq(bosses[3].label .. "/" .. bosses[4].label, "Executive M/Executive F", "the executives told apart")

do
  local rows = Debug.teamRows(data, { { species = "MILTANK", level = 20, item = "MINT_BERRY",
    moves = { { id = "ROLLOUT" }, { id = "PLAY_ROUGH" } },
    statExp = { hp = 6, attack = 252, defense = 0, speed = 252, specialAttack = 0, specialDefense = 0 } } })
  eq(rows[1].label, "Miltank 20", "the Pokemon")
  eq(rows[1].value, "Mint Berry", "its held item")
  eq(rows[2].label, "  Rollout", "its moves under it")
  eq(rows[3].label, "  Play Rough", "all of them")
  eq(rows[4].value, "510", "its EV total")
end

-- ------------------------------------------------------------ the page

local api = { pages = {}, lists = {}, battles = {} }
function api.addPage(page) api.pages[page.id] = page return page end
function api.list(opts) api.lists[#api.lists + 1] = opts return opts end
function api.battle(opts) api.battles[#api.battles + 1] = opts return true end

local share, badges, movesetOn = 2, 2, true
local Trainers = { party = function(_, record)
  local out = {}
  for i, row in ipairs(record.roster) do out[i] = { species = row.species, level = row.level } end
  return out
end }
local hooked = 0
local Runtime = { call = function(name, _, classId, memberId, party)
  eq(name, "trainer.party", "the preview goes through the battle's hook")
  hooked = hooked + 1
  if classId == "WHITNEY" and memberId == "WHITNEY1" then
    party[2].item = "MINT_BERRY"
    party[2].moves = { { id = "DEFENSE_CURL" }, { id = "ROLLOUT" }, { id = "STOMP" }, { id = "PLAY_ROUGH" } }
  end
  return party
end }
local world = {}
function world.trainerParty(_, classIndex, member)
  for id, class in pairs(data.trainers.classes) do
    if class.index == classIndex then
      local row = class.trainers[member]
      return { id = row.id, classId = id, roster = row.party }
    end
  end
end

Debug.register(api, { Trainers = Trainers, Runtime = Runtime, isBoss = Difficulty.isBoss,
  share = function() return share end, badges = function() return badges end,
  movesetOn = function() return movesetOn end })
local page = api.pages.gleaming_difficulty
check(page ~= nil and page.title == "Difficulty", "the Difficulty tab")
local said
local game = { data = data, world = world }
local function ctx() return { game = game, say = function(t) said = t end, touch = function() end } end
local rows = page.rows(ctx())
eq(rows[1].value(), "2/3 (2 badges)", "the boss spread now")
eq(rows[2].value(), "Gleaming", "Moveset's moves")
movesetOn = false
eq(rows[2].value(), "Crystal", "Crystal's moves")

rows[3].action(ctx())
local list = api.lists[#api.lists]
local bossRows = list.rows()
eq(bossRows[1].label, "Whitney", "Whitney first")
eq(bossRows[2].value, "2 battles", "the rival's battles")
list.onPick(bossRows[1], ctx())
local team = api.lists[#api.lists]
local teamRows = team.rows()
eq(teamRows[1].label, "Clefairy 18", "Crystal's lead")
eq(teamRows[3].label, "Miltank 20", "the Miltank")
eq(teamRows[3].value, "Mint Berry", "with the battle's item")
eq(teamRows[7].label, "  Play Rough", "and the battle's moves")
local fight = teamRows[#teamRows]
eq(fight.label, "Fight", "and Fight")
eq(fight.value, "2/3", "with the spread")
check(hooked > 0, "built through the hook")
team.onPick(teamRows[1], ctx())
eq(#api.battles, 0, "A on a Pokemon does nothing")
team.onPick(fight, ctx())
local b = api.battles[#api.battles]
check(b and b.trainer and b.trainer.class == "WHITNEY" and b.trainer.member == 1, "Fight: Whitney's battle")

list.onPick(bossRows[2], ctx())
local members = api.lists[#api.lists]
eq(#members.rows(), 2, "the rival's two teams")
api.battle = function() return nil, "no party" end
team.onPick(fight, ctx())
eq(said, "Cannot fight: no party", "a refused battle says why")

if failures > 0 then
  io.stderr:write(("debug_test: %d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("debug_test: %d checks passed"):format(checks))
