-- The Tree Mallet (docs/dev/helpers-plan.md, section 3): a key item that
-- shakes a Headbutt tree with no Pokemon that knows the move.
--
--   * The item: TREE_MALLET in the KEY ITEMS pocket, a copy of Crystal's
--     PASS record (no use from the bag, never tossed, no price).
--   * The giver: the Headbutt man in Ilex Forest (the ROCKER of Crystal's
--     map) gives it, before his usual talk, to anyone who does not carry
--     one, so a save past him gets it on the next talk.  His object points
--     at the mod's script, which jumps back to Crystal's own after.
--   * The tree: facing one with the mallet in the bag, A asks "This tree
--     could be shaken. Swing the TREE MALLET?"; YES reads "<player> swung
--     the TREE MALLET!" and the tree is Crystal's HeadbuttScript (the same
--     shake, the same Pokemon at the same odds).
-- The pure parts (texts, the item's record, the scripts) are tested without
-- LOVE; install() wraps World:tryHeadbuttOW, World:romLine and World:setMap.
local TreeMallet = {}

TreeMallet.ID = "TREE_MALLET"
TreeMallet.NAME = "TREE MALLET"
TreeMallet.TEMPLATE = "PASS"
TreeMallet.DESCRIPTION = "A mallet to shake<NEXT>HEADBUTT trees."

-- Crystal's Ilex Forest Headbutt man: the one ROCKER on the map.
TreeMallet.MAP = "ILEX_FOREST"
TreeMallet.SPRITE = "SPRITE_ROCKER"
TreeMallet.SCRIPT = "gleaming_comforts:tree_mallet"
TreeMallet.SCRIPT_FULL = "gleaming_comforts:tree_mallet_full"
TreeMallet.TEXT_GIVE = "gleaming_comforts:tree_mallet_give"

TreeMallet.TEXT = {
  give = "Wait! Not all of\nyour POKéMON can\vHEADBUTT, right?\f"
    .. "Take this. Swing\nit at a tree and\vsee what drops!",
  ask = "This tree could be\nshaken. Swing the\vTREE MALLET?",
  swung = "%s swung the\nTREE MALLET!",
}

-- Crystal's text label for "<mon> did a HEADBUTT!", the line the mallet
-- replaces in HeadbuttScript.
TreeMallet.USE_LABEL = "_UseHeadbuttText"

-- The item's record: the template's attributes, its own id, name and words.
function TreeMallet.item(template)
  local out = {}
  for k, v in pairs(template or {}) do
    if k ~= "index" and k ~= "source" then out[k] = v end
  end
  out.id, out.name, out.description, out.price = TreeMallet.ID, TreeMallet.NAME, TreeMallet.DESCRIPTION, 0
  out.pocket = "KEY_ITEM"
  out.fieldMenu = "ITEMMENU_NOUSE"
  out.battleMenu = "ITEMMENU_NOUSE"
  out.canToss = false
  out.canSelect = false
  return out
end

function TreeMallet.held(save)
  local inv = save and save.inventory
  return type(inv) == "table" and (inv[TreeMallet.ID] or 0) > 0
end

function TreeMallet.swungLine(save)
  local name = save and save.player and save.player.name
  if type(name) ~= "string" or name == "" then name = "You" end
  return TreeMallet.TEXT.swung:format(name)
end

-- The man's script: with a mallet in the bag, straight to Crystal's own
-- (`original`); without, the mallet first, then his own talk.  `index` is
-- TREE_MALLET's item number (the script rows name items by number).
function TreeMallet.scripts(original, index)
  return {
    [TreeMallet.SCRIPT] = {
      { op = "faceplayer" },
      { op = "checkitem", item = index },
      { op = "iftrue", script = original },
      { op = "opentext" },
      { op = "writetext", text = TreeMallet.TEXT_GIVE },
      { op = "promptbutton" },
      { op = "verbosegiveitem", item = index, quantity = 1 },
      { op = "iffalse", script = TreeMallet.SCRIPT_FULL },
      { op = "waitbutton" },
      { op = "closetext" },
      { op = "sjump", script = original },
    },
    [TreeMallet.SCRIPT_FULL] = {
      { op = "closetext" },
      { op = "end" },
    },
  }
end

-- Points the Headbutt man of `data` at the mod's script, once.  Answers
-- true when he is (now or before) pointed there.
function TreeMallet.apply(data)
  local maps = data and data.gen2Maps
  local def = type(maps) == "table" and maps[TreeMallet.MAP]
  local items = data and data.items
  local item = type(items) == "table" and items[TreeMallet.ID]
  if type(def) ~= "table" or not (item and item.index) then return false end
  for _, o in ipairs(def.objects or {}) do
    if type(o) == "table" and o.sprite == TreeMallet.SPRITE then
      if o.gleamingComforts == "tree_mallet" then return true end
      if not o.scriptKey then return false end
      data.gen2Scripts = data.gen2Scripts or {}
      data.gen2Text = data.gen2Text or {}
      for k, rows in pairs(TreeMallet.scripts(o.scriptKey, item.index)) do data.gen2Scripts[k] = rows end
      data.gen2Text[TreeMallet.TEXT_GIVE] = TreeMallet.TEXT.give
      o.gleamingMalletOriginal = o.scriptKey
      o.scriptKey = TreeMallet.SCRIPT
      o.gleamingComforts = "tree_mallet"
      return true
    end
  end
  return false
end

-- deps: Patch, World, game() (the running game or nil), log (optional).
function TreeMallet.install(deps)
  local Patch, World, game = deps.Patch, deps.World, deps.game
  local TAG = "gleaming_comforts.mallet"

  -- "<player> swung the TREE MALLET!" in place of the mon's line, for the
  -- one HeadbuttScript the mallet starts.
  Patch.wrap(World, "romLine", TAG, function(original, self, label, ...)
    if self.gleamingMalletSwing and label == TreeMallet.USE_LABEL then
      local g = self.game
      return TreeMallet.swungLine(g and g.save)
    end
    return original(self, label, ...)
  end)

  Patch.wrap(World, "tryHeadbuttOW", TAG, function(original, self, cx, cy, ...)
    local g = self.game
    if not (self.map and self.player and g and TreeMallet.held(g.save)) then
      return original(self, cx, cy, ...)
    end
    if not World.isHeadbuttTree(self:cellCollisionAcross(self.map, cx, cy)) then
      return original(self, cx, cy, ...)
    end
    self:showText(TreeMallet.TEXT.ask, function()
      self:askYesNo(function(yes)
        if not yes then return end
        self.gleamingMalletSwing = true
        local ok, err = pcall(self.runHeadbutt, self, cx, cy, nil)
        self.gleamingMalletSwing = nil
        if not ok then error(err, 0) end
      end)
    end)
    return true
  end)

  -- The man is pointed at the mod's script when his map is set, and when a
  -- save is loaded in the forest (the map was set before the game was ready).
  Patch.wrap(World, "setMap", TAG, function(original, w, mapId, ...)
    local g = game()
    if g and w == g.world and mapId == TreeMallet.MAP then
      local ok, err = pcall(TreeMallet.apply, g.data)
      if not ok and deps.log then deps.log("tree mallet: " .. tostring(err)) end
    end
    return original(w, mapId, ...)
  end)
end

return TreeMallet
