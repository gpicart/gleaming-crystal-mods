-- The debug menu (docs/dev/debug-plan.md): its root page, its own tools
-- (the warp, the heal, the Mods page), the save's backup and the API other
-- mods add their rows with.
--
--   the row     DEBUG at the end of START (the `ui.start_menu.items` hook)
--   the root    the menu's first page: the rows, sorted by their order
--               (the warp 10, the heal 90, the Mods page 95; another mod's
--               rows wherever their order puts them)
--   the save    the first debug change of a session copies the slot's file
--               beside it (src/Backup.lua)
--   the API     Debug.api(): addRow, addPage, list, number, battle, touch
--   the switches src/Switches.lua; the battles src/Battle.lua
--               (the exports other mods find with mod.find("gleaming_debug"))
--
-- A row's action gets a context: { game, list (the page it is on), say(text,
-- colour) (the page's footer for a moment), touch(), close() (the page) }.
local MODULE = ...
local BASE = (MODULE or "src.Debug"):gsub("Debug$", "")
local List = require(BASE .. "List")
local Cards = require(BASE .. "Cards")
local Number = require(BASE .. "Number")
local Warp = require(BASE .. "Warp")
local Backup = require(BASE .. "Backup")
local Options = require(BASE .. "Options")

local Debug = {}

Debug.ID = "gleaming_debug"
Debug.LABEL = "DEBUG"
Debug.ORDER = { warp = 10, heal = 90, mods = 95 }

-- Resets everything a session keeps (main.lua calls it once at load).
function Debug.reset()
  Debug.rows = {}         -- addRow's rows
  Debug.pages = {}        -- addPage's pages, by mod id
  Debug.pageOrder = {}    -- the ids in the order they were added
  Debug.monRows = {}      -- monRow's rows, by the label of the row they replace
  Debug.monAdds = {}      -- monRow's new rows (`after`), in the order given
  Debug.backup = {}       -- Backup.touch's state
  Debug.state = { warpTab = 1, modsCard = 1 }
  Debug.game = nil        -- the game of the open menu
end
Debug.reset()

local function logf(fmt, ...)
  if Debug.log then Debug.log(fmt, ...) end
end

-- ------------------------------------------------------------ the save

-- Before a debug change: the backup, once a session.
function Debug.touch(game)
  game = game or Debug.game
  local done = Backup.touch(Debug.backup, game and game.save)
  if done ~= "done" then logf("save backup before the first debug change: %s", done) end
  return done
end

-- ------------------------------------------------------------ contexts

local function context(game, list)
  return {
    game = game,
    list = list,
    say = function(text, colour) if list then list:say(text, colour) end end,
    touch = function() return Debug.touch(game) end,
    close = function() if list then list:close() end end,
  }
end
Debug.context = context

local function valueOf(v, ctx)
  if type(v) == "function" then
    local ok, out = pcall(v, ctx)
    if not ok then return "?" end
    return out
  end
  return v
end

-- A row of another mod as the list draws it: its value worked out, its
-- action given the context.  An action that fails says so on the footer.
local function listRow(row, game)
  return {
    label = row.label,
    value = function(ctx) return valueOf(row.value, ctx) end,
    colour = row.colour,
    dim = row.dim,
    action = row.action and function(list)
      local ok, why = pcall(row.action, context(game, list))
      if not ok then
        logf("row %q failed: %s", tostring(row.label), tostring(why))
        list:say("Failed: " .. tostring(why), List.COL.red)
      end
    end or nil,
  }
end

-- The rows a page draws: values as text.
local function resolve(rows, game, list)
  local ctx = context(game, list)
  for _, row in ipairs(rows) do
    if type(row.value) == "function" then row.value = valueOf(row.value, ctx) end
  end
  return rows
end

-- ------------------------------------------------------------ the warp

local function placeName(game)
  local world = game and game.world
  local map = world and world.map
  if not map then return "" end
  local data = game.data or {}
  local landmarks = data.gen2Landmarks
  local index = map.def and map.def.landmark
  local order = landmarks and landmarks.order
  local name = type(index) == "number" and order and order[index + 1] or nil
  if name and not Warp.isSpecial(name) then return Warp.landmarkName(landmarks, name) end
  return Warp.mapName(map.id)
end
Debug.placeName = placeName

-- The warp: the menus close, the player lands.
function Debug.warp(game, mapId, list)
  Debug.touch(game)
  local ok, why = Warp.go(game, mapId)
  logf("warp to %s%s", tostring(mapId), ok and "" or (" failed: " .. tostring(why)))
  if not ok and list then list:say("Cannot warp: " .. tostring(why), List.COL.red) end
  return ok
end

local function envName(env)
  return env and (env:sub(1, 1) .. env:sub(2):lower()) or nil
end

function Debug.openMaps(game, entry)
  local list = List.new(game, {
    title = entry.name,
    hint = "A Go   B Back",
    rows = function()
      local rows = {}
      for _, id in ipairs(entry.maps) do
        local def = game.world and game.world.maps and game.world.maps[id]
        rows[#rows + 1] = {
          label = Warp.mapName(id),
          value = def and envName(def.environment) or nil,
          action = function(l) Debug.warp(game, id, l) end,
        }
      end
      return rows
    end,
  })
  game.stack:push(list)
  return list
end

-- The warp's page: a tab a region.
function Debug.openWarp(game)
  local data = game.data or {}
  local maps = game.world and game.world.maps or data.gen2Maps
  local groups = Warp.groups(maps, data.gen2Landmarks)
  local list = List.new(game, {
    title = "Warp",
    tabs = Warp.TABS,
    tab = Debug.state.warpTab,
    hint = "A Go   SEL Region   B Back",
    onTab = function(i) Debug.state.warpTab = i end,
    rows = function(l)
      local rows = {}
      for _, entry in ipairs(groups[Warp.REGIONS[l.tab]] or {}) do
        local many = #entry.maps > 1
        rows[#rows + 1] = {
          label = entry.name,
          value = many and (#entry.maps .. " maps") or nil,
          action = function(me)
            if many then Debug.openMaps(game, entry) else Debug.warp(game, entry.maps[1], me) end
          end,
        }
      end
      return rows
    end,
  })
  game.stack:push(list)
  return list
end

-- ------------------------------------------------------------ the heal

-- Heals the party as a Pokemon Center does (World:healParty).
function Debug.heal(game)
  local world = game and game.world
  if not (world and world.healParty) then return false end
  Debug.touch(game)
  world:healParty()
  return true
end

-- ------------------------------------------------------------ the Mods page

-- The installed mods the Mods page has a tab for: every loaded mod but this
-- one that has an option this page can change or a page of its own, in
-- the order they load (a mod before the mods that need it), else by id.
function Debug.modTabs(game)
  local loader = game and game.mods
  local status = loader and loader.status and loader:status() or {}
  local rank = {}
  for i, id in ipairs(type(status.order) == "table" and status.order or {}) do rank[id] = i end
  local loaded = {}
  for i, m in ipairs(status.loaded or {}) do loaded[i] = m end
  table.sort(loaded, function(a, b)
    local ra, rb = rank[a.id] or math.huge, rank[b.id] or math.huge
    if ra ~= rb then return ra < rb end
    return a.id < b.id
  end)
  local out = {}
  for _, m in ipairs(loaded) do
    if m.id ~= Debug.ID and (#Options.rows(loader, m.id) > 0 or Debug.pages[m.id]) then
      local page = Debug.pages[m.id]
      out[#out + 1] = { id = m.id, name = m.name, tab = page and page.title or Options.tabName(m.name, m.id) }
    end
  end
  return out
end

-- How many mods are loaded besides this one.
function Debug.modCount(game)
  local loader = game and game.mods
  local status = loader and loader.status and loader:status() or {}
  local n = 0
  for _, m in ipairs(status.loaded or {}) do
    if m.id ~= Debug.ID then n = n + 1 end
  end
  return n
end

-- One mod's rows: its options, then the rows its page added.
function Debug.modRows(game, modId, list)
  local loader = game and game.mods
  local rows = {}
  for _, opt in ipairs(Options.rows(loader, modId)) do
    rows[#rows + 1] = {
      label = opt.label or opt.key,
      value = Options.text(loader, modId, opt),
      colour = opt.type == "toggle" and Options.value(loader, modId, opt) and List.COL.green or nil,
      action = function(l)
        if not Options.set(game, modId, opt.key, Options.next(loader, modId, opt)) then
          l:say("Safe mode: options are locked", List.COL.red)
        end
      end,
    }
  end
  local page = Debug.pages[modId]
  if page then
    local extra = page.rows
    if type(extra) == "function" then
      local ok, out = pcall(extra, context(game, list))
      extra = ok and out or {}
    end
    for _, row in ipairs(extra or {}) do rows[#rows + 1] = listRow(row, game) end
  end
  return resolve(rows, game, list)
end

-- One mod's page: its rows in the menu's list, titled with its name.
function Debug.openMod(game, tab)
  local list = List.new(game, {
    title = tab.tab,
    hint = "A Change   B Back",
    empty = "Nothing to change",
    rows = function(l) return Debug.modRows(game, tab.id, l) end,
  })
  game.stack:push(list)
  return list
end

-- A mod's card: its name, and its first row's value (green when it is a
-- toggle that is on).
function Debug.modCard(game, tab, page)
  local ok, rows = pcall(Debug.modRows, game, tab.id, page)
  local first
  for _, row in ipairs(ok and rows or {}) do
    if row.value ~= nil and row.value ~= "" then first = row break end
  end
  return {
    id = tab.id, label = tab.tab,
    value = first and tostring(first.value) or (ok and #rows > 0 and (#rows .. (#rows == 1 and " row" or " rows")))
      or nil,
    colour = first and first.colour or nil,
    action = function() Debug.openMod(game, tab) end,
  }
end

-- The Mods page: a card a mod (src/Cards.lua); A opens the mod's page.
function Debug.openMods(game)
  local page = Cards.new(game, {
    title = "Mods",
    hint = "A Open   B Back",
    empty = "No other mod has options",
    index = Debug.state.modsCard,
    onIndex = function(i) Debug.state.modsCard = i end,
    cards = function(p)
      local out = {}
      for i, tab in ipairs(Debug.modTabs(game)) do out[i] = Debug.modCard(game, tab, p) end
      return out
    end,
  })
  game.stack:push(page)
  return page
end

-- ------------------------------------------------------------ the root

function Debug.rootRows(game, list)
  local rows = {
    { order = Debug.ORDER.warp, label = "Warp to map", value = function() return placeName(game) end,
      action = function() Debug.openWarp(game) end },
    { order = Debug.ORDER.heal, label = "Heal party",
      value = function() return #((game.save and game.save.party) or {}) .. " Pok\xc3\xa9mon" end,
      action = function(ctx) if Debug.heal(game) then ctx.say("Party healed") end end },
    { order = Debug.ORDER.mods, label = "Mods",
      value = function() return Debug.modCount(game) .. " installed" end,
      action = function() Debug.openMods(game) end },
  }
  for _, row in ipairs(Debug.rows) do rows[#rows + 1] = row end
  -- Stable: equal orders keep the order they were added in.
  for i, row in ipairs(rows) do row._seq = row._seq or i end
  table.sort(rows, function(a, b)
    local oa, ob = a.order or 50, b.order or 50
    if oa ~= ob then return oa < ob end
    return a._seq < b._seq
  end)
  local out = {}
  for i, row in ipairs(rows) do out[i] = listRow(row, game) end
  return resolve(out, game, list)
end

function Debug.open(game)
  Debug.game = game
  local list = List.new(game, {
    rows = function(l) return Debug.rootRows(game, l) end,
  })
  game.stack:push(list)
  return list
end

-- The START row.
function Debug.startRow()
  return { label = Debug.LABEL, gleamingDebug = true, onSelect = function(g) Debug.open(g) end }
end

-- The `ui.start_menu.items` link: the row at the end.
function Debug.startHook(nextFn, game, items)
  local out = nextFn(game, items)
  if type(out) ~= "table" then return out end
  out[#out + 1] = Debug.startRow()
  return out
end

-- ------------------------------------------------------------ the API

local function needGame()
  local game = Debug.game
  if not (game and game.stack) then return nil, "the debug menu is not open" end
  return game
end

-- The exports other mods use (docs/dev/debug-plan.md, "How other mods add
-- their rows").  Each answers its result, or nil and why.
function Debug.api()
  local api = {}

  -- A row on the root page: { order, label, value, action(ctx) }.
  function api.addRow(row)
    assert(type(row) == "table" and row.label, "addRow needs { label = ... }")
    Debug.rows[#Debug.rows + 1] = row
    return row
  end

  -- A mod's tab on the Mods page: { id (the mod's id), title (the tab's
  -- label, default the last word of the mod's name), rows (a list, or a
  -- function(ctx) answering one) }.  A second call for the same id
  -- replaces the first.
  function api.addPage(page)
    assert(type(page) == "table" and type(page.id) == "string", "addPage needs { id = <mod id> }")
    if not Debug.pages[page.id] then Debug.pageOrder[#Debug.pageOrder + 1] = page.id end
    Debug.pages[page.id] = page
    return page
  end

  -- Opens a list page: { title, tabs, tab, hint, rows (a list, or a
  -- function(tab) answering one), onPick(row, ctx) }.  A row with its own
  -- action runs it instead of onPick.
  function api.list(opts)
    local game, why = needGame()
    if not game then return nil, why end
    opts = opts or {}
    local list = List.new(game, {
      title = opts.title, tabs = opts.tabs, tab = opts.tab, hint = opts.hint or "A Pick   B Back",
      empty = opts.empty,
      rows = function(l)
        local rows = opts.rows
        if type(rows) == "function" then rows = rows(l.tab, context(game, l)) end
        local out = {}
        for i, row in ipairs(rows or {}) do
          local r = listRow(row, game)
          if not row.action and opts.onPick then
            r.action = function(me)
              local ok, err = pcall(opts.onPick, row, context(game, me), i)
              if not ok then me:say("Failed: " .. tostring(err), List.COL.red) end
            end
          end
          out[i] = r
        end
        return resolve(out, game, l)
      end,
    })
    game.stack:push(list)
    return list
  end

  -- Opens a number page: { title, label, min, max, value, step, big,
  -- format, onSet(value, ctx) }.
  function api.number(opts)
    local game, why = needGame()
    if not game then return nil, why end
    opts = opts or {}
    local list = Number.new(game, {
      title = opts.title, label = opts.label, min = opts.min, max = opts.max, value = opts.value,
      step = opts.step, big = opts.big, format = opts.format,
      onSet = opts.onSet and function(v, l)
        -- The number page has closed: the context's page is the one under it.
        local under = game.stack.top and game.stack:top() or nil
        under = under and under.say and under or nil
        opts.onSet(v, context(game, under or l))
        if under and under.refresh and not under.done then under:refresh() end
      end,
    })
    game.stack:push(list)
    return list
  end

  -- A test battle (src/Battle.lua): { wild = { species, level, moves (ids),
  -- shiny, edit(mon) } } or { trainer = { class (id or index), member } }, with
  -- keepParty (the party and bag stay as the battle leaves them) and
  -- onOver(outcome).  The menus close; the money, the flags and (unless
  -- keepParty) the party come back after it.
  function api.battle(opts)
    local game, why = needGame()
    if not game then return nil, why end
    if not Debug.battleFn then return nil, "no battle module" end
    Debug.touch(game)
    return Debug.battleFn(game, opts)
  end

  function api.touch()
    return Debug.touch()
  end

  -- A row of the party editor's Pokemon page that a mod gives in place of
  -- one of the menu's own, for a mod that changes what that row edits
  -- (gleaming_evs and "Stat exp"), or a new row (gleaming_abilities'
  -- "Ability"): { replaces (the menu's label) or after, label,
  -- value(mon, ctx), action(mon, ctx) }.  A second call for the same label
  -- replaces the first.
  -- With `after` (a label of the page) in place of `replaces`, the row is
  -- a new one, put after that row (at the end when there is none); a second
  -- call with the same label replaces the first.
  function api.monRow(row)
    assert(type(row) == "table" and row.label
      and (type(row.replaces) == "string" or type(row.after) == "string"),
      "monRow needs { replaces = <label> or after = <label>, label = ... }")
    if row.replaces then
      Debug.monRows[row.replaces] = row
      return row
    end
    for i, r in ipairs(Debug.monAdds) do
      if r.label == row.label then
        Debug.monAdds[i] = row
        return row
      end
    end
    Debug.monAdds[#Debug.monAdds + 1] = row
    return row
  end

  api.version = 1
  return api
end

return Debug
