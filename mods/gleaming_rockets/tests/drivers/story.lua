-- Gleaming Rockets PR 4 in the real game: ROCKET TEAMS.  Crystal from the
-- player's own ROM, with Gleaming Difficulty (and the mods it needs)
-- installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--     DRIVER_MODS="gleaming_ai gleaming_evs gleaming_abilities gleaming_difficulty gleaming_rockets" \
--     tools/driver.sh mods/gleaming_rockets/tests/drivers/story.lua
--
-- Checks, in real battles opened as the story's scripts open them: on
-- CRYSTAL a Radio Tower grunt has Crystal's team; on GLEAMING the written
-- one, at Crystal's levels, the grunt's Pokemon with its level's moves and
-- the executive's with its written moves; on Gleaming Difficulty's HARD an
-- executive gets this mod's HARD set (items, EVs) with GLEAMING and
-- Difficulty's own Crystal team with CRYSTAL, and a grunt is trained as
-- any trainer.  Screenshots in SHOT_DIR (story-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Trainers = require("src.world.gen2.Trainers")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[story] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[story] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_ai", "gleaming_evs", "gleaming_difficulty", "gleaming_rockets" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s%s)", id, tostring(entry and entry.state),
      entry and entry.error and (": " .. tostring(entry.error)) or "")
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.trainers, "the Crystal world booted") then return finish() end

  local function setOption(mod, key, value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions[mod] = loader.modOptions[mod] or {}
    loader.modOptions[mod][key] = value
  end

  save.party = { Mon.new(data, "MEWTWO", 70) }
  Mon.stampOT(save, save.party[1])
  save.party[1].moves = { { id = "THUNDERBOLT", pp = 15, maxPp = 15 } }
  save.options = save.options or {}
  save.options.battleStyle = "set"
  -- Seven badges: past the tower, Difficulty's HARD at its full share.
  save.player.badges = { ZEPHYRBADGE = true, HIVEBADGE = true, PLAINBADGE = true, FOGBADGE = true,
    STORMBADGE = true, MINERALBADGE = true, GLACIERBADGE = true }

  -- Opens member `memberId`'s battle as a script's loadtrainer does, reads
  -- the team, shoots it (with `name`), ends it.
  local function fight(className, member, name)
    local class = data.trainers.classes[className]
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
      local moves, ev = {}, 0
      for j, m in ipairs(mon.moves or {}) do moves[j] = m.id end
      for _, v in pairs(mon.statExp or {}) do ev = ev + (tonumber(v) or 0) end
      party[i] = { species = mon.species, level = mon.level, item = mon.item, moves = moves, ev = ev }
    end
    if name then
      for _ = 1, 400 do
        if screen.phase == "menu" then break end
        U.tap(game, "a")
        U.wait(3)
      end
      U.wait(10)
      U.shot(game, out .. "/story-" .. name .. ".png")
    end
    for _ = 1, 2000 do
      if top() ~= screen then break end
      if screen.phase == "menu" then
        for _, m in ipairs(b.enemyParty or {}) do m.hp = 0 end
        b.enemy.hp = 0
      end
      U.tap(game, "a")
      U.wait(2)
    end
    U.wait(20)
    local t = {}
    for i, m in ipairs(party) do
      t[i] = ("%s %d @%s [%s] ev %d"):format(m.species, m.level, tostring(m.item), table.concat(m.moves, ","), m.ev)
    end
    print(("[story] %s_%d: %s"):format(className, member, table.concat(t, " | ")))
    return party
  end
  local function species(party)
    local t = {}
    for i, m in ipairs(party or {}) do t[i] = m.species .. " " .. m.level end
    return table.concat(t, ", ")
  end
  local function has(mon, move)
    for _, id in ipairs(mon and mon.moves or {}) do if id == move then return true end end
    return false
  end

  -- NORMAL.
  setOption("gleaming_difficulty", "difficulty", "normal")
  setOption("gleaming_rockets", "teams", "crystal")
  local p = fight("GRUNTM", 3)
  ok(species(p) == "RATICATE 24, RATICATE 24", "CRYSTAL: the 1F grunt's own team (%s)", species(p))

  setOption("gleaming_rockets", "teams", "gleaming")
  p = fight("GRUNTM", 3, "grunt")
  ok(species(p) == "RATICATE 24, MAGNEMITE 24", "GLEAMING: the written team at Crystal's levels (%s)", species(p))
  ok(p and has(p[2], "THUNDER_WAVE"), "a grunt's Magnemite knows its level's moves")

  p = fight("EXECUTIVEM", 1, "executive")
  ok(species(p) == "HAUNTER 33, MAGNETON 33, HOUNDOOM 35", "GLEAMING: the director's office (%s)", species(p))
  ok(p and has(p[1], "HYPNOSIS") and has(p[3], "FAINT_ATTACK"), "the executive's written moves")

  p = fight("GRUNTM", 5)
  ok(p and #p == 5 and p[2].species == "ELEKID" and p[5].level == 23, "the five-Pokemon grunt on 2F (%s)", species(p))

  -- HARD.
  setOption("gleaming_difficulty", "difficulty", "hard")
  p = fight("EXECUTIVEF", 2, "hard")
  ok(species(p):match("^ARBOK 23, WEEPINBELL 23, MURKROW 25") ~= nil, "HARD + GLEAMING: this mod's executive (%s)",
    species(p))
  ok(p and p[2].item == "MIRACLE_SEED" and has(p[2], "GIGA_DRAIN") and p[2].ev > 0,
    "with HARD's set: item, moves, EVs")
  p = fight("GRUNTM", 3)
  ok(p and p[2].species == "MAGNEMITE" and p[2].item ~= nil and p[2].item ~= "NO_ITEM",
    "HARD trains the written grunt as any trainer (Magnemite holds %s)", tostring(p and p[2] and p[2].item))

  setOption("gleaming_rockets", "teams", "crystal")
  p = fight("EXECUTIVEF", 2)
  ok(species(p):match("^ARBOK 23, GLOOM 23, MURKROW 25") ~= nil, "HARD + CRYSTAL: Difficulty's own team (%s)",
    species(p))
  setOption("gleaming_rockets", "teams", "gleaming")
  setOption("gleaming_difficulty", "difficulty", "normal")

  finish()
end
