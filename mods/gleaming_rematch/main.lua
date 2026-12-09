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
--     MOD", cannot be changed and does nothing.
--
-- Public hooks only: nothing of the engine is patched.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Rematch = require(src .. "Rematch")

  local schema = mod.options:define({
    { key = "rematch", type = "toggle", label = "REMATCH", default = true },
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
  mod.events:on("battle.ended", function() active = false end)

  -- Every mod has run by the time the game is ready, so mod.find sees them.
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    applyLock()
    local data = game and game.data
    if data then
      data.gen2Text = data.gen2Text or {}
      data.gen2Text[Rematch.TEXT_ASK] = Rematch.ASK
    end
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

  mod.hooks:wrap("world.talk", function(nextFn, world, npc)
    local t = rematchable(world, npc)
    if not t then return nextFn(world, npc) end
    world:startTrainerScript(npc, Rematch.script(t.scriptKey), nil)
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
end
