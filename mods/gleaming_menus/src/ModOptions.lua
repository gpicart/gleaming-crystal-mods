-- Every mod's rows in OPTIONS (docs/dev/ui-plan.md, gleaming_menus PR 5;
-- docs/dev/options-tree-plan.md).
--
-- Each mod keeps its rows where the engine puts them (START > MODS, the
-- mod's page); this module adds them to OPTIONS too, as Gleaming Crystal's
-- pages: Challenge, Battles, Exp., Comfort, World and Look for the Gleaming mods (a
-- header over each mod's rows), with sub-pages a row opens where a page
-- would be long, then one page for any other mod with rows.  A row is
-- the engine's own (ManagerState:buildOptionRows: the same value, step and
-- saving as the Mods page, and mod.options_changed for the mod), with what
-- the view shows besides: the label in sentence case, the default, the
-- description, and a lock while another mod holds it (`lockedBy`).
local MODULE = ...
local ROOT = (MODULE or "ModOptions"):gsub("ModOptions$", "")
local Text = require(ROOT .. "Text")

local ModOptions = {}

-- The Gleaming mods' pages, in OPTIONS' order: the tree.  A page's `items`
-- come in order, each one of
--   { mod = id }               the mod's rows that no `keys` item takes
--   { mod = id, keys = {..} }  only those rows of the mod, in that order
--   { sub = page }             a row that opens `page` (same shape), under
--                              the header `header` when it has one
-- A page or a sub-page shows when it has a row; a mod not in the tree gets
-- its own page under Other.
local function mod(id, keys) return { mod = id, keys = keys } end
ModOptions.PAGES = {
  { id = "gleaming.rules", title = "Challenge", items = {
    mod("gleaming_runs"), mod("gleaming_difficulty"), mod("gleaming_ai"), mod("gleaming_scaling") } },
  { id = "gleaming.battles", title = "Battles", items = {
    mod("gleaming_split"), mod("gleaming_moveset"), mod("gleaming_abilities"), mod("gleaming_evs") } },
  { id = "gleaming.exp", title = "Exp.", items = { mod("gleaming_exp"), mod("gleaming_shiny") } },
  { id = "gleaming.comfort", title = "Comfort", items = {
    { sub = { id = "gleaming.comfort.battle", title = "In battle",
      desc = "Last item, effectiveness, catches, retries, casual, beep.", items = {
        mod("gleaming_comforts", { "lastItem", "effectiveness", "statTags", "catchRate", "criticalCatch",
          "retryBosses", "lowHpBeep", "casual" }) } } },
    { sub = { id = "gleaming.comfort.walking", title = "Walking",
      desc = "Repels, running, music, field moves, healing, phone, saving.", items = {
        mod("gleaming_comforts", { "repelAgain", "run", "rideMusic", "freeHms", "quickHeal", "giftsToPc",
          "askNumber", "autosave" }) } } },
    { sub = { id = "gleaming.comfort.menus", title = "Menus and info",
      desc = "Lists, text, evolving, moves, TMs and what you can see.", items = {
        mod("gleaming_comforts"), mod("gleaming_unlocks") } } } } },
  { id = "gleaming.world", title = "World", items = {
    mod("gleaming_clock"),
    { header = "Daily", sub = { id = "gleaming.world.daily", title = "Daily events",
      desc = "Outbreaks, weather, alphas, trainers, missions, gifts.", items = { mod("gleaming_daily") } } },
    mod("gleaming_wild"), mod("gleaming_house"), mod("gleaming_rockets"), mod("gleaming_celebi"),
    mod("gleaming_rematch") } },
  { id = "gleaming.look", title = "Look", items = {
    { header = "Screens", sub = { id = "gleaming.look.menus", title = "Menus",
      desc = "START, bag, marts, OPTIONS, saving and PC.", items = { mod("gleaming_menus") } } },
    { header = "Screens", sub = { id = "gleaming.look.party", title = "Party",
      desc = "The party menu and the summary.", items = { mod("gleaming_party") } } },
    { header = "Screens", sub = { id = "gleaming.look.pokegear", title = "Pokegear",
      desc = "The Pokegear, its map, the phone and the radio.", items = { mod("gleaming_pokegear") } } },
    { header = "Screens", sub = { id = "gleaming.look.box", title = "PC boxes",
      desc = "The PC boxes, START's BOX row and a full box.", items = { mod("gleaming_box") } } },
    { header = "Screens", sub = { id = "gleaming.look.dex", title = "Pokedex",
      desc = "The Pokedex, and the DexNav's call and chain.", items = { mod("gleaming_dex"),
        mod("gleaming_dexnav") } } },
    mod("gleaming_ui"), mod("gleaming_battle"), mod("gleaming_voxel"), mod("gleaming_card"),
    mod("gleaming_moments") } },
}

-- Each top-level page's description, for the footer.
ModOptions.PAGE_DESC = {
  ["gleaming.rules"] = "Run rules, difficulty, the trainers' AI and scaling.",
  ["gleaming.battles"] = "Battles as in the later games: split, moves, abilities.",
  ["gleaming.exp"] = "Experience, the Exp. Share, the level cap and shinies.",
  ["gleaming.comfort"] = "Small helps in battle, on the way and in the menus.",
  ["gleaming.world"] = "The clock, daily events, wild Pokemon, house, Rockets.",
  ["gleaming.look"] = "Gleaming's look or Crystal's, screen by screen.",
}

-- Every mod the tree places, and every page and sub-page by id.
function ModOptions.walk(pages, fn, depth)
  for _, page in ipairs(pages or ModOptions.PAGES) do
    fn(page, depth or 0)
    for _, item in ipairs(page.items or {}) do
      if item.sub then ModOptions.walk({ item.sub }, fn, (depth or 0) + 1) end
    end
  end
end

-- Mods whose rows stay on their Mods page only (a development tool).
ModOptions.SKIP = { gleaming_debug = true }

-- Words a label keeps in capitals, or writes its own way.
ModOptions.WORDS = { HP = "HP", PP = "PP", TM = "TM", TMS = "TMs", HM = "HM", HMS = "HMs", AI = "AI", EVS = "EVs",
  EV = "EV", EXP = "Exp.", PC = "PC", START = "START", HUD = "HUD", UI = "UI", DEXNAV = "DexNav" }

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
  ["gleaming_runs.nuzlocke"] = "One catch per area. A Pokemon that faints is gone.",
  ["gleaming_runs.challenge"] = "Monotype, Solo, No Items, Hardcore or Inverse.",
  ["gleaming_runs.randomizer"] = "The wild Pokemon, or trainers' too, and the seed.",
  ["gleaming_runs.starter"] = "Any: you choose the three Pokemon in Elm's lab.",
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
  ["gleaming_shiny.shinyTrainers"] = "Some trainers' Pokemon are shiny.",
  ["gleaming_comforts.criticalCatch"] = "A ball can make a critical capture.",
  ["gleaming_comforts.casual"] = "Trainers pay twice the prize money.",
  ["gleaming_unlocks.info"] = "Story: key items open info. All: open from the start.",
  ["gleaming_clock.dayLength"] = "How many real minutes a game day lasts.",
  ["gleaming_daily.outbreak"] = "Each day a route has an outbreak of one Pokemon.",
  ["gleaming_daily.weather"] = "Each day brings its own weather.",
  ["gleaming_daily.alpha"] = "A far stronger wild Pokemon waits on a route daily.",
  ["gleaming_daily.wanderer"] = "A wandering trainer to battle each day.",
  ["gleaming_daily.challenger"] = "After Red, a challenger for your title at Indigo.",
  ["gleaming_daily.missions"] = "Three missions a day, on a Pokemon Center board.",
  ["gleaming_daily.market"] = "A seller in the Underground with new goods daily.",
  ["gleaming_daily.gift"] = "Your PC's MYSTERY GIFT gives a gift once a day.",
  ["gleaming_rockets.heists"] = "Team Rocket comes back to take a place.",
  ["gleaming_rockets.teams"] = "The story's Rocket battles with new teams.",
  ["gleaming_rockets.executives"] = "Archer, Ariana, Proton and Petrel by name.",
  ["gleaming_celebi.celebi"] = "The GS Ball, Celebi at the shrine and the trip back.",
  ["gleaming_wild.wild"] = "Mixed: Gold's and Silver's wild Pokemon too.",
  ["gleaming_rematch.rematch"] = "Trainers you beat can battle you again.",
  ["gleaming_rematch.leaders"] = "After Red, the leaders battle you again.",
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
  ["gleaming_comforts.tradeEvos"] = "Trade evolutions happen without a trade.",
  ["gleaming_comforts.relearn"] = "Relearn moves from the party menu.",
  ["gleaming_comforts.run"] = "Run on foot: holding B, or always.",
  ["gleaming_comforts.freeHms"] = "Field moves without a Pokemon that knows them.",
  ["gleaming_comforts.unlimitedTms"] = "TMs are not used up.",
  ["gleaming_comforts.retryBosses"] = "After losing to a boss, try the battle again.",
  ["gleaming_comforts.lowHpBeep"] = "The low HP alarm: 3 seconds, always or never.",
  ["gleaming_comforts.giftsToPc"] = "Gifts go to the PC when the party is full.",
  ["gleaming_comforts.askNumber"] = "Trainers ask for your number right after a battle.",
  ["gleaming_ui.frame"] = "Every box as a white card. Crystal: the old frame.",
  ["gleaming_ui.speaker"] = "Who speaks on a tab over the dialogue box.",
  ["gleaming_ui.menus"] = "Boxes with a cursor: soft highlight, mixed case.",
  ["gleaming_ui.sign"] = "The place's name as a card. Crystal: the board.",
  ["gleaming_battle.hud"] = "The battle's HP boxes and move box as cards.",
  ["gleaming_voxel.battleFx"] = "3D battles: moves shake and flash the whole field.",
  ["gleaming_menus.startMenu"] = "START as a phone with icons, or Crystal's list.",
  ["gleaming_menus.bag"] = "The bag as cards or a grid with drawings.",
  ["gleaming_menus.mart"] = "The marts as cards, with a how-many panel.",
  ["gleaming_menus.options"] = "This screen. Crystal: the old OPTION screen.",
  ["gleaming_menus.fileCard"] = "Saving and the title menu with your file's card.",
  ["gleaming_menus.mail"] = "Letters as a sheet, MAILBOX as cards.",
  ["gleaming_menus.naming"] = "The naming screen and the mail's keys as cards.",
  ["gleaming_menus.pc"] = "Item PC, decor, Mom's bank, lifts and Day-Care.",
  ["gleaming_menus.newGame"] = "The new game's clock and boy or girl as cards.",
  ["gleaming_box.boxes"] = "The PC boxes as Gleaming's grid, or Crystal's.",
  ["gleaming_box.start"] = "A BOX row in START opens the boxes anywhere.",
  ["gleaming_box.full"] = "Next: a catch goes on to the next box with room.",
  ["gleaming_card.card"] = "The trainer card as Gleaming's licence.",
  ["gleaming_moments.moments"] = "Evolving, hatching and the Hall of Fame on a stage.",
  ["gleaming_dex.dex"] = "The Pokedex as Gleaming's screens.",
  ["gleaming_dexnav.call"] = "The DexNav's card can call a wild Pokemon out.",
  ["gleaming_dexnav.chain"] = "Beating or catching one kind in a row builds a chain.",
  ["gleaming_party.party"] = "The party as a list with the picked one's card.",
  ["gleaming_party.summary"] = "The summary as Gleaming's tabs.",
  ["gleaming_pokegear.gear"] = "The Pokegear as Gleaming's clock and apps.",
  ["gleaming_pokegear.map"] = "The map redrawn, with a free cursor.",
  ["gleaming_pokegear.fly"] = "Fly map: a ring on each place to fly.",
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
  -- The rows the tree's `keys` items take, by mod, so that a mod's plain
  -- item holds only the rest.
  local claimed = {}
  ModOptions.walk(ModOptions.PAGES, function(page)
    for _, item in ipairs(page.items or {}) do
      if item.mod and item.keys then
        claimed[item.mod] = claimed[item.mod] or {}
        for _, key in ipairs(item.keys) do claimed[item.mod][key] = true end
      end
    end
  end)
  local taken = {}
  local function build(page)
    local rows, subs = {}, {}
    for _, item in ipairs(page.items or {}) do
      if item.sub then
        local sub = build(item.sub)
        if sub then
          subs[#subs + 1] = sub
          rows[#rows + 1] = { id = sub.id, label = sub.title, romLabel = true, section = item.header,
            desc = item.sub.desc, gleamingSub = sub.id }
        end
      elseif item.mod then
        taken[item.mod] = true
        local schema = schemaOf(item.mod)
        if schema then
          local built = rowsOf(item.mod, schema, nameOf(item.mod))
          if item.keys then
            local byKey = {}
            for _, row in ipairs(built) do byKey[row.id] = row end
            for _, key in ipairs(item.keys) do
              if byKey[key] then rows[#rows + 1] = byKey[key] end
            end
          else
            local mine = claimed[item.mod] or {}
            for _, row in ipairs(built) do
              if not mine[row.id] then rows[#rows + 1] = row end
            end
          end
        end
      end
    end
    if #rows == 0 then return nil end
    return { id = page.id, title = page.title, tileId = page.id, rows = rows, subs = subs }
  end
  local pages = {}
  for _, page in ipairs(ModOptions.PAGES) do
    local built = build(page)
    if built then pages[#pages + 1] = built end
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
    -- A mod that holds its own row (a rule set at New Game) says why.
    local note = def.lockNote or "Held by another mod."
    row.desc = row.desc and (row.desc .. " " .. note) or note
  else
    row.gleamingDefault = ModOptions.defaultText(def)
    row.gleamingChanged = function()
      local ok, v = pcall(proxy.optionValue, proxy, modId, def)
      return ok and v ~= def.default
    end
  end
  return row
end

-- The built page or sub-page `id` in `pages`, or nil.
function ModOptions.find(pages, id)
  for _, page in ipairs(pages or {}) do
    if page.id == id then return page end
    local found = ModOptions.find(page.subs, id)
    if found then return found end
  end
  return nil
end

-- Opens page or sub-page `id` over the screen, built again on opening: a
-- lock or a hidden row may have changed.
function ModOptions.open(OptionsMenu, ManagerState, Strings, game, id)
  local page = ModOptions.find(ModOptions.pages(game, ManagerState), id)
  if page then return ModOptions.push(OptionsMenu, ManagerState, Strings, game, page) end
end

-- A page as an OPTIONS screen: the engine's class, `rows` and BACK, editing
-- the parent's options table (the engine's own groups do the same).  A row
-- that opens a sub-page is given its `activate` here.
function ModOptions.push(OptionsMenu, ManagerState, Strings, game, page)
  local parent = game.stack:top()
  local screen = setmetatable({}, OptionsMenu)
  screen.game = game
  for _, row in ipairs(page.rows) do
    if row.gleamingSub and not row.activate then
      local id = row.gleamingSub
      row.activate = function(g) return ModOptions.open(OptionsMenu, ManagerState, Strings, g, id) end
    end
  end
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
      activate = function(g) return ModOptions.open(OptionsMenu, ManagerState, Strings, g, page.id) end,
    }
  end
  return out
end

return ModOptions
