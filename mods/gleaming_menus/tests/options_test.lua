-- Gleaming Menus PR 5 (docs/dev/ui-plan.md): OPTIONS with every mod's
-- rows.  The labels in sentence case, the pages built from a fake loader's
-- schemas through the engine's real ManagerState rows, a lock, the hook
-- putting the pages first, the view's sections and rows, and the engine's
-- OptionsMenu patched: drawn by the view with OPTIONS GLEAMING, Crystal's
-- after a draw error.  gleaming_ui's small font is a small fake; the real
-- one is the driver's (tests/drivers/options.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local G = { n = 0 }
function G.setColor() end
function G.rectangle() G.n = G.n + 1 end
function G.polygon() end
function G.circle() end
function G.draw() end
function G.push() end
function G.pop() end
function G.translate() end
function G.newImage() return { setFilter = function() end } end
_G.love = rawget(_G, "love") or {}
love.graphics = G
love.image = { newImageData = function() return { setPixel = function() end } end }

local T = require("tests.modkit")
local ModOptions = require("mods.gleaming_menus.src.ModOptions")
local OptionsView = require("mods.gleaming_menus.src.OptionsView")
local OptionIcons = require("mods.gleaming_menus.src.OptionIcons")
local Options = require("mods.gleaming_menus.src.Options")
local Patch = require("mods.gleaming_menus.src.Patch")

local kit = { SmallFont = {
  width = function(t) return #tostring(t) * 4 end,
  fit = function(t, max) return tostring(t):sub(1, math.floor(max / 4)) end,
  print = function() end,
} }
OptionsView.use(kit)

-- ---------------------------------------------------------- labels

do
  local cases = {
    { "REPEL AGAIN", "Repel again" }, { "FREE HMS", "Free HMs" }, { "UNLIMITED TMS", "Unlimited TMs" },
    { "EXP RATE", "Exp. rate" }, { "TRAINER AI", "Trainer AI" }, { "BATTLE HUD", "Battle HUD" },
    { "START MENU", "START menu" }, { "DEXNAV CALL", "DexNav call" }, { "Already mixed", "Already mixed" },
  }
  for _, c in ipairs(cases) do T.eq(ModOptions.label(c[1]), c[2], c[1] .. " reads " .. c[2]) end
  T.eq(ModOptions.defaultText({ type = "toggle", default = true }), "On", "a toggle's default: On")
  T.eq(ModOptions.defaultText({ type = "choice", default = "b", choices = { { "A", "a" }, { "GLEAMING", "b" } } }),
    "Gleaming", "a choice's default: its label in mixed case")
  for _, k in ipairs({ "gleaming.rules", "gleaming.battles",
    "gleaming.exp", "gleaming.comfort", "gleaming.world", "gleaming.look" }) do
    T.check(OptionIcons.ROWS[k] ~= nil, k .. " has its own tile")
    T.check(ModOptions.PAGE_DESC[k] ~= nil, k .. " has its footer")
  end
  T.eq(OptionIcons.lookup("gleaming.comfort.battle").glyph, "heart", "a sub-page takes its page's tile")
  T.eq(OptionIcons.lookup("mod:someone").glyph, "gear", "another mod's page: the gear")
  -- The tree: every mod once as a plain item (its home), sub-pages with a
  -- footer, ids unique, and no row key taken twice.
  local homes, ids, keys = {}, {}, {}
  local function keys_of(placed, id)
    for k in pairs(placed) do if k:sub(1, #id + 1) == id .. "." then return true end end
    return false
  end
  ModOptions.walk(nil, function(page, depth)
    T.check(not ids[page.id], page.id .. " is one page")
    ids[page.id] = true
    if depth > 0 then T.check(page.desc ~= nil, page.id .. " has its footer") end
    for _, item in ipairs(page.items) do
      if item.mod and not item.keys then
        T.check(not homes[item.mod], item.mod .. " has one home")
        homes[item.mod] = page.id
      elseif item.keys then
        for _, key in ipairs(item.keys) do
          T.check(not keys[item.mod .. "." .. key], item.mod .. "." .. key .. " is placed once")
          keys[item.mod .. "." .. key] = true
        end
      end
    end
  end)
  local want = {
    gleaming_house = "gleaming.world", gleaming_clock = "gleaming.world", gleaming_daily = "gleaming.world.daily",
    gleaming_rockets = "gleaming.world", gleaming_celebi = "gleaming.world", gleaming_rematch = "gleaming.world",
    gleaming_wild = "gleaming.world",
    gleaming_comforts = "gleaming.comfort.menus", gleaming_unlocks = "gleaming.comfort.menus",
    gleaming_box = "gleaming.look.box", gleaming_card = "gleaming.look", gleaming_dex = "gleaming.look.dex",
    gleaming_dexnav = "gleaming.look.dex", gleaming_shiny = "gleaming.exp", gleaming_moments = "gleaming.look",
  }
  for id, page in pairs(want) do T.eq(homes[id], page, id .. "'s rows are on " .. page) end
  -- Every mod of this repository that defines rows has a home in the tree
  -- (or is skipped): a new mod left out lands under Other, after every
  -- other author's mod.
  for id in io.popen("ls mods"):lines() do
    local f = io.open("mods/" .. id .. "/main.lua")
    local src = f and f:read("*a") or ""
    if f then f:close() end
    if src:find("options:define", 1, true) and not ModOptions.SKIP[id] then
      T.check(homes[id] or keys_of(keys, id), id .. " has rows in the Gleaming tree, not under Other")
    end
  end
  for _, key in ipairs({ "gleaming_comforts.lastItem", "gleaming_comforts.casual", "gleaming_comforts.repelAgain",
    "gleaming_comforts.autosave" }) do
    T.check(keys[key], key .. " is on a sub-page of its own")
  end
  T.check(ModOptions.DESC["gleaming_house.house"] and ModOptions.DESC["gleaming_house.cheap"],
    "HOUSE and CHEAP IMPROVEMENTS have their footers")
  for name, rows in pairs(OptionIcons.GLYPHS) do
    T.check(OptionIcons.valid(rows), name .. "'s glyph is 10 rows of 10")
  end
end

-- ---------------------------------------------------------- the pages

local ManagerState = require("src.mods.ManagerState")
local Strings = require("src.core.Strings")
local OptionsMenu = require("src.ui.gen2.OptionsMenu")

local stored = { gleaming_comforts = { quickHeal = true } }
local emitted = {}
local schemas = {
  gleaming_comforts = {
    { key = "lastItem", type = "toggle", label = "LAST ITEM", default = true },
    { key = "pageJump", type = "toggle", label = "PAGE JUMP", default = true },
    { key = "repelAgain", type = "toggle", label = "REPEL AGAIN", default = true },
    { key = "quickHeal", type = "toggle", label = "QUICK HEAL", default = false },
    { key = "run", type = "choice", label = "RUN", default = "hold", lockedBy = "gen2run",
      choices = { { "OFF: OTHER MOD", "hold" } } },
  },
  gleaming_exp = { { key = "expRate", type = "choice", label = "EXP RATE", default = 100,
    choices = { { "100%", 100 }, { "50%", 50 } } } },
  gleaming_shiny = { { key = "shinyOdds", type = "choice", label = "SHINY ODDS", default = 512,
    choices = { { "1/512", 512 }, { "1/8192", 8192 } } } },
  gleaming_unlocks = { { key = "info", type = "choice", label = "INFO", default = "story",
    choices = { { "STORY", "story" }, { "ALL", "all" } } } },
  gleaming_daily = { { key = "outbreak", type = "toggle", label = "OUTBREAK", default = true } },
  gleaming_debug = { { key = "x", type = "toggle", label = "X", default = false } },
  someone_else = { { key = "fast", type = "toggle", label = "FAST", default = false } },
}
local function entry(id, name) return { manifest = { id = id, name = name }, path = "mods/" .. id, enabled = true } end
local game = {
  save = { options = {} },
  writeOptions = function() end,
  mods = {
    mods = {
      gleaming_comforts = entry("gleaming_comforts", "Gleaming Comforts"),
      gleaming_exp = entry("gleaming_exp", "Gleaming Exp"),
      gleaming_shiny = entry("gleaming_shiny", "Gleaming Shiny"),
      gleaming_unlocks = entry("gleaming_unlocks", "Gleaming Unlocks"),
      gleaming_daily = entry("gleaming_daily", "Gleaming Daily"),
      gleaming_debug = entry("gleaming_debug", "Gleaming Debug"),
      someone_else = entry("someone_else", "Someone Else"),
      no_rows = entry("no_rows", "No Rows"),
    },
    order = { "someone_else", "gleaming_exp", "gleaming_comforts", "gleaming_shiny", "gleaming_unlocks",
      "gleaming_daily", "gleaming_debug", "no_rows" },
    optionSchemas = schemas,
    modOptions = stored,
    events = { emit = function(_, name, payload) emitted[#emitted + 1] = { name, payload } end },
  },
}

do
  local pages = ModOptions.pages(game, ManagerState)
  local ids = {}
  for _, p in ipairs(pages) do ids[#ids + 1] = p.id end
  T.eq(table.concat(ids, ","), "gleaming.exp,gleaming.comfort,gleaming.world,mod:someone_else",
    "Gleaming pages with rows, then the other mods; no debug, no mod without rows")
  local exp = pages[1]
  T.eq(#exp.rows, 2, "Exp. holds gleaming_exp's and gleaming_shiny's rows")
  T.eq(exp.rows[1].section .. "/" .. exp.rows[2].section, "Exp/Shiny", "a section a mod")
  local comfort = pages[2]
  local subs = {}
  for _, row in ipairs(comfort.rows) do subs[#subs + 1] = row.label .. ">" .. tostring(row.gleamingSub) end
  T.eq(table.concat(subs, ","), "In battle>gleaming.comfort.battle,Walking>gleaming.comfort.walking,"
    .. "Menus and info>gleaming.comfort.menus", "Comfort: three rows that open its sub-pages")
  T.eq(OptionsView.describe(comfort.rows[1], {}).kind, "page", "a sub-page's row shows the page arrow")
  T.eq(comfort.rows[1].section, nil, "Comfort's sub-page rows have no header")
  local battle = ModOptions.find(pages, "gleaming.comfort.battle")
  T.eq(#battle.rows .. ":" .. battle.rows[1].label, "1:Last item", "In battle: only its keys")
  local walking = ModOptions.find(pages, "gleaming.comfort.walking")
  T.eq(#walking.rows .. ":" .. walking.rows[1].label .. "," .. walking.rows[2].label .. "," .. walking.rows[3].label,
    "3:Repel again,Run,Quick heal",
    "Walking: its keys, in the tree's order")
  local menus = ModOptions.find(pages, "gleaming.comfort.menus")
  T.eq(#menus.rows .. ":" .. menus.rows[1].label .. "," .. menus.rows[2].label, "2:Page jump,Info",
    "Menus and info: the rest of Comforts, then Unlocks")
  T.eq(menus.rows[1].section .. "/" .. menus.rows[2].section, "Comforts/Unlocks", "a header a mod there")
  local heal, run, repel = walking.rows[3], walking.rows[2], walking.rows[1]
  T.eq(repel.label, "Repel again", "the label in sentence case")
  T.check(repel.gleamingToggle and repel.desc ~= nil, "a toggle with its description")
  local d = OptionsView.describe(heal, {})
  T.eq(d.kind .. "/" .. d.text .. "/" .. tostring(d.on), "switch/On/true", "QUICK HEAL stored on: a switch, On")
  T.check(d.changed, "QUICK HEAL changed from its default")
  T.eq(d.default, "Off", "its default: Off")
  d = OptionsView.describe(run, {})
  T.eq(d.kind .. "/" .. d.text, "locked/Off", "RUN held by another mod: a lock and Off")
  -- A step: the same value the Mods page sets, and the mod told.
  repel.step(game, 1)
  T.eq(stored.gleaming_comforts.repelAgain, false, "right turns REPEL AGAIN off")
  T.eq(emitted[#emitted][1], "mod.options_changed", "the mod hears of it")
  T.eq(game.save.options.modOptions.gleaming_comforts.repelAgain, false, "kept in the options")
  run.step(game, 1)
  T.eq(stored.gleaming_comforts.run, nil, "a locked row does not step")
  local world = pages[3]
  T.eq(#world.rows .. ":" .. world.rows[1].label .. "/" .. tostring(world.rows[1].section), "1:Daily events/Daily",
    "World: Daily events under its header (no clock or house installed)")
  T.eq(ModOptions.find(pages, "gleaming.world.daily").rows[1].label, "Outbreak", "Daily events: the daily rows")
  local other = pages[4]
  T.eq(other.title, "Someone Else", "another mod's page by its name")
  T.eq(other.rows[1].section, nil, "no headers on another mod's page")
end

-- ---------------------------------------------------------- the hook

do
  local engineRows = { { id = "group.speed", label = "SPEED" }, { label = "BACK", cancel = true, id = "cancel" } }
  local hook = Options.hook({ OptionsMenu = OptionsMenu, ManagerState = ManagerState, Strings = Strings })
  local rows = hook(function(_, r) return r end, game, engineRows)
  T.eq(rows[1].id, "gleaming.exp", "the pages first")
  T.eq(rows[1].section, "Gleaming", "in the Gleaming section")
  T.eq(rows[#rows].id, "cancel", "BACK still last")
  T.eq(rows[4].section, nil, "another mod's page is not Gleaming's")
  T.eq(OptionsView.section(rows[4]), "Other", "it goes under Other")
  local view = { rows[5], rows[4], rows[1], rows[2], rows[3], rows[6] }
  OptionsView.order(view)
  T.eq(view[1].id .. "," .. view[4].id .. "," .. view[5].id, "gleaming.exp,group.speed,mod:someone_else",
    "the order: Gleaming, System, Other, Back")
  -- A page opens over the screen, BACK under its rows.
  local stack = { items = {} }
  function stack:top() return self.items[#self.items] end
  function stack:push(s) self.items[#self.items + 1] = s end
  local parent = { options = { textSpeed = 1 } }
  stack:push(parent)
  local g = setmetatable({ stack = stack }, { __index = game })
  rows[2].activate(g)
  local page = stack:top()
  T.check(page ~= parent and page.sub, "A opens the page")
  T.eq(page.cartTitle, "Comfort", "titled")
  T.check(page.options == parent.options, "editing the screen's own options")
  T.check(page.view[#page.view].cancel, "BACK at the bottom")
  local places = OptionsView.places(page)
  T.eq(places[1].header, nil, "Comfort's sub-page rows: no header")
  -- A sub-page opens over the page, its rows the tree's.
  page.view[3].activate(g)
  local sub = stack:top()
  T.check(sub ~= page and sub.sub, "A on Menus and info opens it")
  T.eq(sub.cartTitle .. "/" .. sub.cartTileId, "Menus and info/gleaming.comfort.menus", "titled, with its id")
  T.check(sub.options == parent.options, "the same options")
  T.eq(sub.view[1].label .. "," .. sub.view[2].label, "Page jump,Info", "its rows")
  T.eq(OptionsView.places(sub)[1].header, "Comforts", "two mods there: a header each")
end

-- ---------------------------------------------------------- the patch

do
  local Menu = {}
  Menu.__index = Menu
  local crystal = 0
  function Menu.new() return setmetatable({ view = { { id = "x", label = "X" } }, index = 1 }, Menu) end
  function Menu.ensureVisible() end
  function Menu.drawPanel() crystal = crystal + 1 end
  function Menu:visible() return self.view end
  local on, broke = true, nil
  Options.install(Patch, { OptionsMenu = Menu }, kit, function() return on end, function(why) broke = why end)
  local m = Menu.new()
  m:drawPanel()
  T.eq(crystal, 0, "OPTIONS GLEAMING: the view draws")
  T.check(Options.drawn > 0, "and counts it")
  on = false
  m:drawPanel()
  T.eq(crystal, 1, "OPTIONS CRYSTAL: Crystal's screen")
  on = true
  m.view = nil
  m.visible = function() error("boom") end
  m:drawPanel()
  T.check(broke ~= nil and crystal == 2, "a draw error: Crystal's screen and the mod told")
end

do
  -- Gold and Silver: a description names the game being played.
  local Text = require("mods.gleaming_menus.src.Text")
  T.eq(Text.forGame("Every box as a white card. Crystal: the old frame.", "gold"),
    "Every box as a white card. Gold: the old frame.", "Gold: Crystal reads Gold")
  T.eq(Text.forGame("Gleaming's look or Crystal's, screen by screen.", "silver"),
    "Gleaming's look or Silver's, screen by screen.", "Silver: Crystal's reads Silver's")
  T.eq(Text.forGame("Gleaming Crystal's own, or Crystal's.", "gold"), "Gleaming Crystal's own, or Gold's.",
    "Gleaming Crystal stays a name")
  T.eq(Text.forGame("Crystal: the old frame.", "crystal"), "Crystal: the old frame.", "Crystal: unchanged")
end

T.finish("gleaming_menus options")
