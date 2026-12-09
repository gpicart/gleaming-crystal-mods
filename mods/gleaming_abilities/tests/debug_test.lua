-- Gleaming Abilities pull request 10: the debug menu's rows
-- (src/Debug.lua), with gleaming_debug's API faked.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Debug = require("mods.gleaming_abilities.src.Debug")
local Species = require("mods.gleaming_abilities.src.Species")
local Abilities = require("mods.gleaming_abilities.src.Abilities")
local Slot = require("mods.gleaming_abilities.src.Slot")

-- The mod's exports, as main.lua builds them (the parts used here).
local A = {
  list = function(sp) return Species.list(sp) end,
  name = Abilities.name,
  works = function(id) return id ~= "PICKUP" end,
  setSlot = function(mon, slot) return Slot.set(mon, slot) end,
  of = function(mon)
    local slot = Slot.get(mon)
    return Species.ability(mon.species, slot), slot
  end,
}

-- The slots.
do
  local rows = Debug.slotRows(A, "SCYTHER")
  T.eq(#rows, 3, "Scyther: three slots")
  T.eq(rows[1].label .. "/" .. rows[2].label .. "/" .. rows[3].label, "Swarm/Technician/Steadfast", "their names")
  T.eq(rows[3].value, "Hidden", "the third is the hidden one")
  T.eq(#Debug.slotRows(A, "NOT_A_MON"), 0, "an unknown species: none")
  local meowth = Debug.slotRows(A, "MEOWTH")
  local pickup
  for _, r in ipairs(meowth) do if r.id == "PICKUP" then pickup = r end end
  T.check(pickup and pickup.works == false, "a rule still to come is marked")
end

-- Every ability some species has, by name, halves A-M and N-Z.
do
  local species = {}
  for id in pairs(Species.BY_SPECIES) do species[#species + 1] = id end
  table.sort(species)
  local all = Debug.abilityRows(A, species)
  local a, b = Debug.abilityRows(A, species, 1), Debug.abilityRows(A, species, 2)
  T.eq(#a + #b, #all, "the two halves make the whole")
  T.check(#all >= 120 and #all <= #Abilities.ORDER, "about every ability (" .. #all .. ")")
  for i = 2, #all do
    if all[i - 1].name > all[i].name then T.check(false, "sorted by name") break end
  end
  for _, r in ipairs(a) do
    if r.name:sub(1, 1):upper() > "M" then T.check(false, "A-M only: " .. r.name) break end
  end
  for _, r in ipairs(all) do
    local list = Species.list(r.species)
    if not (list and list[r.slot] == r.id) then T.check(false, "the species has it in that slot: " .. r.id) break end
  end
  T.eq(Debug.codedText(A, { "PICKUP", "STATIC", "BLAZE" }), "2/3", "how many are coded")
end

-- The pages, on a fake debug API.
do
  local added, page, listed, battled = {}, nil, nil, nil
  local api = {
    monRow = function(r) added[#added + 1] = r end,
    addPage = function(p) page = p return p end,
    list = function(opts) listed = opts return opts end,
    battle = function(opts) battled = opts return true end,
  }
  Debug.register(api, A, { ids = Abilities.ORDER, species = { "PIKACHU", "SCYTHER" } })
  T.eq(#added, 1, "one row for the party editor")
  T.eq(added[1].after, "Shiny", "after Shiny")
  local mon = { species = "SCYTHER", abilitySlot = 3 }
  T.eq(added[1].value(mon), "Steadfast (H)", "its value, the hidden one marked")
  T.eq(page.id, "gleaming_abilities", "the tab's id")
  local said
  local ctx = { game = { save = { party = { mon } }, data = { pokemon = {} } }, say = function(t) said = t end,
    touch = function() end, close = function() end }
  local rows = page.rows(ctx)
  T.eq(rows[1].label .. "," .. rows[2].label .. "," .. rows[3].label, "Lead's ability,Fight an ability,Coded",
    "the tab's rows")
  rows[1].action(ctx)
  T.eq(listed and listed.title, "Ability", "Lead's ability opens the slots")
  local slotRows = listed.rows()
  T.eq(slotRows[3].colour, Debug.GREEN, "the slot it has is green")
  listed.onPick(slotRows[2], ctx)
  T.eq(mon.abilitySlot, 2, "A writes the slot")
  rows[2].action(ctx)
  local fights = listed.rows(2)
  local static
  for _, r in ipairs(fights) do if r.label == "Static" then static = r end end
  T.check(static and static.species == "PIKACHU", "Static's first species")
  mon.level = 33
  listed.onPick(static, ctx)
  T.check(battled and battled.wild.species == "PIKACHU" and battled.wild.level == 33 and battled.keepParty,
    "a wild one at the lead's level, the party kept")
  local wild = { species = "PIKACHU" }
  battled.wild.edit(wild)
  T.eq(wild.abilitySlot, static.slot, "in the ability's slot")
  T.eq(said, nil, "nothing failed")
end

T.finish("gleaming_abilities debug")
