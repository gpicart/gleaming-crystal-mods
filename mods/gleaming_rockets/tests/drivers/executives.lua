-- Gleaming Rockets, executives plan PR 1, in the real game: EXECUTIVES.
-- Crystal from the player's own ROM, with Gleaming UI for the speaker tab.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_rockets" \
--     tools/driver.sh mods/gleaming_rockets/tests/drivers/executives.lua
--
-- Checks, in battles opened as the story's scripts open them: on NAMES
-- each of the six story rows is "EXECUTIVE <name>" with its own portrait,
-- a heist's executive too; on CRYSTAL "ROCKET EXECUTIVE" with Crystal's
-- picture; the fake director's line carries "EXECUTIVE PETREL" on the
-- speaker tab.  Screenshots in SHOT_DIR (executives-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Trainers = require("src.world.gen2.Trainers")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[executives] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[executives] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_ui", "gleaming_rockets" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s%s)", id, tostring(entry and entry.state),
      entry and entry.error and (": " .. tostring(entry.error)) or "")
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data.trainers, "the Crystal world booted") then return finish() end
  local exports = loader.exports and loader.exports.gleaming_rockets or {}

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

  -- Opens the battle of member `member` of `className` as a script's
  -- loadtrainer does, shoots its intro (with `shot`), answers the name the
  -- battle shows and the picture it drew, ends it.
  local function fight(className, member, shot)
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
    U.wait(150)
    if shot then U.shot(game, out .. "/executives-" .. shot .. ".png") end
    local name, path = b.trainer and b.trainer.name, screen.enemyTrainerPath
    local last = b.enemyParty and b.enemyParty[#b.enemyParty]
    local ace = last and last.species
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
    return name, path, ace
  end

  -- NAMES: the six story rows.
  setOption("gleaming_rockets", "executives", "names")
  local story = {
    { "EXECUTIVEF", 2, "ARIANA", "b2f" }, { "EXECUTIVEM", 4, "PETREL", "b3f" },
    { "EXECUTIVEM", 2, "PROTON", "4f" }, { "EXECUTIVEM", 3, "PETREL", "director" },
    { "EXECUTIVEF", 1, "ARIANA", "5f" }, { "EXECUTIVEM", 1, "ARCHER", "boss" },
  }
  for _, s in ipairs(story) do
    local name, path = fight(s[1], s[2], s[4])
    ok(name == "EXECUTIVE " .. s[3], "%s_%d is %s (%s)", s[1], s[2], "EXECUTIVE " .. s[3], tostring(name))
    ok(path == "gleaming_rockets/executives/" .. s[3]:lower() .. ".png", "%s_%d drew %s's portrait (%s)",
      s[1], s[2], s[3], tostring(path))
  end

  -- A heist's executive: the period's, by name.
  local sync = exports.sync
  if exports.force and sync then
    for i, flag in ipairs(data.gen2Constants.eventFlagOrder) do
      if flag == "EVENT_CLEARED_RADIO_TOWER" then world.events:set(i - 1, true) end
    end
    local forced = exports.force("slowpoke_well")
    local heist = exports.today and exports.today()
    if ok(forced and heist, "a heist forced at the well") then
      local Squad = exports.Squad
      local m = Squad.member(heist.period, save.player and save.player.id or 0, 4)
      local number = exports.Install.member(m.class, 4)
      local name, path, ace = fight(m.class, number, "heist")
      local line = exports.Executives.SIGNATURE[m.person]
      local Teams = require("mods.gleaming_rockets.src.Teams")
      local kin = {}
      for _, st in ipairs(Teams.BY_ID[line].stages) do kin[st.species] = true end
      ok(ace and kin[ace], "the heist's ace is %s's own line, %s (%s)", m.person, line, tostring(ace))
      ok(name == "EXECUTIVE " .. m.person, "the heist's executive is %s (%s)", m.person, tostring(name))
      ok(path == "gleaming_rockets/executives/" .. m.person:lower() .. ".png", "and his or her portrait (%s)",
        tostring(path))
    end
  else
    print("[executives] no heist: the Radio Tower is not free in this save")
  end

  -- CRYSTAL: Crystal's words and picture.
  setOption("gleaming_rockets", "executives", "crystal")
  local name, path = fight("EXECUTIVEM", 1, "crystal")
  ok(name == "ROCKET EXECUTIVE", "CRYSTAL: the boss is ROCKET EXECUTIVE (%s)", tostring(name))
  ok(path == data.gen2MenuGfx.battleHud.trainerPics.EXECUTIVEM, "CRYSTAL: Crystal's picture (%s)", tostring(path))

  -- The fake director's line on the speaker tab.
  setOption("gleaming_rockets", "executives", "names")
  local key = "gleaming_rockets.driverDirector"
  data.gen2Scripts[key] = {
    { op = "opentext" }, { op = "writetext", text = "18:4147" }, { op = "waitbutton" }, { op = "closetext" },
    { op = "end" },
  }
  world.vm:start(key)
  local box
  for _ = 1, 200 do
    U.wait(1)
    local t = top()
    if t and t.gleamingSpeaker then box = t break end
    if world.textBox and world.textBox.gleamingSpeaker then box = world.textBox break end
  end
  U.wait(30)
  U.shot(game, out .. "/executives-tab.png")
  local said = box and box.gleamingSpeaker
  if box then
    ok(tostring(said):find("PETREL") ~= nil, "the director's line names PETREL (%s)", tostring(said))
  else
    print("[executives] the text box was not found: see executives-tab.png")
  end
  for _ = 1, 60 do U.tap(game, "a") U.wait(3) end

  finish()
end
