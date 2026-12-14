-- Gleaming Shiny: the SHINY ODDS option for Pokemon Crystal
-- (docs/dev/options-plan.md, gleaming_shiny).
--
-- This file only puts the pieces in place:
--   * the option: SHINY ODDS, read when each Pokemon is created, so a
--     change counts from the next one, with no restart;
--   * wild Pokemon: on `battle.started`, the wild Pokemon Crystal just built
--     takes the extra roll (src/Odds.lua) before the battle shows it;
--   * gifts, gift Eggs and the Day-Care's Eggs (src/Gifts.lua);
--   * SHINY TRAINERS: some trainers show one Pokemon shiny, looks only
--     (src/Trainers.lua), on the engine's `trainer.party` chain;
--   * rows in the debug menu when gleaming_debug is installed (src/Debug.lua).
--
-- Every engine function changed here goes through src/Patch.lua (permission
-- engine_internals), only where no public hook hands over the Pokemon.
--
-- SHINY ODDS leaves as Crystal has them: trainers' Pokemon, the Battle Tower's, a
-- trade's, a link opponent's, a gift carrying another trainer's name (Kenya
-- the Spearow, Shuckie), the Odd Egg (its own odds), the catching
-- tutorial's Rattata and the red Gyarados (already shiny).  A roaming beast
-- (Raikou, Entei) rolls once, at its first meeting, when Crystal rolls its
-- DVs; later meetings keep them.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Odds = require(src .. "Odds")
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okVersion and GameVersion.get and GameVersion.get() or "crystal"
  local Trainers = require(src .. "Trainers")
  local Battle = require("src.battle.gen2.Battle")
  local Roamers = require("src.core.gen2.Roamers")
  local Unown = require("src.core.gen2.Unown")

  mod.options:define({
    { key = "shinyOdds", type = "choice", label = "SHINY ODDS", default = Odds.DEFAULT,
      choices = Odds.choices(version) },
    { key = "shinyTrainers", type = "toggle", label = "SHINY TRAINERS", default = true },
  })
  local function trainersOn()
    return mod.options:get("shinyTrainers") ~= false
  end
  local function denominator()
    local value = tonumber(mod.options:get("shinyOdds"))
    if value == nil then return Odds.DEFAULT end
    return value
  end

  local game
  -- The debug row "Shiny trainer here": the next trainer's last Pokemon.
  local forceNext = false
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
    -- development tool, is installed.  No manifest entry names it, so a
    -- player's launcher never lists it.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, { Odds = Odds, odds = denominator,
        forceTrainer = function(on) forceNext = on end, forced = function() return forceNext end })
    end
  end)

  local function random(n)
    if rawget(_G, "love") and love.math and love.math.random then return love.math.random(n) end
    return math.random(n)
  end

  -- Unown's letters the player has unlocked, as Crystal's wild roll reads
  -- them (save.engineFlags).
  local function unlocked(letter)
    local save = game and game.save
    local ok, yes = pcall(Unown.letterUnlocked, letter, save and save.engineFlags)
    return ok and yes or false
  end

  -- Gleaming IVs, when installed: its shiny is a mark kept apart from the
  -- IVs (Odds.makeShiny).
  local function ivs()
    local found = mod.find and mod.find("gleaming_ivs")
    return found and found.exports or nil
  end

  local function context()
    return { denominator = denominator(), data = game and game.data, random = random,
      unlocked = unlocked, ivs = ivs() }
  end

  -- The battle types whose wild Pokemon are not the player's to find: the
  -- catching tutorial (the Dude's Rattata) and FORCESHINY (the red Gyarados,
  -- shiny already).
  local SKIP = {
    [Battle.BATTLETYPE_TUTORIAL] = true,
    [Battle.BATTLETYPE_FORCESHINY] = true,
  }

  -- A roaming beast met now: `roamer.encountered` comes just before
  -- Roamers.beginBattle, and a slot with no HP stored yet is a first meeting
  -- (Crystal rolls the beast's DVs then and keeps them in the slot).
  local roamer
  mod.events:on("roamer.encountered", function(payload)
    if type(payload) ~= "table" or type(payload.slot) ~= "table" then return end
    roamer = { index = payload.index, slot = payload.slot, fresh = (payload.slot.hp or 0) == 0 }
  end)

  -- Each wild Pokemon is rolled once: the battle and then its screen both
  -- announce `battle.started`.
  local rolled = setmetatable({}, { __mode = "k" })

  mod.events:on("battle.started", function(payload)
    if type(payload) ~= "table" or payload.kind ~= "wild" then return end
    local b = payload.battle
    if type(b) ~= "table" or type(b.enemyParty) ~= "table" then return end
    local mon = b.enemy
    if type(mon) ~= "table" or rolled[mon] then return end
    rolled[mon] = true
    local met = roamer
    roamer = nil
    if SKIP[b.battleType] then return end
    if b.roaming then
      if not (met and met.index == b.roaming and met.fresh) then return end
    end
    if Odds.apply(mon, context()) and b.roaming then
      -- The slot banks the beast's HP at the first meeting: its new max.
      met.slot.dvs = mon.dvs
      met.slot.hp = math.min(Roamers.MAX_STORED_HP, mon.maxHp or 0)
    end
  end)

  -- Gifts, gift Eggs and the Day-Care's Eggs.
  require(src .. "Gifts").install(require(src .. "Patch"), require("src.world.gen2.World"), mod.events,
    function(mon) return Odds.apply(mon, context()) end)

  -- SHINY TRAINERS, on the team every other mod has built (the outermost
  -- link: after Gleaming Scaling 0, Gleaming Rivals 5 and Gleaming
  -- Difficulty 10), so the shiny is whatever stands in the slot in the end.
  local root, rootData
  Trainers.PRIORITY = 50
  mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
    party = nextFn(classId, memberId, party)
    local force = forceNext
    if type(party) ~= "table" or not (trainersOn() or force) then return party end
    local data = game and game.data
    if data and rootData ~= data then root, rootData = Trainers.roots(data.pokemon), data end
    local classes = data and data.trainers and data.trainers.classes
    Trainers.apply(classId, memberId, party, {
      root = root, class = classes and classes[classId], force = force })
    if force then forceNext = false end
    return party
  end, Trainers.PRIORITY)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Odds = Odds
  -- SHINY ODDS as it counts now: the denominator of the extra roll (0 for
  -- CRYSTAL, 1 for ALWAYS).
  exports.odds = denominator
  -- The rule on any Pokemon another mod creates for the player: true when
  -- it made it shiny.
  exports.apply = function(mon) return Odds.apply(mon, context()) end
  exports.Trainers = Trainers
  -- SHINY TRAINERS as it counts now.
  exports.trainers = trainersOn
  -- The debug row's switch: the next trainer battle shows its last Pokemon
  -- shiny, whoever the trainer is.
  exports.forceNextTrainer = function(on) forceNext = on and true or false end
end
