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
-- PR 3: the debug menu's Unlocks tab (src/Debug.lua), with gleaming_debug.
--
-- PR 2: the TM Radar (src/Sources.lua, src/Radar.lua, src/RadarScreen.lua),
-- opened by USE on the key or by NEED in the TM/HM pocket's START menu
-- (Gleaming Menus' addStartRow); its screen draws with gleaming_ui's kit.
--
-- The other mods ask `mod.find("gleaming_unlocks")` and its exports'
-- `has(id)`: no answer, or no mod, means open, so who does not install
-- this mod sees everything.
--
-- exports: has(id[, save]), all(), owned(id[, save]), ITEMS, BY_ID,
-- installed(), placed(), openRadar([game]), radarDrawn(), radarLast()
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
  -- Keys the debug menu took out: left out of the grant until the game
  -- restarts (not saved).
  local quiet = {}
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
      if not quiet[id] and Bag.add(save, id, 1, game.data) then log("info unlocks: %s granted", id) end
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
      -- The debug menu's Unlocks tab, only when gleaming_debug, a
    -- development tool, is installed.  No manifest entry names it, so a
    -- player's launcher never lists it.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, {
        ITEMS = Unlocks.ITEMS, owned = exports.owned,
        openRadar = function(g) return exports.openRadar(g) end,
        quiet = function(id, on) quiet[id] = on or nil end,
      })
    end
    log("info unlocks: gifts placed%s",
        #missing > 0 and (" (not found: " .. table.concat(missing, ", ") .. ")") or "")
    end
    grant()
  end)
  -- ------------------------------------------------------------ the TM Radar
  local Sources = require(src .. "Sources")
  local RadarScreen = require(src .. "RadarScreen")
  local sources
  local kit
  local function radarDeps()
    return {
      kit = kit,
      -- Built once, the first time the radar opens: every mod's places are
      -- in the game's data by then.
      sources = function()
        if not sources then sources = Sources.build(game and game.data) end
        return sources
      end,
      -- Kanto's places are told once the Hall of Fame is entered, or with
      -- INFO ALL.
      kanto = function(save)
        if all() then return true end
        local ok, HallOfFame = pcall(require, "src.core.gen2.HallOfFame")
        return ok and HallOfFame.hasEntered(save) and true or false
      end,
    }
  end
  -- Opens the radar's screen over `g` (the game); nil without gleaming_ui.
  exports.openRadar = function(g)
    g = g or game
    if not (g and g.stack and kit) then return nil end
    local screen = RadarScreen.new(g, radarDeps())
    g.stack:push(screen)
    return screen
  end
  exports.radarDrawn = function() return RadarScreen.drawn end
  exports.radarLast = function() return RadarScreen.last end

  -- USE on the TM RADAR in the KEY pocket opens it too (with or without
  -- Gleaming Menus).  Without gleaming_ui the key says what Crystal says
  -- for a key item with no use.
  local Patch = require(src .. "Patch")
  local okPack, PackMenu = pcall(require, "src.ui.gen2.PackMenu")
  if okPack and type(PackMenu) == "table" and PackMenu.useFieldRow then
    Patch.wrap(PackMenu, "useFieldRow", "gleaming_unlocks.radar", function(original, g, battle, id, target, pack)
      local field = pack and not (pack.inBattle and pack:inBattle())
      if id == "TM_RADAR" and field and exports.openRadar(pack.game or g) then
        return
      end
      return original(g, battle, id, target, pack)
    end)
  end

  mod.events:on("game.ready", function()
    local ui = mod.find and mod.find("gleaming_ui")
    kit = ui and ui.exports and ui.exports.Draw and ui.exports or nil
    -- NEED in the TM/HM pocket's START menu (Gleaming Menus), with the TM
    -- RADAR or INFO ALL.
    local menus = mod.find and mod.find("gleaming_menus")
    if kit and menus and menus.exports and menus.exports.addStartRow then
      menus.exports.addStartRow({
        pocket = "TM_HM", label = "NEED",
        show = function(menu) return exports.has("TM_RADAR", menu and menu.save) end,
        choose = function(menu) exports.openRadar(menu and menu.game) end,
      })
    end
  end)

  mod.events:on("save.loaded", function() grant() end)
  mod.events:on("map.entered", function() grant() end)
end
