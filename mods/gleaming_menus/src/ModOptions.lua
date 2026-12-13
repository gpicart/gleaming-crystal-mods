-- Every mod's rows in OPTIONS (docs/dev/ui-plan.md, gleaming_menus PR 5).
--
-- Each mod keeps its rows where the engine puts them (START > MODS, the
-- mod's page); this module adds them to OPTIONS too, as Gleaming Crystal's
-- pages: Rules, Exp., Comfort and Look for the Gleaming mods (a header over
-- each mod's rows), then one page for any other mod with rows.  A row is
-- the engine's own (ManagerState:buildOptionRows: the same value, step and
-- saving as the Mods page, and mod.options_changed for the mod), with what
-- the view shows besides: the label in sentence case, the default, the
-- description, and a lock while another mod holds it (`lockedBy`).
local MODULE = ...
local ROOT = (MODULE or "ModOptions"):gsub("ModOptions$", "")
local Text = require(ROOT .. "Text")

local ModOptions = {}

-- The Gleaming mods' pages, in OPTIONS' order; a page shows when one of its
-- mods is installed with rows.
ModOptions.PAGES = {
  { id = "gleaming.rules", title = "Rules",
    mods = { "gleaming_difficulty", "gleaming_ai", "gleaming_scaling", "gleaming_split", "gleaming_moveset",
      "gleaming_evs", "gleaming_abilities" } },
  { id = "gleaming.exp", title = "Exp.", mods = { "gleaming_exp", "gleaming_shiny" } },
  { id = "gleaming.comfort", title = "Comfort", mods = { "gleaming_comforts", "gleaming_house" } },
  { id = "gleaming.look", title = "Look",
    mods = { "gleaming_ui", "gleaming_battle", "gleaming_menus", "gleaming_party", "gleaming_pokegear" } },
}

-- Each page's description, for the footer.
ModOptions.PAGE_DESC = {
  ["gleaming.rules"] = "Difficulty, the trainers' AI, scaling and the moves.",
  ["gleaming.exp"] = "Experience, the Exp. Share, the level cap and shinies.",
  ["gleaming.comfort"] = "Small helps: repels, healing, saving, your house.",
  ["gleaming.look"] = "Gleaming's look or Crystal's, screen by screen.",
}

-- Mods whose rows stay on their Mods page only (a development tool).
ModOptions.SKIP = { gleaming_debug = true }

-- Words a label keeps in capitals, or writes its own way.
ModOptions.WORDS = { HP = "HP", PP = "PP", TM = "TM", TMS = "TMs", HM = "HM", HMS = "HMs", AI = "AI", EVS = "EVs",
  EV = "EV", EXP = "Exp.", PC = "PC", START = "START", HUD = "HUD", UI = "UI" }

-- "REPEL AGAIN" -> "Repel again", "FREE HMS" -> "Free HMs", "EXP RATE" ->
-- "Exp. rate": Gleaming's labels.  A label with lower case is left alone.
function ModOptions.label(text)
  text = tostring(text or "")
  if text:find("%l") then return text end
  local first = true
  return (text:gsub("[%a']+", function(word)
    local own = ModOptions.WORDS[word]
    local out = own or (first and (word:sub(1, 1) .. word:sub(2):lower()) or word:lower())
    first = false
    return out
  end))
end

-- What each row does, by "modId.key", for the footer.
ModOptions.DESC = {
  ["gleaming_difficulty.difficulty"] = "Hard and Ultra: stronger bosses with full teams.",
  ["gleaming_ai.trainerAi"] = "Trainers pick moves and switch with more sense.",
  ["gleaming_scaling.levelScaling"] = "Trainers' levels follow your Pokemon's.",
  ["gleaming_scaling.wildScaling"] = "Wild Pokemon's levels follow yours too.",
  ["gleaming_scaling.scaleFrom"] = "Scale from the party, or the party and the boxes.",
  ["gleaming_split.split"] = "Each move is physical or special by itself.",
  ["gleaming_moveset.movesets"] = "Gleaming's moves and lists, or Crystal's own.",
  ["gleaming_abilities.abilities"] = "Pokemon have the later games' abilities.",
  ["gleaming_exp.expRate"] = "How much experience a battle gives.",
  ["gleaming_exp.expShare"] = "Held: as Crystal. Party: everyone gets it.",
  ["gleaming_exp.levelCap"] = "No experience past the next leader's ace.",
  ["gleaming_shiny.shinyOdds"] = "The chance a Pokemon is shiny.",
  ["gleaming_house.house"] = "Your house in Cherrygrove, and Nora who sells it.",
  ["gleaming_house.cheap"] = "Every upgrade of the house costs ¥100.",
  ["gleaming_comforts.repelAgain"] = "When a Repel wears off, offers another.",
  ["gleaming_comforts.quickHeal"] = "The nurse heals without the long talk.",
  ["gleaming_comforts.rideMusic"] = "The bike's music keeps playing on the bike.",
  ["gleaming_comforts.autosave"] = "Saves after maps and battles, on the side.",
  ["gleaming_comforts.lastItem"] = "SELECT in battle uses the last item again.",
  ["gleaming_comforts.pageJump"] = "Left and right turn a page in long lists.",
  ["gleaming_comforts.instantText"] = "Text appears a page at a time.",
  ["gleaming_comforts.effectiveness"] = "Marks how well each move hits the foe.",
  ["gleaming_comforts.statTags"] = "Shows stat changes in battle.",
  ["gleaming_comforts.catchRate"] = "The chance a ball catches the foe.",
  ["gleaming_comforts.canEvolve"] = "Marks Pokemon that can evolve now.",
  ["gleaming_comforts.relearn"] = "Relearn moves from the party menu.",
  ["gleaming_comforts.run"] = "Run on foot: holding B, or always.",
  ["gleaming_comforts.freeHms"] = "Field moves without a Pokemon that knows them.",
  ["gleaming_comforts.unlimitedTms"] = "TMs are not used up.",
  ["gleaming_comforts.retryBosses"] = "After losing to a boss, try the battle again.",
  ["gleaming_comforts.giftsToPc"] = "Gifts go to the PC when the party is full.",
  ["gleaming_ui.frame"] = "Every box as a white card. Crystal: the old frame.",
  ["gleaming_ui.speaker"] = "Who speaks on a tab over the dialogue box.",
  ["gleaming_battle.hud"] = "The battle's HP boxes and move box as cards.",
  ["gleaming_menus.startMenu"] = "START as a phone with icons, or Crystal's list.",
  ["gleaming_menus.bag"] = "The bag as cards or a grid with drawings.",
  ["gleaming_menus.mart"] = "The marts as cards, with a how-many panel.",
  ["gleaming_menus.options"] = "This screen. Crystal: the old OPTION screen.",
  ["gleaming_menus.fileCard"] = "Saving and the title menu with your file's card.",
  ["gleaming_party.party"] = "The party as a list with the picked one's card.",
  ["gleaming_party.summary"] = "The summary as Gleaming's tabs.",
  ["gleaming_pokegear.gear"] = "The Pokegear as Gleaming's clock and apps.",
  ["gleaming_pokegear.map"] = "The map redrawn, with a free cursor.",
  ["gleaming_pokegear.book"] = "No limit: every number fits in the phone.",
  ["gleaming_pokegear.stations"] = "Two more radio stations: calm and battle themes.",
  ["gleaming_pokegear.offers"] = "Keep: calls about rematches and gifts wait.",
}

-- Each page's rows (the engine's OptionsMenu row shape), for `game`:
-- { { id, title, tileId, rows } }, the Gleaming pages first.
function ModOptions.pages(game, ManagerState)
  local loader = game and game.mods
  if not (loader and loader.mods) then return {} end
  local proxy = setmetatable({ game = game, cursor = 1 }, { __index = ManagerState })
  local function schemaOf(id)
    local m = loader.mods[id]
    if not m or m.enabled == false or m.failed or ModOptions.SKIP[id] then return nil end
    local ok, schema = pcall(ManagerState.schemaFor, proxy, { id = id, path = m.path,
      options_schema = m.manifest and m.manifest.options_schema })
    return ok and type(schema) == "table" and #schema > 0 and schema or nil
  end
  local function nameOf(id)
    local m = loader.mods[id]
    local name = m and m.manifest and m.manifest.name or id
    return (tostring(name):gsub("^Gleaming ", ""))
  end
  local function rowsOf(id, schema, section)
    local ok, built = pcall(ManagerState.buildOptionRows, proxy, { id = id }, schema)
    if not ok or type(built) ~= "table" then return {} end
    local byKey = {}
    for _, def in ipairs(schema) do if type(def) == "table" and def.key then byKey[def.key] = def end end
    local out = {}
    -- Only the schema's rows: the Mods page's own extras (its reset row)
    -- stay there.
    for _, row in ipairs(built) do
      local def = byKey[row.id]
      if def then out[#out + 1] = ModOptions.decorate(row, def, id, section, proxy) end
    end
    return out
  end
  local pages, taken = {}, {}
  for _, page in ipairs(ModOptions.PAGES) do
    local rows = {}
    for _, id in ipairs(page.mods) do
      taken[id] = true
      local schema = schemaOf(id)
      if schema then
        for _, row in ipairs(rowsOf(id, schema, nameOf(id))) do rows[#rows + 1] = row end
      end
    end
    if #rows > 0 then pages[#pages + 1] = { id = page.id, title = page.title, tileId = page.id, rows = rows } end
  end
  local others = {}
  for _, id in ipairs(loader.order or {}) do
    if not taken[id] and schemaOf(id) then others[#others + 1] = id end
  end
  for _, id in ipairs(others) do
    local rows = rowsOf(id, schemaOf(id), nil)
    if #rows > 0 then
      pages[#pages + 1] = { id = "mod:" .. id, title = nameOf(id), tileId = "mod:" .. id, rows = rows, other = true }
    end
  end
  return pages
end

-- The default's text of schema row `def`.
function ModOptions.defaultText(def)
  if def.type == "toggle" then return def.default and "On" or "Off" end
  if def.type == "choice" then
    for _, choice in ipairs(def.choices or {}) do
      if choice[2] == def.default then return Text.mixedCase(choice[1]) end
    end
    return nil
  end
  if def.default ~= nil then return tostring(def.default) end
  return nil
end

-- The engine's row `row` with what the view shows besides.
function ModOptions.decorate(row, def, modId, section, proxy)
  row.gleamingMod = modId
  row.section = section
  row.label = ModOptions.label(row.label)
  row.romLabel = true
  row.gleamingToggle = def.type == "toggle"
  row.desc = ModOptions.DESC[modId .. "." .. tostring(def.key)] or def.description
  if def.lockedBy then
    local shown = def.choices and def.choices[1] and def.choices[1][1] or "OFF"
    row.gleamingLocked = Text.mixedCase((tostring(shown):match("^(.-):") or shown))
    row.step = function() end
    row.desc = row.desc and (row.desc .. " Held by another mod.") or "Held by another mod."
  else
    row.gleamingDefault = ModOptions.defaultText(def)
    row.gleamingChanged = function()
      local ok, v = pcall(proxy.optionValue, proxy, modId, def)
      return ok and v ~= def.default
    end
  end
  return row
end

-- A page as an OPTIONS screen: the engine's class, `rows` and BACK, editing
-- the parent's options table (the engine's own groups do the same).
function ModOptions.push(OptionsMenu, Strings, game, page)
  local parent = game.stack:top()
  local screen = setmetatable({}, OptionsMenu)
  screen.game = game
  screen.rows = page.rows
  screen.options = parent and parent.options or (game.save and game.save.options) or {}
  screen.index, screen.scroll, screen.sub = 1, 0, true
  screen.view = {}
  for i, row in ipairs(page.rows) do screen.view[i] = row end
  screen.view[#screen.view + 1] = { label = Strings and Strings.source("BACK") or "BACK", cancel = true, id = "cancel" }
  screen.cartTitle, screen.cartTileId = page.title, page.tileId
  game.stack:push(screen)
  return screen
end

-- The top level's page rows, for the ui.options.rows hook: one row a page
-- that A opens.  Gleaming's pages carry section "Gleaming".
function ModOptions.rows(game, OptionsMenu, ManagerState, Strings)
  local out = {}
  for _, page in ipairs(ModOptions.pages(game, ManagerState)) do
    out[#out + 1] = {
      id = page.id, label = page.title, romLabel = true, tileId = page.tileId,
      section = (not page.other) and "Gleaming" or nil,
      desc = page.other and "This mod's options." or ModOptions.PAGE_DESC[page.id],
      activate = function(g)
        -- Built again on opening: a lock or a hidden row may have changed.
        for _, fresh in ipairs(ModOptions.pages(g, ManagerState)) do
          if fresh.id == page.id then return ModOptions.push(OptionsMenu, Strings, g, fresh) end
        end
      end,
    }
  end
  return out
end

return ModOptions
