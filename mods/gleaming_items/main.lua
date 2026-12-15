-- Gleaming Items: the modern battle items for Pokemon Gold, Silver and
-- Crystal (docs/dev/items-plan.md).  Installing the mod is the switch: no
-- option.
--
-- This file only puts the pieces in place:
--   * the twelve items, records copied from Crystal's EXP.SHARE
--     (src/Items.lua);
--   * their numbers in battle (src/Rules.lua);
--   * the exports other mods use: ITEMS (the ids in order), BY_ID (id ->
--     name, price, words);
--   * rows in the debug menu when gleaming_debug is installed (src/Debug.lua).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Items = require(src .. "Items")
  local Rules = require(src .. "Rules")
  local Patch = require(src .. "Patch")

  local template = mod.content.items:get(Items.TEMPLATE)
  for _, entry in ipairs(Items.LIST) do
    mod.content.items:register(entry.id, Items.item(template, entry))
  end
  for label, line in pairs(Rules.TEXT) do mod.content.rom_text:register(label, line) end

  mod.hooks:wrap("battle.damage", Rules.damageHook(require("src.battle.gen2.Damage")), Rules.DAMAGE_PRIORITY)
  -- Gleaming Abilities' active ability, when installed (Magic Guard).
  Rules.install(Patch, require("src.battle.gen2.Battle"), function(b, mon)
    local abilities = mod.find and mod.find("gleaming_abilities")
    local active = abilities and abilities.exports and abilities.exports.active
    return active and active(b, mon) or nil
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.ITEMS = Items.IDS
  exports.BY_ID = Items.BY_ID

  mod.events:on("game.ready", function()
    -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
    -- development tool, is installed.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, { ITEMS = Items.LIST })
    end
  end)
end
