-- Gleaming Difficulty with Gleaming Abilities (docs/dev/abilities-plan.md,
-- gleaming_abilities PR 13): the bosses' abilities (src/teams/
-- abilities.lua).  Every species of a written team and of ULTRA's extras
-- has one; Teams.giveAbilities writes the slot through the exports' list and
-- setSlot (a stand-in here: a mod's tests use only its own folder).  That
-- each ability is the species' own is tools/boss_report.sh's, with Gleaming
-- Abilities installed.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local Teams = require("mods.gleaming_difficulty.src.Teams")
local Johto = require("mods.gleaming_difficulty.src.teams.johto")
local League = require("mods.gleaming_difficulty.src.teams.league")
local Ultra = require("mods.gleaming_difficulty.src.teams.ultra")
local Abilities = require("mods.gleaming_difficulty.src.teams.abilities")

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

-- Every written species has an ability, and nothing else is listed.
local used = {}
for _, wave in ipairs({ Johto, League, Ultra }) do
  for key, rows in pairs(wave) do
    for i, row in ipairs(rows) do
      used[row.species] = true
      check(type(Abilities[row.species]) == "string", "%s row %d: %s has an ability", key, i, row.species)
    end
  end
end
for species, id in pairs(Abilities) do
  check(used[species], "%s (%s) is in a written team", species, id)
  check(type(id) == "string" and id:match("^[A-Z_]+$") ~= nil, "%s: an ability id (%s)", species, tostring(id))
end

-- giveAbilities: the slot whose ability is the table's; only written rows.
Teams.registerAbilities(Abilities)
local lists = {
  ALAKAZAM = { "SYNCHRONIZE", "INNER_FOCUS", "MAGIC_GUARD" },
  GYARADOS = { "INTIMIDATE", "INTIMIDATE", "MOXIE" },
  STEELIX = { "ROCK_HEAD", "STURDY", "SHEER_FORCE" },
}
local ab = {
  list = function(species) return lists[species] end,
  setSlot = function(mon, slot) mon.abilitySlot = slot return true end,
}
local row = {}
local party = {
  { species = "ALAKAZAM", gleamingTeamRow = row },
  { species = "GYARADOS", gleamingTeamRow = row },
  { species = "STEELIX", gleamingTeamRow = row },
  { species = "STEELIX" },
  { species = "UNLISTED", gleamingTeamRow = row },
}
eq(Teams.giveAbilities(party, ab), 3, "three slots written")
eq(party[1].abilitySlot, 3, "Alakazam: Magic Guard, the hidden one")
eq(party[2].abilitySlot, 1, "Gyarados: Intimidate, the first slot that has it")
eq(party[3].abilitySlot, 2, "Steelix: Sturdy")
eq(party[4].abilitySlot, nil, "a Crystal row (not written) keeps the trainer rule")
eq(party[5].abilitySlot, nil, "a species not listed keeps the trainer rule")
eq(Teams.giveAbilities(party, nil), 0, "without Gleaming Abilities: nothing")

if failures > 0 then
  io.stderr:write(("teams_abilities_test: %d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("teams_abilities_test: %d checks passed"):format(checks))
