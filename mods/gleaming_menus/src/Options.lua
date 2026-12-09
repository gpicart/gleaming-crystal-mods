-- OPTIONS as Gleaming Crystal draws it, with every mod's rows (docs/dev/
-- ui-plan.md, gleaming_menus PR 5).
--
-- The engine's OPTION screen (src/ui/gen2/OptionsMenu.lua) keeps the rows,
-- the cursor, the input and saving.  This module:
--   * adds a page a group of mods to its rows (src/ModOptions.lua, through
--     the public ui.options.rows hook), whatever OPTIONS looks like;
--   * with OPTIONS GLEAMING, puts the Gleaming pages first and draws every
--     OPTIONS screen in pixels (src/OptionsView.lua): drawPanel replaced,
--     ensureVisible followed by the pixel scroll.
local MODULE = ...
local ROOT = (MODULE or "Options"):gsub("Options$", "")
local ModOptions = require(ROOT .. "ModOptions")
local OptionsView = require(ROOT .. "OptionsView")

local Options = {}

-- How many OPTIONS screens this mod has drawn (the driver's count).
Options.drawn = 0

-- The hook: the pages go first, before the engine's rows.
function Options.hook(engine)
  return function(nextFn, game, rows)
    local out = nextFn(game, rows)
    if type(out) ~= "table" then return out end
    local ok, pages = pcall(ModOptions.rows, game, engine.OptionsMenu, engine.ManagerState, engine.Strings)
    if not ok then
      if engine.log then engine.log("options: the mods' pages failed: %s", tostring(pages)) end
      return out
    end
    local merged = {}
    for _, row in ipairs(pages) do merged[#merged + 1] = row end
    for _, row in ipairs(out) do merged[#merged + 1] = row end
    return merged
  end
end

-- `engine`: OptionsMenu (gen 2), ManagerState, Strings.  `on()` says
-- whether OPTIONS is GLEAMING; `broken(why)` turns it off for the session.
function Options.install(Patch, engine, kit, on, broken)
  OptionsView.use(kit)
  local OptionsMenu = engine.OptionsMenu
  Patch.wrap(OptionsMenu, "new", "gleaming_menus.options", function(new, game, opts, ...)
    local menu = new(game, opts, ...)
    if type(menu) == "table" and on() then OptionsView.order(menu.view) end
    return menu
  end)
  Patch.wrap(OptionsMenu, "ensureVisible", "gleaming_menus.options", function(ensure, self, ...)
    local a, b = ensure(self, ...)
    if on() then self.cartScroll = OptionsView.scrollFor(self, self.cartScroll or 0) end
    return a, b
  end)
  Patch.wrap(OptionsMenu, "drawPanel", "gleaming_menus.options", function(drawPanel, self, ...)
    if not on() then return drawPanel(self, ...) end
    local ok, err = pcall(OptionsView.draw, self)
    if not ok then
      broken(err)
      return drawPanel(self, ...)
    end
    Options.drawn = Options.drawn + 1
  end)
end

return Options
