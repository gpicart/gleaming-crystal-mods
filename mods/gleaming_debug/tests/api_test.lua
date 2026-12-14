-- The mod as the loader runs it (main.lua with a stand-in `mod`, the
-- engine's real hook chain): DEBUG at the end of START, the root page, the
-- heal, the warp's page, the Mods page, and the API other mods use.
package.path = "./?.lua;" .. package.path
local FakeMod = dofile("mods/gleaming_debug/tests/FakeMod.lua")
local Backup = require("mods.gleaming_debug.src.Backup")
local Debug = require("mods.gleaming_debug.src.Debug")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end

-- The save's file, in memory.
local files = { ["saves/crystal/slot1.lua"] = "return {}" }
local fs = {
  getInfo = function(p) return files[p] and {} or nil end,
  read = function(p) return files[p] end,
  write = function(p, body) files[p] = body return true end,
}
Backup.slot = function() return "saves/crystal/slot1.lua", fs end

local mod = FakeMod.new()
local main = dofile("mods/gleaming_debug/main.lua")
main(mod)
local api = mod.exports
for _, name in ipairs({ "addRow", "addPage", "list", "number", "battle", "touch", "monRow" }) do
  check(type(api[name]) == "function", "exports.%s", name)
end

-- START: the row is the last one, after another mod's.
mod.hooks:wrap("ui.start_menu.items", function(nextFn, game, items)
  local out = nextFn(game, items)
  out[#out + 1] = { label = "OTHER" }
  return out
end, 10)
local items = mod.hooks:call("ui.start_menu.items", function(_, it) return it end, {},
  { { label = "POKéMON" }, { label = "QUIT" } })
check(#items == 4 and items[4].label == "DEBUG", "DEBUG is the last row of START (%s)", tostring(items[#items].label))
check(type(items[4].onSelect) == "function", "the row opens the menu")

-- A game: a stack, a party, a world that heals and warps, two other mods.
local stack = { items = {} }
function stack.push(_, x) stack.items[#stack.items + 1] = x end
function stack.pop(_) stack.items[#stack.items] = nil end
function stack.top(_) return stack.items[#stack.items] end
function stack.clear(_) stack.items = {} end
local healed = 0
local party = { { hp = 1, maxHp = 30 }, { hp = 0, maxHp = 20 } }
local loader = {
  optionSchemas = {
    gleaming_split = { { key = "split", type = "toggle", label = "SPLIT", default = true } },
    plain_mod = {},
  },
  modOptions = {},
  status = function()
    return { loaded = {
      { id = "gleaming_debug", name = "Gleaming Debug" },
      { id = "gleaming_split", name = "Gleaming Split" },
      { id = "plain_mod", name = "Plain Mod" },
    } }
  end,
}
local game = {
  stack = stack,
  mods = loader,
  save = { party = party, options = {} },
  data = { gen2Landmarks = { order = { "SPECIAL_MAP", "NEW_BARK_TOWN" },
    landmarks = { NEW_BARK_TOWN = { name = "NEW BARK\nTOWN" } } } },
  world = {
    map = { id = "NEW_BARK_TOWN", def = { landmark = 1 } },
    maps = { NEW_BARK_TOWN = { landmark = 1, environment = "TOWN" },
      ELMS_LAB = { landmark = 1, environment = "INDOOR" } },
    healParty = function() healed = healed + 1 for _, m in ipairs(party) do m.hp = m.maxHp end end,
  },
}
local function top() return stack:top() end
local function press(key) top():step(function(k) return k == key end) end
local function labels(page)
  local out = {}
  for i, r in ipairs(page.rows) do out[i] = r.label end
  return table.concat(out, ",")
end

-- Another mod's root row (order 25: after the menu's own Party row).
local touched
api.addRow({ order = 25, label = "Tools", value = function() return "2 mons" end,
  action = function(ctx) touched = ctx.touch() ctx.say("party opened") end })
api.addRow({ order = 99, label = "Broken", action = function() error("oops") end })

items[4].onSelect(game)
local root = top()
check(root and root.rows, "the root page is up")
check(labels(root) == "Warp to map,Party,Tools,Items,Money,Badges,Battle,Switches,Heal party,Mods,Broken",
  "the root's rows in order (%s)", labels(root))
check(root.rows[1].value == "NEW BARK TOWN", "the warp shows where the player is (%s)", tostring(root.rows[1].value))
check(root.rows[3].value == "2 mons", "another mod's value")
check(root.rows[9].value == "2 Pok\xc3\xa9mon", "the heal counts the party (%s)", tostring(root.rows[9].value))
check(root.rows[10].value == "2 installed", "the Mods row counts the other mods (%s)", tostring(root.rows[10].value))
check(root.rows[8].value == "0 on", "no switch is on at the start (%s)", tostring(root.rows[8].value))

-- The heal: the backup first, then the party.
root.index = 9
press("a")
check(healed == 1 and party[2].hp == 20, "Heal party heals")
check(files["saves/crystal/slot1.lua.pre-debug"] == "return {}", "the first change backed the save up")
check(root.note == "Party healed", "the footer says so")
files["saves/crystal/slot1.lua"] = "return { changed = true }"
root.index = 3
press("a")
check(touched == "done", "a later touch does not copy again (%s)", tostring(touched))
check(files["saves/crystal/slot1.lua.pre-debug"] == "return {}", "the backup stays the first one")
check(root.note == "party opened", "ctx.say writes the footer")
root.index = 11
press("a")
check(root.note and root.note:find("Failed", 1, true), "a failing row says so, the menu stays (%s)",
  tostring(root.note))

-- The warp's page: a tab a region, a landmark with two maps opens them.
root.index = 1
press("a")
local warp = top()
check(warp ~= root and warp.title == "Warp", "the warp's page")
check(#warp.tabs == 3, "Johto, Kanto, Other")
check(warp.rows[1].label == "NEW BARK TOWN" and warp.rows[1].value == "2 maps", "a landmark row (%s)",
  tostring(warp.rows[1].value))
press("a")
local mapsPage = top()
check(mapsPage.rows[1].label == "New Bark Town" and mapsPage.rows[2].label == "Elms Lab", "outside first")
local warped
game.world.warpToMapId = function(_, id, x, y, facing) warped = { id, x, y, facing } return true end
local Warp = require("mods.gleaming_debug.src.Warp")
local landingFor = Warp.landingFor
Warp.landingFor = function() return 4, 5, "spawn" end
press("down")
press("a")
check(warped and warped[1] == "ELMS_LAB" and warped[4] == "down", "A warps")
check(#stack.items == 0, "the menus close on a warp")
Warp.landingFor = landingFor

-- The Mods page: a card per mod with something to show; A opens its page.
items[4].onSelect(game)
root = top()
root.index = 10
press("a")
local mods = top()
local function cardLabels(p)
  local t = {}
  for i, c in ipairs(p.cards or {}) do t[i] = c.label end
  return table.concat(t, ",")
end
check(mods.title == "Mods" and cardLabels(mods) == "Split", "one card: Split (%s)", cardLabels(mods))
check(mods.cards[1].value == "On", "the card shows the first row's value (%s)", tostring(mods.cards[1].value))
press("a")
local split = top()
check(split ~= mods and split.title == "Split", "A opens the mod's page (%s)", tostring(split.title))
check(split.rows[1].label == "SPLIT" and split.rows[1].value == "On", "the toggle shows On")
press("a")
check(loader.modOptions.gleaming_split.split == false and split.rows[1].value == "Off", "A flips it")
press("b")
check(top() == mods and mods.cards[1].value == "Off", "back on the cards, the card says Off (%s)",
  tostring(mods.cards[1].value))
press("b")
-- SPLIT on again: Mods, its card, the toggle.
root.index = 10
press("a")
press("a")
press("a")
press("b")
press("b")

-- A page of a mod's own joins its card; a mod with only a page gets one.
api.addPage({ id = "gleaming_split", rows = { { label = "Show category", value = "Crunch" } } })
api.addPage({ id = "plain_mod", title = "Plain", rows = function() return { { label = "Do it",
  action = function(ctx) ctx.say("did it") end } } end })
press("a")
mods = top()
check(cardLabels(mods) == "Split,Plain", "two cards now (%s)", cardLabels(mods))
check(mods.cards[2].value == "1 row", "a card with no value counts its rows (%s)", tostring(mods.cards[2].value))
press("a")
check(labels(top()) == "SPLIT,Show category", "options first, then the page's rows (%s)", labels(top()))
press("b")
press("right")
check(mods.index == 2, "right goes to the next card")
press("a")
local plain = top()
check(labels(plain) == "Do it", "the other mod's page (%s)", labels(plain))
press("a")
check(plain.note == "did it", "a page row runs")
press("b")
press("b")
root.index = 10
press("a")
check(top().index == 2, "the page comes back on the last card")
press("b")

-- list and number, as other mods open them.
local picked
local page = api.list({ title = "Pick", rows = { { label = "Tackle" }, { label = "Ember" } },
  onPick = function(row, ctx) picked = row.label ctx.say("picked") end })
check(page and top() == page, "list opens a page")
press("down")
press("a")
check(picked == "Ember" and page.note == "picked", "onPick gets the row")
press("b")
local value
local number = api.number({ title = "Level", min = 1, max = 100, value = 5,
  onSet = function(v, ctx) value = v ctx.say("set") end })
check(number and top() == number, "number opens a page")
press("up")
press("a")
check(value == 6 and top() == root and root.note == "set", "onSet gets the value and the page under it")
local ok, why = api.battle({ wild = { species = "PIKACHU", level = 5 } })
check(ok == nil and type(why) == "string", "battle answers why it cannot fight here (%s)", tostring(why))

-- Without an open menu, list and number say why.
Debug.game = nil
local none, reason = api.list({})
check(none == nil and reason, "list needs the menu open")

-- monRow: a mod's row in place of one of the party editor's.
api.monRow({ replaces = "Stat exp", label = "EVs", value = function() return "1" end })
api.monRow({ replaces = "Stat exp", label = "EVs", value = function() return "2" end })
check(api.Debug.monRows["Stat exp"].value() == "2", "a second monRow for the same row replaces the first")
check(not pcall(api.monRow, { label = "EVs" }), "monRow needs the row it replaces")
api.monRow({ after = "Shiny", label = "Ability", value = function() return "1" end })
api.monRow({ after = "Shiny", label = "Ability", value = function() return "2" end })
check(#api.Debug.monAdds == 1 and api.Debug.monAdds[1].value() == "2",
  "a new row (after): a second one with the same label replaces the first")

if failures > 0 then
  io.stderr:write(("%d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("api: %d checks passed"):format(checks))
