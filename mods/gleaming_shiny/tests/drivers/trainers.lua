-- Gleaming Shiny's SHINY TRAINERS in the real game: Crystal from the
-- player's own ROM, every mod of the repository loaded (so the team is
-- whatever Gleaming Scaling, Rivals and Difficulty leave in the slot),
-- trainer battles opened through the world's own World:startBattle.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_shiny/tests/drivers/trainers.lua
--
-- Checks: the row is ON by default; Bugsy's Scyther, Morty's Gengar,
-- Misty's Starmie and Silver's starter (Cherrygrove) are shiny, one a team;
-- their DVs and stats are the same as with the row OFF; the send-out plays
-- the shiny sparkle (ANIM_SEND_OUT_MON's shiny arm); Lance and Red have none;
-- an ordinary trainer the draw picks shows its last Pokemon shiny in every
-- rematch, one it does not pick none; a Rockets' squad member none; the
-- debug switch; OFF gives Crystal's teams.  Screenshots in SHOT_DIR
-- (trainers-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local TrainerData = require("src.world.gen2.Trainers")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[trainers] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[trainers] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_shiny
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.trainers, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_shiny
  ok(exports.trainers() == true, "SHINY TRAINERS is ON by default")
  local function setRow(on)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_shiny = loader.modOptions.gleaming_shiny or {}
    loader.modOptions.gleaming_shiny.shinyTrainers = on
  end

  save.party = { Mon.new(data, "TYPHLOSION", 100, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } }) }
  for _, mon in ipairs(save.party) do Mon.stampOT(save, mon) end
  local classes = data.trainers.classes

  local function member(classId, id)
    for n, row in ipairs(classes[classId] and classes[classId].trainers or {}) do
      if row.id == id or (id == nil and n == 1) then return n end
    end
  end

  -- Opens the trainer battle, plays it to the end (each foe fainted at the
  -- menu) and answers what it saw: the party's species, shiny marks, DVs
  -- and stats, and which Pokemon came out with the sparkle.
  local function fight(classId, id, shot)
    local class = classes[classId]
    local n = member(classId, id)
    if not (class and n) then return nil end
    local rec = world:trainerParty(class.index, n)
    for _, m in ipairs(save.party) do m.hp = m.maxHp end
    world:startBattle({ trainer = { class = rec.class, classId = rec.classId, memberId = rec.id,
      name = rec.className .. " " .. rec.name, trainerName = rec.name, className = rec.className,
      party = TrainerData.party(data, rec), baseMoney = rec.baseMoney, attributes = rec.attributes,
      items = rec.items } })
    local screen
    for _ = 1, 600 do
      U.wait(1)
      local top = game.stack:top()
      if top and top.battle then screen = top break end
    end
    if not screen then return nil end
    local seen = { species = {}, shiny = {}, sparkled = {}, dvs = {}, stats = {} }
    for i, m in ipairs(screen.battle.enemyParty) do
      seen.species[i] = m.species
      if m.shiny then seen.shiny[#seen.shiny + 1] = i end
      seen.dvs[i] = ("%d/%d/%d/%d"):format(m.dvs.attack, m.dvs.defense, m.dvs.speed, m.dvs.special)
      seen.stats[i] = ("%d/%d/%d/%d"):format(m.maxHp or 0, m.stats.attack, m.stats.defense, m.stats.speed)
    end
    local original = screen.startSendOut
    screen.startSendOut = function(self, side, mon, ...)
      local r = original(self, side, mon, ...)
      if side == "enemy" and self.afterSendOut and self.afterSendOut.shiny then
        seen.sparkled[#seen.sparkled + 1] = mon.species
      end
      return r
    end
    local shotDone = false
    for _ = 1, 4000 do
      if game.stack:top() ~= screen then break end
      if screen.phase == "menu" then
        local foe = screen.battle.enemy
        if shot and not shotDone and foe.shiny then
          U.wait(10)
          U.shot(game, out .. "/trainers-" .. shot .. ".png")
          shotDone = true
        end
        foe.hp = 0
      end
      U.tap(game, "a")
      U.wait(2)
    end
    U.wait(20)
    seen.shinyText = table.concat(seen.shiny, ",")
    return seen
  end

  local function at(seen, i) return seen and seen.species[tonumber(i)] or "?" end

  local bugsy = fight("BUGSY", "BUGSY1", "bugsy")
  if ok(bugsy ~= nil, "Bugsy's battle opened") then
    -- Gleaming Scaling may have evolved it into Scizor (the player is level
    -- 100): the shiny is whatever stands in the slot.
    local s = at(bugsy, bugsy.shiny[1])
    ok(#bugsy.shiny == 1 and (s == "SCYTHER" or s == "SCIZOR"), "Bugsy: one shiny, his Scyther (%s: %s)",
      bugsy.shinyText, s)
    ok(#bugsy.sparkled == 1 and bugsy.sparkled[1] == s, "it comes out with the shiny sparkle (%s)",
      table.concat(bugsy.sparkled, ","))
  end
  local morty = fight("MORTY", "MORTY1", "morty")
  ok(morty and #morty.shiny == 1 and at(morty, morty.shiny[1]) == "GENGAR", "Morty: his Gengar (%s)",
    morty and morty.shinyText)
  local misty = fight("MISTY", "MISTY1", "misty")
  ok(misty and #misty.shiny == 1 and at(misty, misty.shiny[1]) == "STARMIE", "Misty: her Starmie (%s)",
    misty and misty.shinyText)
  local silver = fight("RIVAL1", "RIVAL1_1_CHIKORITA", "silver")
  ok(silver and silver.shinyText == "1" and at(silver, 1) == "CHIKORITA",
    "Silver in Cherrygrove: his Chikorita (%s)", silver and silver.shinyText)
  local lance = fight("CHAMPION", nil)
  ok(lance and lance.shinyText == "", "Lance: as Crystal has him (%s)", lance and lance.shinyText)
  local red = fight("RED", nil)
  ok(red and red.shinyText == "", "Red: as Crystal has him (%s)", red and red.shinyText)

  -- Ordinary trainers: one the draw picks (with a name of its own and a
  -- rematch, if any) and one it does not.
  local T = exports.Trainers
  local pickedClass, pickedIds, plainClass, plainId
  for classId, class in pairs(classes) do
    if type(class) == "table" and not T.BOSSES[classId] and not T.OTHER_BOSSES[classId] then
      local byKey = {}
      for _, row in ipairs(class.trainers or {}) do
        if type(row.id) == "string" and row.id:sub(1, 9) ~= "GLEAMING_" and row.party and #row.party > 0 then
          local key = T.key(class, row.id)
          byKey[key] = byKey[key] or {}
          table.insert(byKey[key], row.id)
          if not T.picked(classId, key) and not plainId then plainClass, plainId = classId, row.id end
        end
      end
      for key, ids in pairs(byKey) do
        if T.picked(classId, key) and (not pickedIds or #ids > #pickedIds) then
          pickedClass, pickedIds = classId, ids
        end
      end
    end
  end
  if ok(pickedIds ~= nil, "the draw picks some ordinary trainer (%s %s)", tostring(pickedClass),
      pickedIds and table.concat(pickedIds, ",") or "-") then
    for k, id in ipairs(pickedIds) do
      local s = fight(pickedClass, id, k == 1 and "ordinary" or nil)
      ok(s and #s.shiny == 1 and s.shiny[1] == #s.species, "%s %s: its last Pokemon shiny (%s of %d)",
        pickedClass, id, s and s.shinyText, s and #s.species or 0)
    end
  end
  local plain = fight(plainClass, plainId)
  ok(plain and plain.shinyText == "", "%s %s, not picked: none", tostring(plainClass), tostring(plainId))

  -- A Rockets' squad member (Gleaming Rockets' own id), when installed.
  local squad = classes.GRUNTM and member("GRUNTM", "GLEAMING_ROCKETS_GRUNTM_1")
  if squad then
    local s = fight("GRUNTM", "GLEAMING_ROCKETS_GRUNTM_1")
    ok(s and s.shinyText == "", "a Rockets' squad member: none (%s)", s and s.shinyText)
  end

  -- The debug switch: the next trainer, whoever it is.
  local falkner = fight("FALKNER", "FALKNER1")
  ok(falkner and falkner.shinyText == "", "Falkner: none")
  exports.forceNextTrainer(true)
  local forced = fight("FALKNER", "FALKNER1", "forced")
  ok(forced and #forced.shiny == 1 and forced.shiny[1] == #forced.species,
    "the debug switch: Falkner's last Pokemon (%s of %d)", forced and forced.shinyText, forced and #forced.species or 0)
  local after = fight("FALKNER", "FALKNER1")
  ok(after and after.shinyText == "", "for that battle only (%s)", after and after.shinyText)

  -- OFF: Crystal's teams; the shiny's DVs and stats were the same.
  setRow(false)
  local off = fight("BUGSY", "BUGSY1", nil)
  if ok(off ~= nil and off.shinyText == "", "OFF: Bugsy has no shiny (%s)", off and off.shinyText) and bugsy then
    local i = bugsy.shiny[1] or 0
    ok(off.dvs[i] == bugsy.dvs[i] and off.stats[i] == bugsy.stats[i],
      "looks only: the Scyther's DVs (%s / %s) and stats (%s / %s) are the same ON and OFF",
      tostring(bugsy.dvs[i]), tostring(off.dvs[i]), tostring(bugsy.stats[i]), tostring(off.stats[i]))
    ok(#off.sparkled == 0, "and no sparkle")
  end
  setRow(true)
  finish()
end
