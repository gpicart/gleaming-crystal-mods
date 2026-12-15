-- Gleaming Items: the modern battle items for Pokemon Gold, Silver and
-- Crystal (docs/dev/items-plan.md).  Installing the mod is the switch: no
-- option.
--
-- This file only puts the pieces in place:
--   * the twelve items, records copied from Crystal's EXP.SHARE
--     (src/Items.lua);
--   * their numbers in battle, the Choice and Assault Vest locks and the
--     items that react to a hit (src/Rules.lua; contact moves in
--     src/Contact.lua, or Gleaming Abilities' marks when installed);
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
  -- Gleaming Abilities' active ability and contact marks, when installed.
  local function abilities()
    local found = mod.find and mod.find("gleaming_abilities")
    return found and found.exports or nil
  end
  local function abilityOf(b, mon)
    local e = abilities()
    return e and e.active and e.active(b, mon) or nil
  end
  local Contact = require(src .. "Contact")
  local function contact(moveId)
    local e = abilities()
    if e and e.hasFlag then return e.hasFlag(moveId, "contact") end
    return Contact.has(moveId)
  end
  local okState, BattleState = pcall(require, "src.ui.gen2.BattleState")
  Rules.install(Patch, require("src.battle.gen2.Battle"), abilityOf, okState and BattleState or nil)
  Rules.listen(mod.events, contact, abilityOf)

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
