-- Gleaming Rematch: rematches in Pokemon Crystal (docs/dev/events-plan.md).
--
-- This file puts the pieces in place:
--   * the REMATCH row, in the mod's own OPTIONS page, read on every talk,
--     so a change counts at once;
--   * the `world.talk` hook: an A press on a map trainer whose beat flag is
--     set, that REMATCH covers (src/Rematch.lua), runs the mod's script on
--     the trainer (World:startTrainerScript, as Crystal's own talk does):
--     their line, "Battle again?", the battle.  Anything else goes on to
--     Crystal's talk untouched;
--   * the question's text in the game's text pool, when the game is ready;
--   * the two script verbs around the battle, and Gleaming Scaling's
--     `request`: while a rematch's team is built, LEVEL SCALING reads ALL
--     for it (an ordinary trainer raised to the party's reference - 5);
--   * the lock: with `trainer_rematch` installed the row reads "OFF: OTHER
--     MOD", cannot be changed and does nothing;
--   * GYM REMATCHES (src/Leaders.lua): once Red is beaten, each of the
--     sixteen leaders fights again in their gym, once a day, with a second
--     team written by hand (src/LeaderTeams.lua).  Not locked by
--     trainer_rematch: that mod leaves the leaders alone;
--   * with Gleaming Agenda installed, its "Gym leaders" row, a GUIDE entry
--     and the call once Red is beaten (src/Agenda.lua); with Gleaming
--     Debug, a Rematch tab (src/Debug.lua).
--
-- Public hooks only: nothing of the engine is patched.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Rematch = require(src .. "Rematch")
  local Leaders = require(src .. "Leaders")
  local LeaderTeams = require(src .. "LeaderTeams")
  local LeaderTeamsHard = require(src .. "LeaderTeamsHard")
  local LeaderAbilities = require(src .. "LeaderAbilities")

  local schema = mod.options:define({
    { key = "rematch", type = "toggle", label = "REMATCH", default = true },
    { key = "leaders", type = "toggle", label = "GYM REMATCHES", default = true },
  })

  -- Set when another installed mod answers rematches: that mod's id.
  local lockedBy

  local function on() return lockedBy == nil and mod.options:get("rematch") == true end

  local game

  -- The row keeps the player's stored value (for the day the other mod
  -- goes) but shows "OFF: OTHER MOD", with one choice that writes that same
  -- value back.
  local function applyLock()
    if lockedBy then return end
    for _, id in ipairs(Rematch.OTHERS) do
      if mod.find and mod.find(id) then
        lockedBy = id
        for _, row in ipairs(schema) do
          if row.key == "rematch" then
            row.type, row.choices = "choice", { { "OFF: OTHER MOD", mod.options:get("rematch") } }
            row.lockedBy = id
          end
        end
        return
      end
    end
  end

  -- Set from the row before a rematch's battle to the row after it (and
  -- cleared by any battle's end, for a whiteout that never reaches the
  -- second row).
  local active = false
  mod.commands:register(Rematch.BEGIN, function() active = true return nil end)
  mod.commands:register(Rematch.DONE, function() active = false return nil end)
  mod.events:on("battle.ended", function(payload)
    active = false
    -- Red beaten: Crystal writes no flag for it, so the mod keeps one.
    local b = type(payload) == "table" and payload.battle
    if type(b) == "table" and b.battle then b = b.battle end
    local trainer = type(b) == "table" and b.trainer
    if trainer and payload.result == "win" and (trainer.classId or trainer.class) == Leaders.RED then
      mod.save:set("redBeaten", true)
    end
  end)

  -- ---------------------------------------------------------- the leaders

  -- { [class] = the second team's member number }, NORMAL's and HARD's,
  -- from game.ready.
  local members, hardMembers = {}, {}

  -- Gleaming Difficulty's DIFFICULTY above NORMAL: the HARD teams.
  local function hard()
    local difficulty = mod.find and mod.find("gleaming_difficulty")
    local ex = difficulty and difficulty.exports
    local level = ex and type(ex.difficulty) == "function" and ex.difficulty() or nil
    return level == "hard" or level == "ultra"
  end
  -- The member a leader's rematch fights now.
  local function memberFor(class)
    if hard() and hardMembers[class] then return hardMembers[class] end
    return members[class]
  end

  local function redBeaten() return mod.save:get("redBeaten") == true end
  local function leadersOn() return mod.options:get("leaders") == true end

  -- "Today": Gleaming Clock's day counter, else the computer's date.
  local function today()
    local clock = mod.find and mod.find("gleaming_clock")
    local ex = clock and clock.exports
    local day = ex and type(ex.day) == "function" and ex.day() or nil
    return Leaders.today(day)
  end

  -- { [class] = day last beaten } and { [class] = true } for every leader
  -- beaten at least once.
  local function beatenDays() return mod.save:get("leaders") or {} end
  local function swept() return mod.save:get("leadersBeaten") or {} end

  -- A second team's abilities, with Gleaming Abilities installed.  Further
  -- out than Gleaming Scaling (0), so a Pokemon it evolved gets its own;
  -- further in than Gleaming Difficulty (10).
  mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
    party = nextFn(classId, memberId, party)
    if Leaders.isRematch(memberId) then
      local ab = mod.find and mod.find("gleaming_abilities")
      Leaders.giveAbilities(party, ab and ab.exports, LeaderAbilities)
    end
    return party
  end, 5)

  -- Gleaming Frontier's exports, when it is installed.
  local function frontier()
    local found = mod.find and mod.find("gleaming_frontier")
    local e = found and found.exports
    return (e and e.give) and e or nil
  end
  mod.commands:register(Leaders.PAY_BP, function(ctx, n)
    local fr = frontier()
    local given = fr and fr.give(tonumber(n) or 0) or 0
    local vm = ctx and ctx.vm
    if given > 0 and vm then
      local save = game and game.save
      local name = (save and save.player and save.player.name) or "YOU"
      vm:showRaw(("%s got\n%d BP!"):format(name, given))
    end
    return nil
  end)

  mod.commands:register(Leaders.WON, function(_, class)
    if type(class) ~= "string" then return nil end
    local days = beatenDays()
    days[class] = today()
    mod.save:set("leaders", days)
    local all = swept()
    all[class] = true
    mod.save:set("leadersBeaten", all)
    return nil
  end)

  -- Every mod has run by the time the game is ready, so mod.find sees them.
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    applyLock()
    local data = game and game.data
    if data then
      data.gen2Text = data.gen2Text or {}
      data.gen2Text[Rematch.TEXT_ASK] = Rematch.ASK
      Leaders.installText(data.gen2Text)
      members = Leaders.install(data.trainers, LeaderTeams)
      hardMembers = Leaders.install(data.trainers, LeaderTeamsHard, Leaders.HARD_SUFFIX)
    end
    local deps = {
      open = function() return leadersOn() and redBeaten() end,
      leadersOn = leadersOn, redBeaten = redBeaten,
      setRedBeaten = function(v) mod.save:set("redBeaten", v and true or false) end,
      list = Leaders.LIST, today = today, days = beatenDays, ever = swept,
      members = function()
        local out = {}
        for class in pairs(members) do out[class] = memberFor(class) end
        return out
      end,
      hard = hard,
      clock = function() return mod.find and mod.find("gleaming_clock") ~= nil end,
      resetDays = function() mod.save:set("leaders", {}) end,
    }
    local agenda = mod.find and mod.find("gleaming_agenda")
    if agenda and agenda.exports then require(src .. "Agenda").register(agenda.exports, deps) end
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then require(src .. "Debug").register(debug.exports, deps) end
    local scaling = mod.find and mod.find("gleaming_scaling")
    local ex = scaling and scaling.exports
    if ex and type(ex.request) == "function" then
      ex.request(function() return active and "all" or nil end)
    end
  end)

  -- A struct carries its class's number; the roster keys classes by name.
  local function classId(world, class)
    local data = world and world.game and world.game.data
    return Rematch.className(data and data.trainers, class)
  end

  -- The trainer REMATCH answers for on this press, or nil.
  local function rematchable(world, npc)
    local def = type(npc) == "table" and npc.def
    local t = type(def) == "table" and def.trainer
    if type(t) ~= "table" or npc.moving or not on() then return nil end
    if not (world and world.trainerBeaten and world:trainerBeaten(t)) then return nil end
    if world.trainerRefused and world:trainerRefused(t) then return nil end
    local mapId = world.map and world.map.id
    if not Rematch.covers(classId(world, t.class), mapId) then return nil end
    return t
  end

  -- The leader a press reaches with the rematches open, or nil.
  local function leader(world, npc)
    local def = type(npc) == "table" and npc.def
    if type(def) ~= "table" or def.trainer or npc.moving then return nil end
    if not (leadersOn() and redBeaten()) then return nil end
    local class = Leaders.at(world and world.map and world.map.id, def.sprite)
    if not (class and members[class]) then return nil end
    return class
  end

  mod.hooks:wrap("world.talk", function(nextFn, world, npc)
    local t = rematchable(world, npc)
    if t then
      return world:startTrainerScript(npc, Rematch.script(t.scriptKey), nil)
    end
    local class = leader(world, npc)
    if class then
      local data = world.game and world.game.data
      local index = data.trainers.classes[class].index
      local rows = Leaders.script(class, index, memberFor(class),
        Leaders.foughtToday(beatenDays(), class, today()), frontier() and Leaders.BP or nil)
      return world:startTrainerScript(npc, rows, nil)
    end
    return nextFn(world, npc)
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Rematch = Rematch
  -- REMATCH as it counts now (the row, the lock).
  exports.on = on
  -- The id of the mod that locks the row, or nil.
  exports.lockedBy = function() return lockedBy end
  -- Whether a rematch's battle is being built or fought now.
  exports.active = function() return active end
  exports.Leaders = Leaders
  -- Whether the leaders fight again now (the row and Red beaten).
  exports.leadersOpen = function() return leadersOn() and redBeaten() end
  exports.redBeaten = redBeaten
  exports.setRedBeaten = function(v) mod.save:set("redBeaten", v and true or false) end
  -- { [class] = day last beaten }, { [class] = true } and today's number.
  exports.leaderDays = beatenDays
  exports.leadersBeaten = swept
  exports.today = today
  -- Whether the leaders bring their HARD teams now (Gleaming Difficulty).
  exports.hard = hard
end
