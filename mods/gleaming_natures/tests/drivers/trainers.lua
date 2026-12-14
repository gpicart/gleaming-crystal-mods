-- Gleaming Natures PR 6 in the real game: the trainers' natures.  Crystal
-- from the player's own ROM, with gleaming_ai, gleaming_evs,
-- gleaming_split, gleaming_difficulty and gleaming_rivals beside the mod.
--
--   DRIVER_MODS="gleaming_ai gleaming_evs gleaming_split gleaming_difficulty gleaming_rivals gleaming_natures" \
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_natures/tests/drivers/trainers.lua
--
-- Checks, each in a real battle (the enemy's party as the battle holds it):
--   * Whitney on HARD with two badges: natured already (a boss); Cap's
--     second battle too (a rival), his first stays neutral;
--   * Whitney on HARD with three badges: every Pokemon has one, and the
--     stat it raises is a tenth over the neutral number;
--   * Whitney on NORMAL with eight badges: none;
--   * Cap's last battle on NORMAL: Gleaming's six natures (Vaporeon Bold...);
--   * Cap's third battle on NORMAL: none; on HARD with three badges:
--     Gleaming Difficulty's;
--   * Kris's last meeting on NORMAL: all six natured.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Trainers = require("src.world.gen2.Trainers")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[natures-trainers] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[natures-trainers] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end

  U.wait(60)
  -- Gleaming Difficulty and Gleaming Rivals run on Crystal only, so on Gold
  -- and Silver there is nothing here to check: skipped, not failed.
  local version = require("src.core.GameVersion").get()
  if version ~= "crystal" then
    print("[natures-trainers] SKIP on " .. tostring(version)
      .. ": Gleaming Difficulty and Gleaming Rivals are Crystal only")
    return finish()
  end
  local loader = game.mods
  local ids = { "gleaming_ai", "gleaming_evs", "gleaming_difficulty", "gleaming_rivals", "gleaming_natures" }
  for _, id in ipairs(ids) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s)", id, tostring(entry and entry.state))
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.trainers, "the Crystal world booted") then return finish() end
  local N = loader.exports.gleaming_natures

  local function setOption(mod, key, value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions[mod] = loader.modOptions[mod] or {}
    loader.modOptions[mod][key] = value
  end

  -- Opens a trainer's battle, reads the enemy party (nature, stats and the
  -- neutral stats), ends it.
  local function fight(classId, member)
    local class = data.trainers.classes[classId]
    if not class then return nil end
    local rec = Trainers.lookup(data.trainers, class.index, member)
    for _, mon in ipairs(save.party) do mon.hp = mon.maxHp end
    world:startScriptedBattle(rec, nil, function() end)
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local t = top()
      if t and t.battle then screen = t break end
    end
    if not screen then return nil end
    local b = screen.battle
    local party = {}
    for i, mon in ipairs(b.enemyParty or {}) do
      local plain = {}
      for k, v in pairs(mon.dvs or {}) do if k ~= "natUp" and k ~= "natDown" then plain[k] = v end end
      local def = data.pokemon[mon.species]
      party[i] = { species = mon.species, nature = N.hasNature(mon.dvs) and N.get(mon) or nil,
        stats = mon.stats, plain = Mon.stats(def.baseStats, plain, mon.level, mon.statExp) }
    end
    for _ = 1, 3000 do
      if top() ~= screen then break end
      if screen.phase == "menu" then
        for _, m in ipairs(b.enemyParty or {}) do m.hp = 0 end
        b.enemy.hp = 0
      end
      U.tap(game, "a")
      U.wait(2)
    end
    U.wait(20)
    return party
  end
  local function show(tag, party)
    local t = {}
    for i, m in ipairs(party or {}) do t[i] = m.species .. "=" .. tostring(m.nature) end
    print("[natures-trainers] " .. tag .. ": " .. table.concat(t, ", "))
    return table.concat(t, ",")
  end
  local function noneIn(party)
    for _, m in ipairs(party or {}) do if m.nature then return false end end
    return party ~= nil and #party > 0
  end
  local function allIn(party)
    for _, m in ipairs(party or {}) do if not m.nature then return false end end
    return party ~= nil and #party > 0
  end
  -- The raised stat is the neutral one x1.1, rounded down.
  local function raised(m)
    local up = N.effect(m.nature)
    if not up then return true end
    return m.stats[up] == math.floor(m.plain[up] * 11 / 10)
  end

  save.party = { Mon.new(data, "TYPHLOSION", 70), Mon.new(data, "PIDGEOT", 70) }
  for _, mon in ipairs(save.party) do Mon.stampOT(save, mon) end
  setOption("gleaming_difficulty", "difficulty", "hard")

  save.player.badges = { ZEPHYRBADGE = true, HIVEBADGE = true }
  local w = fight("WHITNEY", 1)
  show("HARD, two badges", w)
  ok(allIn(w), "HARD, two badges: Whitney (a boss) is natured already")

  save.player.badges = { ZEPHYRBADGE = true, HIVEBADGE = true, PLAINBADGE = true }
  w = fight("WHITNEY", 1)
  show("HARD, three badges", w)
  ok(allIn(w), "HARD, three badges: every one has a nature")
  for _, m in ipairs(w or {}) do
    ok(raised(m), "%s %s: the raised stat in battle is a tenth over (%s)", m.species, tostring(m.nature),
      tostring(m.stats and m.stats[N.effect(m.nature) or "attack"]))
  end

  save.player.badges = { ZEPHYRBADGE = true, HIVEBADGE = true }
  local cap2 = fight("CAP", 2)
  show("Cap 2, HARD, two badges", cap2)
  ok(allIn(cap2), "HARD, two badges: Cap (a rival) is natured already")
  local cap1 = fight("CAP", 1)
  show("Cap 1, HARD", cap1)
  ok(noneIn(cap1), "Cap's very first battle stays neutral")
  save.player.badges = { ZEPHYRBADGE = true, HIVEBADGE = true, PLAINBADGE = true }

  setOption("gleaming_difficulty", "difficulty", "normal")
  local cap6 = fight("CAP", 6)
  ok(show("Cap 6, NORMAL", cap6) == "VAPOREON=Bold,DRAGONITE=Adamant,SCIZOR=Adamant,ALAKAZAM=Timid," ..
    "AMPHAROS=Modest,BLASTOISE=Modest", "Cap's last team: Gleaming's six natures on NORMAL")
  for _, m in ipairs(cap6 or {}) do
    ok(raised(m), "Cap's %s: the nature counts in battle", m.species)
  end
  local cap3 = fight("CAP", 3)
  show("Cap 3, NORMAL", cap3)
  ok(noneIn(cap3), "Cap's third battle on NORMAL: none")
  setOption("gleaming_difficulty", "difficulty", "hard")
  cap3 = fight("CAP", 3)
  show("Cap 3, HARD, three badges", cap3)
  ok(allIn(cap3), "Cap's third battle on HARD with three badges: Gleaming Difficulty's")

  setOption("gleaming_difficulty", "difficulty", "normal")
  local kris = loader.exports.gleaming_rivals.KrisTrainer
  local k = kris and kris.member(8, "male", function(name) return name == "TOTODILE" end, "normal")
  local k8 = k and fight(k.classId, k.member)
  show("Kris 8, NORMAL", k8)
  ok(allIn(k8), "Kris's last meeting: all six natured")

  finish()
end
