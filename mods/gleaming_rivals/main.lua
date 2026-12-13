-- Gleaming Rivals: rivals for Pokemon Crystal beside Silver
-- (docs/dev/rivals-plan.md).  The first is Kris (src/Kris.lua): the
-- protagonist the player did not choose, at home next door in New Bark
-- Town, with a number that cannot be deleted and a line that follows the
-- badges, in person and on the phone.
--
-- The object, its scripts and texts follow the save's player: they are put
-- in place again on every map entered.  The number is a contact of the
-- engine's phone_contacts registry; a wrap of Phone.canDelete keeps it out
-- of Delete.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Kris = require(src .. "Kris")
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

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    placeKris()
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
