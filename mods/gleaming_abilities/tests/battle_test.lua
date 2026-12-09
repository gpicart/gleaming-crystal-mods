-- Gleaming Abilities, PR 2 (docs/dev/abilities-plan.md): the battle's
-- line and the first rules, on the engine's own battle (Battle.new) with
-- the mod loaded by gen1recomp's loader (tests/modkit):
--
--   * Intimidate at the start (the faster first, after the send-outs on the
--     screen) and on a switch-in, through Crystal's stat rules (Mist);
--     Inner Focus keeps the Attack; a Substitute stops it;
--   * Overgrow, Blaze, Torrent and Swarm: half again as hard at a third of
--     the HP, only with their type, silently;
--   * ABILITIES OFF: nothing.
-- And the summary page's writes (SummaryPage.placements).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local SummaryPage = require("mods.gleaming_abilities.src.SummaryPage")
local FirstRules = require("mods.gleaming_abilities.src.FirstRules")

local MOD = "mods/gleaming_abilities"

local function species(id, index, types, speed)
  return {
    id = id, index = index, name = id,
    baseStats = { hp = 80, attack = 80, defense = 80, speed = speed, specialAttack = 80, specialDefense = 80 },
    types = types, catchRate = 45, baseExp = 100, growthRate = "GROWTH_SLOW",
    genderRatio = 127, levelMoves = {}, evolutions = {},
  }
end

local data = {
  pokemon = {
    growthRates = { GROWTH_SLOW = { numerator = 5, denominator = 4, squared = 0, linear = 0, constant = 0 } },
    GYARADOS = species("GYARADOS", 130, { "WATER", "FLYING" }, 81),
    SNUBBULL = species("SNUBBULL", 209, { "FAIRY", "FAIRY" }, 30),
    GIRAFARIG = species("GIRAFARIG", 203, { "NORMAL", "PSYCHIC_TYPE" }, 85),
    DRAGONITE = species("DRAGONITE", 149, { "DRAGON", "FLYING" }, 80),
    CYNDAQUIL = species("CYNDAQUIL", 155, { "FIRE", "FIRE" }, 65),
    PIDGEY = species("PIDGEY", 16, { "NORMAL", "FLYING" }, 56),
  },
  moves = {
    TACKLE = { id = "TACKLE", name = "TACKLE", power = 35, type = "NORMAL", accuracy = 100, pp = 35,
      effect = "EFFECT_NORMAL_HIT" },
    EMBER = { id = "EMBER", name = "EMBER", power = 40, type = "FIRE", accuracy = 100, pp = 25,
      effect = "EFFECT_NORMAL_HIT" },
  },
  text = require("tests.gen2_battle_text_fixture")(),
  type_chart = { battleRules = require("tests.gen2_battle_rules_fixture")(),
    types = {
      NORMAL = { id = "NORMAL", index = 0, category = "physical" },
      FIRE = { id = "FIRE", index = 20, category = "special" },
    }, matchups = {} },
  items = {},
}

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_abilities
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local ab = run.loader.exports.gleaming_abilities
T.check(type(ab.active) == "function" and type(ab.onShown) == "function", "active and onShown are exported")
for _, id in ipairs({ "INTIMIDATE", "OVERGROW", "BLAZE", "TORRENT", "SWARM" }) do
  T.eq(ab.works(id), true, id .. " works")
end
T.eq(ab.works("NOT_AN_ABILITY"), false, "an unknown id does not work")

local EVEN = { attack = 15, defense = 15, speed = 15, special = 15 }  -- slot 1
local function mon(id, level, slot)
  local m = Mon.new(data, id, level, { dvs = EVEN })
  m.hp = m.maxHp
  m.abilitySlot = slot or 1
  m.moves = { { id = "TACKLE", pp = 35 }, { id = "EMBER", pp = 25 } }
  return m
end

local function texts(battle)
  local out = {}
  for _, e in ipairs(battle:takeEvents()) do
    if e.text then out[#out + 1] = (e.text:gsub("\n", " ")) end
  end
  return table.concat(out, " | ")
end

local function newBattle(party, wild)
  return Battle.new({ data = data, party = party, wild = wild,
    save = { player = { id = 1, badges = {} } },
    random = function(n) return (n or 1) > 1 and 1 or 0 end })
end

local shownCalls = {}
ab.onShown(function(_, m, id) shownCalls[#shownCalls + 1] = m.species .. ":" .. id end)

-- Intimidate at the start: the faster first.
do
  local gy = mon("GYARADOS", 30)
  local sn = mon("SNUBBULL", 30)
  local b = newBattle({ gy }, sn)
  T.eq(b.stages.enemy.attack, -1, "the player's Intimidate drops the foe's Attack")
  T.eq(b.stages.player.attack, -1, "and the foe's drops the player's")
  local t = texts(b)
  local mine = t:find("GYARADOS's Intimidate!", 1, true)
  local theirs = t:find("SNUBBULL's Intimidate!", 1, true)
  T.check(mine and theirs and mine < theirs, "the faster (Gyarados) first: " .. t)
  T.check(t:find("Enemy SNUBBULL's", 1, true) ~= nil, "the foe's line says Enemy")
  T.eq(table.concat(shownCalls, ","), "GYARADOS:INTIMIDATE,SNUBBULL:INTIMIDATE", "onShown heard both")
end

-- A slower Intimidate still goes second.
do
  local sn = mon("SNUBBULL", 30)
  local gy = mon("GYARADOS", 30)
  local b = newBattle({ sn }, gy)
  local t = texts(b)
  local foe = t:find("Enemy GYARADOS's Intimidate!", 1, true)
  local own = t:find("SNUBBULL's Intimidate!", 1, true)
  T.check(foe and own and foe < own, "the faster foe goes first: " .. t)
end

-- Inner Focus (Dragonite's first slot) keeps its Attack.
do
  local b = newBattle({ mon("GYARADOS", 30) }, mon("DRAGONITE", 30))
  T.eq(b.stages.enemy.attack, 0, "Inner Focus: no drop")
  local t = texts(b)
  T.check(t:find("Inner Focus!", 1, true) and t:find("Its ATTACK was not lowered!", 1, true),
    "Inner Focus says so: " .. t)
end

-- Mist stops it (Crystal's own rule), a Substitute too.
do
  local b = newBattle({ mon("PIDGEY", 30) }, mon("PIDGEY", 30))
  b:takeEvents()
  local gy = mon("GYARADOS", 30)
  b.player = gy
  b:volatile(b.enemy).mist = true
  FirstRules.entry(b, gy, ab.active, require("mods.gleaming_abilities.src.Announce"), ab.name)
  T.eq(b.stages.enemy.attack, 0, "Mist stops Intimidate")
  b:volatile(b.enemy).mist = nil
  b:volatile(b.enemy).substitute = 20
  FirstRules.entry(b, gy, ab.active, require("mods.gleaming_abilities.src.Announce"), ab.name)
  T.eq(b.stages.enemy.attack, 0, "a Substitute stops it")
  b:volatile(b.enemy).substitute = 0
  FirstRules.entry(b, gy, ab.active, require("mods.gleaming_abilities.src.Announce"), ab.name)
  T.eq(b.stages.enemy.attack, -1, "nothing in the way: -1")
end

-- On a switch-in (the engine's battle.battler_switched).
do
  local b = newBattle({ mon("PIDGEY", 30), mon("GYARADOS", 30) }, mon("PIDGEY", 30))
  b:takeEvents()
  T.eq(b.stages.enemy.attack, 0, "no Intimidate on the field yet")
  T.check(b:switch(2) ~= false, "switch to Gyarados")
  T.eq(b.stages.enemy.attack, -1, "Intimidate on the switch-in")
  T.check(texts(b):find("GYARADOS's Intimidate!", 1, true) ~= nil, "with its line")
end

-- A trainer's or wild Pokemon with no slot reads its DVs' (EVEN = slot 1).
do
  local sn = Mon.new(data, "SNUBBULL", 30, { dvs = EVEN })
  sn.hp = sn.maxHp
  T.eq(ab.active(nil, sn), "INTIMIDATE", "a slotless Snubbull: Intimidate")
  local runAway = mon("SNUBBULL", 30, 2)
  T.eq(ab.active(nil, runAway), "RUN_AWAY", "slot 2: Run Away")
  local b = newBattle({ mon("PIDGEY", 30) }, runAway)
  T.eq(b.stages.player.attack, 0, "Run Away does nothing at the start")
  T.eq(texts(b):find("Run Away", 1, true), nil, "and says nothing")
end

-- The pinch abilities.
local function hit(user, target, moveId)
  local b = newBattle({ user }, target)
  b:takeEvents()
  local def = data.moves[moveId]
  return (b:hitOnce(user, target, def, { moveId = moveId, calculateOnly = true, noVariation = true }))
end
do
  local cy, pd = mon("CYNDAQUIL", 30), mon("PIDGEY", 30)
  local full = hit(cy, pd, "EMBER")
  cy.hp = math.floor(cy.maxHp / 3)
  local low = hit(cy, pd, "EMBER")
  T.check(low > full, ("Blaze: Ember at a third of HP hits harder (%d > %d)"):format(low, full))
  local tackleLow = hit(cy, pd, "TACKLE")
  cy.hp = cy.maxHp
  T.eq(hit(cy, pd, "TACKLE"), tackleLow, "but not Tackle")
  cy.hp = math.floor(cy.maxHp / 3) + 1
  T.eq(hit(cy, pd, "EMBER"), full, "above a third: no boost")
end

-- ABILITIES OFF: nothing at all.
do
  run.loader.modOptions.gleaming_abilities = run.loader.modOptions.gleaming_abilities or {}
  run.loader.modOptions.gleaming_abilities.abilities = false
  T.eq(ab.on(), false, "(OFF)")
  local b = newBattle({ mon("GYARADOS", 30) }, mon("SNUBBULL", 30))
  T.eq(b.stages.enemy.attack .. "/" .. b.stages.player.attack, "0/0", "OFF: no Intimidate")
  T.eq(texts(b):find("Intimidate", 1, true), nil, "and no line")
  T.eq(ab.active(b, b.player), nil, "active is nil")
  local cy, pd = mon("CYNDAQUIL", 30), mon("PIDGEY", 30)
  local full = hit(cy, pd, "EMBER")
  cy.hp = math.floor(cy.maxHp / 3)
  T.eq(hit(cy, pd, "EMBER"), full, "OFF: no Blaze")
  run.loader.modOptions.gleaming_abilities.abilities = true
end

-- The summary page's writes.
do
  local gy = mon("GYARADOS", 30)
  local function at(list, x, y)
    for _, e in ipairs(list) do if e.x == x and e.y == y then return e.text end end
  end
  local list = SummaryPage.placements(ab, gy)
  T.eq(at(list, 0, 8), "ABILITY", "the label")
  T.eq(at(list, 1, 10), "Intimidate", "the name, mixed case")
  T.eq(at(list, 1, 12), "Lowers the foe's", "the line's first row")
  T.eq(at(list, 1, 13), "Attack on entry.", "and its second")
  T.eq(at(list, 14, 8), nil, "not hidden")
  T.eq(at(list, 1, 16), nil, "it works: no note")
  gy.abilitySlot = 3
  list = SummaryPage.placements(ab, gy)
  T.eq(at(list, 14, 8), "HIDDEN", "the hidden slot says so")
  T.eq(at(list, 1, 10), "Moxie", "Moxie")
  T.eq(at(list, 1, 16), nil, "Moxie works (wave 4): no note")
  list = SummaryPage.placements(ab, { species = "MEOWTH", abilitySlot = 1, level = 30, dvs = EVEN })
  T.eq(at(list, 1, 16), nil, "Pickup works (outside battle): no note")
  ab.Abilities.WORKS.PICKUP = nil
  list = SummaryPage.placements(ab, { species = "MEOWTH", abilitySlot = 1, level = 30, dvs = EVEN })
  T.eq(at(list, 1, 16), "Not in effect yet.", "a rule not coded says so")
  ab.Abilities.WORKS.PICKUP = true
  T.eq(SummaryPage.placements(ab, { species = "TESTMON" }), nil, "a species it does not know: no page")
  -- Every line fits: two rows of 18, every name in 18 columns.
  local bad = {}
  for _, id in ipairs(ab.Abilities.ORDER) do
    local rows = ab.Abilities.rows(ab.text(id), ab.Abilities.ROW)
    if #rows > ab.Abilities.ROWS or #ab.name(id) > 18 then bad[#bad + 1] = id end
  end
  T.eq(table.concat(bad, " "), "", "every ability's name and line fit the page")
  -- Whether the page is there.
  local menu = { mon = gy }
  T.eq(SummaryPage.active(ab, nil, menu), true, "the page is there on Crystal's summary")
  T.eq(SummaryPage.active(ab, { summaryOn = function() return true end }, menu), false,
    "not with gleaming_party's GLEAMING summary")
  T.eq(SummaryPage.active(ab, { summaryOn = function() return false end }, menu), true,
    "but with its CRYSTAL one")
  T.eq(SummaryPage.active(ab, nil, { mon = { isEgg = true } }), false, "not on an Egg")
end

run.release()
T.finish("gleaming_abilities battle")
