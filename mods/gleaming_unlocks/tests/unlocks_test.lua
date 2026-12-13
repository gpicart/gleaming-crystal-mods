-- Gleaming Unlocks PR 1 (docs/dev/helpers-plan.md, section 5): the rule
-- (has, owed), the items' records, and the gifts placed on stand-ins for
-- Crystal's leader scripts.  The gift in the real game is
-- tests/drivers/gifts.lua's.
--
-- No ROM: the scripts and the event numbers are typed below.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Unlocks = require("mods.gleaming_unlocks.src.Unlocks")
local Gifts = require("mods.gleaming_unlocks.src.Gifts")

-- ------------------------------------------------------------ the rule

T.eq(#Unlocks.ITEMS, 8, "eight key items")
local save = { inventory = { STAT_SCOPE = 1 } }
T.eq(Unlocks.has(save, "STAT_SCOPE", false), true, "the item in the bag opens its screen")
T.eq(Unlocks.has(save, "EVO_CHIP", false), false, "an item not in the bag keeps it back")
T.eq(Unlocks.has(save, "EVO_CHIP", true), true, "INFO ALL opens everything")
T.eq(Unlocks.has(save, "SOMETHING_ELSE", false), true, "an id the mod does not know is open")
T.eq(Unlocks.has(nil, "EVO_CHIP", false), false, "no save: kept back")

local set = { EVENT_GOT_TM49_FURY_CUTTER = true, EVENT_GOT_TM45_ATTRACT = true }
local owed = Unlocks.owed(save, function(name) return set[name] == true end)
T.eq(table.concat(owed, ","), "TM_RADAR", "owed: Bugsy's past, Whitney's item already in the bag")
T.eq(#Unlocks.owed(nil, function() return true end), 0, "no save: nothing owed")

for _, row in ipairs(Unlocks.ITEMS) do
  T.check(#row.name <= 12, row.id .. ": the name fits Crystal's 12 letters")
  for line in (row.description .. "<NEXT>"):gmatch("(.-)<NEXT>") do
    T.check(#line:gsub("\195\169", "e") <= 18, row.id .. ": a description line fits 18 letters")
  end
  for _, text in ipairs({ row.intro, row.after }) do
    for line in (text .. "\n"):gmatch("(.-)[\n\v\f]") do
      T.check(#line:gsub("\195\169", "e") <= 18, ("%s: %q fits a text box line"):format(row.id, line))
    end
  end
end

local template = { id = "S_S_TICKET", index = 68, source = "ROM", pocket = "KEY_ITEM", fieldMenu = "ITEMMENU_NOUSE",
  canToss = false, price = 0 }
local rec = Unlocks.item(template, Unlocks.BY_ID.NAV_ANTENNA)
T.eq(rec.id, "NAV_ANTENNA", "the record's id")
T.eq(rec.name, "NAV ANTENNA", "the record's name")
T.eq(rec.pocket, "KEY_ITEM", "a key item")
T.eq(rec.index, nil, "no index of the template's")
T.eq(rec.canToss, false, "cannot be tossed")
T.eq(rec.price, 0, "no price")

-- ------------------------------------------------------------ the gifts

local EVENTS = { EVENT_GOT_TM49_FURY_CUTTER = 9, EVENT_GOT_TM24_DRAGONBREATH = 15 }
local INDEX = { TM_RADAR = 251, MOVE_CHIP = 257 }
local function scripts()
  return {
    -- Bugsy: the TM, its event, its line, then closetext.
    bugsy = {
      { op = "verbosegiveitem", item = 241, quantity = 1 },
      { op = "iffalse", script = "full" },
      { op = "setevent", event = 9 },
      { op = "writetext", text = "tm49" },
      { op = "waitbutton" },
      { op = "closetext" },
      { op = "end" },
    },
    -- Clair in her gym: the event, then an sjump to the closing script.
    clair = {
      { op = "setevent", event = 15 },
      { op = "writetext", text = "dragonbreath" },
      { op = "sjump", script = "clair_end" },
    },
    clair_end = { { op = "waitbutton" }, { op = "closetext" }, { op = "end" } },
    other = { { op = "setevent", event = 3 }, { op = "closetext" }, { op = "end" } },
  }
end
local s, texts = scripts(), {}
local placed = Gifts.patch(s, texts, function(n) return EVENTS[n] end, function(id) return INDEX[id] end)
T.eq(placed.TM_RADAR, 1, "Bugsy's gift placed")
T.eq(s.bugsy[6].op, "scall", "the call sits right before closetext")
T.eq(s.bugsy[6].script, Gifts.key("TM_RADAR"), "it calls the TM Radar's gift")
T.eq(placed.MOVE_CHIP, 1, "Clair's gift placed through her sjump")
T.eq(s.clair_end[2].op, "scall", "in the script the sjump goes to")
T.eq(#s.other, 3, "a script with another event is untouched")
T.eq(placed.STAT_SCOPE, 0, "no event known: nothing placed")
local gift = s[Gifts.key("TM_RADAR")]
T.eq(gift[1].op, "checkitem", "the gift checks the bag first")
T.eq(gift[1].item, 251, "for its own item")
T.eq(gift[2].script, Gifts.key("TM_RADAR", "had"), "and ends when the item is there")
T.eq(gift[5].op, "verbosegiveitem", "Crystal's received box")
T.check(texts[Gifts.key("TM_RADAR", "intro")] ~= nil, "the intro line")
T.check(texts[Gifts.key("TM_RADAR", "after")] ~= nil, "the line after")
local again = Gifts.patch(s, texts, function(n) return EVENTS[n] end, function(id) return INDEX[id] end)
T.eq(again.TM_RADAR, 0, "patching again adds nothing")
local calls = 0
for _, c in ipairs(s.bugsy) do if c.op == "scall" then calls = calls + 1 end end
T.eq(calls, 1, "one call in Bugsy's script")

-- ------------------------------------------------------------ the debug tab (PR 3)

do
  local Debug = require("mods.gleaming_unlocks.src.Debug")
  local page
  local api = { addPage = function(p) page = p end }
  local opened, quiet = 0, {}
  local game = { save = { inventory = { TM_X = 1 } }, data = { items = {
    TM_X = { pocket = "TM_HM", tmNumber = 1 }, TM_Y = { pocket = "TM_HM", tmNumber = 2 },
    HM_CUT = { pocket = "TM_HM", tmNumber = 1 }, POTION = { pocket = "ITEM" } } } }
  Debug.register(api, {
    ITEMS = Unlocks.ITEMS,
    owned = function(id, sv) return Unlocks.owned(sv or game.save, id) end,
    openRadar = function() opened = opened + 1 return {} end,
    quiet = function(id, on) quiet[id] = on or nil end,
  })
  T.eq(page and page.id, "gleaming_unlocks", "the Unlocks tab")
  local rows = page.rows()
  local by, labels = {}, {}
  for i, r in ipairs(rows) do by[r.label] = r labels[i] = r.label end
  T.eq(#rows, 2 + #Unlocks.ITEMS + 3, "two key rows, one a key, three TM rows")
  T.eq(labels[1] .. "," .. labels[2] .. "," .. labels[#labels], "All keys,No keys,TM Radar", "first and last")
  local said, touched = nil, 0
  local ctx = { game = game, say = function(t) said = t end, touch = function() touched = touched + 1 end }
  local first = Unlocks.ITEMS[1]
  T.eq(by[first.name].value(ctx), "--", "a key not in the bag")
  by["All keys"].action(ctx)
  T.check(touched > 0, "the save is backed up first")
  T.eq(by[first.name].value(ctx), "Have", "All keys: in the bag")
  by["No keys"].action(ctx)
  T.eq(game.save.inventory[first.id], nil, "No keys: out")
  T.eq(quiet[first.id], true, "and kept from the grant")
  by[first.name].action(ctx)
  T.eq(game.save.inventory[first.id], 1, "one key back")
  T.eq(quiet[first.id], nil, "and the grant may give it again")
  by["Every TM"].action(ctx)
  T.eq(game.save.inventory.TM_Y, 1, "Every TM")
  T.eq(game.save.inventory.HM_CUT, nil, "but no HM")
  by["No TMs"].action(ctx)
  T.eq(game.save.inventory.TM_X, nil, "No TMs")
  by["TM Radar"].action(ctx)
  T.eq(opened, 1, "TM Radar opens it")
  T.check(said ~= nil, "each row says what it did")
end

T.finish("gleaming_unlocks")
