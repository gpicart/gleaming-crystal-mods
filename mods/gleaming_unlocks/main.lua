-- Gleaming Unlocks: Gleaming Crystal's info key items and TM Radar for
-- Pokemon Crystal (docs/dev/helpers-plan.md, section 5).
--
-- PR 1: eight key items, each handed out by a story character right after
-- their TM (Elm: after the S.S.TICKET), each opening one piece of
-- information the other Gleaming mods otherwise keep back (src/Unlocks.lua,
-- src/Gifts.lua).  A save whose giver's scene is already past gets its
-- items silently, on load and on every map entered.  INFO (this mod's page
-- under START > MODS): STORY, the default, or ALL (everything open from the
-- start; the items are still handed out).
--
-- The other mods ask `mod.find("gleaming_unlocks")` and its exports'
-- `has(id)`: no answer, or no mod, means open, so who does not install
-- this mod sees everything.
--
-- exports: has(id[, save]), all(), owned(id[, save]), ITEMS, BY_ID,
-- installed(), placed()
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Unlocks = require(src .. "Unlocks")
  local Gifts = require(src .. "Gifts")

  mod.options:define({
    { key = "info", type = "choice", label = "INFO", default = "story",
      choices = { { "STORY", "story" }, { "ALL", "all" } } },
  })
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  -- ------------------------------------------------------------ the items
  local template = mod.content.items:get(Unlocks.TEMPLATE)
  for _, row in ipairs(Unlocks.ITEMS) do
    mod.content.items:register(row.id, Unlocks.item(template, row))
  end

  local game
  local placed = {}
  local function all() return mod.options:get("info") == "all" end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.ITEMS, exports.BY_ID = Unlocks.ITEMS, Unlocks.BY_ID
  exports.installed = function() return game ~= nil end
  exports.placed = function() return placed end
  exports.all = all
  exports.owned = function(id, save) return Unlocks.owned(save or (game and game.save), id) end
  -- Whether a screen shows what `id` opens.
  exports.has = function(id, save) return Unlocks.has(save or (game and game.save), id, all()) end

  -- ------------------------------------------------------------ the gifts
  local function flagIds(data)
    local ok, ids = pcall(require("src.core.gen2.FlagIds").events, data and data.gen2Constants)
    return ok and ids or {}
  end

  -- ------------------------------------------------------------ the grant
  local function grant()
    local save = game and game.save
    local events = game and game.world and game.world.events
    if type(save) ~= "table" or not events then return end
    local ids = flagIds(game.data)
    local Bag = require("src.inventory.Bag")
    local owed = Unlocks.owed(save, function(name)
      local n = ids[name]
      if not n then return false end
      local ok, set = pcall(events.get, events, n)
      return ok and set == true
    end)
    for _, id in ipairs(owed) do
      if Bag.add(save, id, 1, game.data) then log("info unlocks: %s granted", id) end
    end
  end

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game or game
    local data = game and game.data
    if data and not next(placed) then
      local ids = flagIds(data)
      data.gen2Scripts = data.gen2Scripts or {}
      data.gen2Text = data.gen2Text or {}
      placed = Gifts.patch(data.gen2Scripts, data.gen2Text,
        function(name) return ids[name] end,
        function(id) return data.items and data.items[id] and data.items[id].index end)
      local missing = {}
      for _, row in ipairs(Unlocks.ITEMS) do
        if (placed[row.id] or 0) == 0 then missing[#missing + 1] = row.id end
      end
      log("info unlocks: gifts placed%s",
        #missing > 0 and (" (not found: " .. table.concat(missing, ", ") .. ")") or "")
    end
    grant()
  end)
  mod.events:on("save.loaded", function() grant() end)
  mod.events:on("map.entered", function() grant() end)
end
