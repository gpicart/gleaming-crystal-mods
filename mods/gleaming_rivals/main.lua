-- Gleaming Rivals: rivals for Pokemon Crystal beside Silver
-- (docs/dev/rivals-plan.md).  The first is Kris (src/Kris.lua): the
-- protagonist the player did not choose, at home next door in New Bark
-- Town, with a number that cannot be deleted and a line that follows the
-- badges, in person and on the phone.
--
-- The object, its scripts and texts follow the save's player: they are put
-- in place again on every map entered.
--
-- Kris as a trainer (src/KrisTrainer.lua, src/KrisTeams.lua): the classes
-- KRIS and CHRIS (the portrait is Crystal's own picture of that
-- protagonist), eight meetings, nicknames and abilities; the first meeting
-- is kept out of Gleaming Scaling and Gleaming Difficulty, like Silver's
-- first battle.  The number is a contact of the
-- engine's phone_contacts registry; a wrap of Phone.canDelete keeps it out
-- of Delete.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Kris = require(src .. "Kris")
  local KrisTeams = require(src .. "KrisTeams")
  local KrisTrainer = require(src .. "KrisTrainer")
  local Phone = require("src.core.gen2.Phone")
  local exports = mod.exports or {}
  mod.exports = exports
  local function warn(msg) if mod.log and mod.log.warn then mod.log:warn(msg) end end
  local game

  exports.API = 1
  exports.Kris = Kris
  local function gender()
    return game and game.save and game.save.player and game.save.player.gender
  end
  local function placeKris()
    local data = game and game.data
    if not data then return end
    local ok, err = pcall(Kris.apply, data, gender())
    if not ok then warn("Kris is not at home: " .. tostring(err)) end
    local c = Phone.CONTACTS[Kris.PHONE_INDEX]
    if c then c.name = Kris.who(gender()).name end
  end

  if mod.content and mod.content.phone_contacts then
    local ok, err = pcall(function()
      mod.content.phone_contacts:register(Kris.PHONE_ID, Kris.contact())
    end)
    if not ok then warn("Kris's number is not in the phone book: " .. tostring(err)) end
  end

  -- The two trainer classes, registered before the game reads its rosters.
  exports.KrisTeams, exports.KrisTrainer = KrisTeams, KrisTrainer
  if mod.content and mod.content.trainers then
    local ok, err = pcall(KrisTrainer.register, mod.content.trainers)
    if not ok then warn("Kris is not a trainer: " .. tostring(err)) end
  end

  local JOHTO = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING" }
  local KANTO = { "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }
  local EngineFlags = require("src.core.gen2.EngineFlags")
  local FlagIds = require("src.core.gen2.FlagIds")
  -- Badges through the world: they live in save.player, not the flag table.
  local function badge(name)
    local world = game and game.world
    local ok, id = pcall(EngineFlags.id, "ENGINE_" .. name .. "BADGE")
    if not (ok and id and world and world.engineFlag) then return false end
    return world:engineFlag(id) == true
  end
  local function beatLeague()
    local world = game and game.world
    local events = world and world.events
    local ok, ids = pcall(FlagIds.events, game.data.gen2Constants)
    local id = ok and ids and ids.EVENT_BEAT_ELITE_FOUR
    return id ~= nil and events ~= nil and events:get(id) == true
  end
  -- 0 before the number is given, else the line's number (Kris.TIERS).
  local function krisState()
    local save = game and game.save
    if not (save and Phone.hasContact(save, Kris.PHONE_INDEX)) then return 0 end
    local function count(list)
      local n = 0
      for _, b in ipairs(list) do if badge(b) then n = n + 1 end end
      return n
    end
    local tier = Kris.tier(count(JOHTO), count(KANTO), beatLeague())
    for i, name in ipairs(Kris.TIERS) do if name == tier then return i end end
    return 1
  end
  exports.krisState = krisState
  -- Kris's number is held (for gleaming_agenda's calls).
  function exports.hasNumber(save)
    save = save or (game and game.save)
    return save ~= nil and Phone.hasContact(save, Kris.PHONE_INDEX)
  end

  if mod.commands then
    mod.commands:register(Kris.STATE, function(ctx)
      local vm = ctx and ctx.vm
      local ok, v = pcall(krisState)
      if vm then vm.scriptVar = ok and v or 0 end
      return nil
    end)
  end

  -- Kris's class and member for meeting `n`, with the starter Kris took
  -- and the difficulty: { class = index, member = number, id = member id }.
  local function difficulty()
    local d = mod.find and mod.find("gleaming_difficulty")
    local ex = d and d.exports
    return ex and type(ex.difficulty) == "function" and ex.difficulty() or nil
  end
  function exports.member(n)
    local data = game and game.data
    local ok, FlagIds2 = pcall(require, "src.core.gen2.FlagIds")
    local events = game and game.world and game.world.events
    local ids = ok and data and FlagIds2.events(data.gen2Constants) or {}
    local function got(name)
      local id = ids["EVENT_GOT_" .. name .. "_FROM_ELM"]
      return id ~= nil and events ~= nil and events:get(id) == true
    end
    return KrisTrainer.member(n, gender(), got, difficulty())
  end

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    placeKris()
    KrisTrainer.ready(game and game.data, mod.find)
    if not exports.partyWrapped and mod.hooks and mod.hooks.wrap then
      exports.partyWrapped = true
      -- Nicknames and abilities; further out than Gleaming Scaling (0), so a
      -- Pokemon it evolved gets its own nickname, further in than Gleaming
      -- Difficulty (10).
      mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
        party = nextFn(classId, memberId, party)
        if KrisTrainer.CLASSES[classId] then
          local ab = mod.find and mod.find("gleaming_abilities")
          KrisTrainer.dress(party, ab and ab.exports)
        end
        return party
      end, 5)
    end
    if not exports.deleteGuarded then
      exports.deleteGuarded = true
      require(src .. "Patch").wrap(Phone, "canDelete", "gleaming_rivals", function(canDelete, id, ...)
        if id == Kris.PHONE_INDEX then return false end
        return canDelete(id, ...)
      end)
    end
  end)
  mod.events:on("map.entered", function()
    placeKris()
  end)
end
