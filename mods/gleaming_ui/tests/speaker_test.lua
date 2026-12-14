-- Gleaming UI PR 2 (docs/dev/ui-plan.md): the speaker's tab and the YES/NO
-- highlight.  The parsing of Crystal's "NAME: " texts, the tab and the
-- highlight's places, and the patches on the engine's real TextBox.new
-- with the mod loaded by gen1recomp's own loader; the drawing on stand-ins
-- for TextBox.draw, ChoiceBox.draw and Font.drawBox.  love.graphics is
-- stood in for and records what is drawn.  The real game is the driver's
-- (tests/drivers/speaker.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local G = { rects = {}, color = { 1, 1, 1, 1 }, shader = nil }
function G.getColor() return G.color[1], G.color[2], G.color[3], G.color[4] end
function G.setColor(r, g, b, a) G.color = { r, g, b, a or 1 } end
function G.rectangle(mode, x, y, w, h)
  G.rects[#G.rects + 1] = { mode = mode, x = x, y = y, w = w, h = h,
    c = { math.floor(G.color[1] * 255 + 0.5), math.floor(G.color[2] * 255 + 0.5), math.floor(G.color[3] * 255 + 0.5) } }
end
function G.getShader() return G.shader end
function G.setShader(s) G.shader = s end
function G.draw() end
_G.love = rawget(_G, "love") or {}
love.graphics = G

local T = require("tests.modkit")
local MOD = "mods/gleaming_ui"
local Speaker = require("mods.gleaming_ui.src.Speaker")
local Palette = require("mods.gleaming_ui.src.Palette")
local SmallFont = require("mods.gleaming_ui.src.SmallFont")

-- The page's text a box shows, for the checks.
local function pageText(box)
  local out = {}
  for _, page in ipairs(box.pages or {}) do
    if type(page) == "table" then
      for _, line in ipairs(page) do out[#out + 1] = tostring(type(line) == "table" and (line.text or "") or line) end
    else out[#out + 1] = tostring(page) end
  end
  return table.concat(out, "\n")
end

local function same(a, b) return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
local function reset() G.rects = {} end
local function has(colour)
  for _, r in ipairs(G.rects) do if same(r.c, colour) then return true end end
  return false
end

-- ---------------------------------------------------------- the names

do
  local function name(p) return (Speaker.split(p)) end
  T.eq(name("ELM: Hello!"), "ELM", "Crystal's ELM: ")
  T.eq(select(2, Speaker.split("ELM: Hello!")), "Hello!", "and the text without it")
  T.eq(name("{PLAYER}: Yes!"), "{PLAYER}", "the player's token")
  T.eq(name("{RIVAL}: …"), "{RIVAL}", "the rival's token")
  T.eq(name("PROF.OAK: Oh!"), "PROF.OAK", "a name with a dot")
  T.eq(name("MR.FUJI: Hm."), "MR.FUJI", "MR.FUJI")
  T.eq(name("FARFETCH'D: Kwaa!"), "FARFETCH'D", "a name with an apostrophe")
  T.eq(name("AMY & MAY: Hi!"), "AMY & MAY", "two people")
  T.eq(name("Boy: E-he-he…"), "Boy", "a diary's Boy")
  T.eq(name("LEADER: CHUCK"), nil, "a gym's sign is not a person")
  T.eq(name("1F: SERVICE COUNTER"), nil, "a floor is not a person")
  T.eq(name("WINS: 2"), nil, "a record is not a person")
  T.eq(name("Remember this: x"), nil, "a sentence is not a name")
  T.eq(name("A POKéMON may be\nable to move this."), nil, "no colon, no name")
  T.eq(name("Want to use\nSTRENGTH: now?"), nil, "a colon past the first line")
  T.eq(name("AN EXTREMELY LONG NAME: hi"), nil, "longer than 16 is not a name")

  local text, names = Speaker.parse("ELM: Hi!\fHow are you?\f{PLAYER}: Fine.")
  T.eq(text, "Hi!\fHow are you?\fFine.", "every paragraph's name is taken off")
  T.eq(table.concat({ tostring(names[1]), tostring(names[2]), tostring(names[3]) }, ","),
    "ELM,false,{PLAYER}", "and kept paragraph by paragraph")
  text = Speaker.parse("No one speaks.")
  T.eq(text, "No one speaks.", "a text without names is left alone")

  T.eq(Speaker.trainerName("YOUNGSTER", "JOEY"), "YOUNGSTER JOEY", "a trainer: class and name")
  T.eq(Speaker.trainerName("RIVAL", "?"), "RIVAL", "a ? name is left out")
  T.eq(Speaker.trainerName("POKéMANIAC", nil), "POKéMANIAC", "no name: the class")
  T.eq(Speaker.trainerName(nil, nil), nil, "nothing: no tab")
  T.eq(Speaker.trainerName("<PK><MN> TRAINER", "RED"), "PKMN TRAINER RED", "Crystal's PK MN glyphs")
end

-- ---------------------------------------------------------- the places

do
  local x, y, w, h = Speaker.rect(0, 12, 20)
  T.eq(x .. "," .. y .. "," .. w .. "," .. h, "7,91,30,12", "the tab: 7 in, 5 over the dialogue box")
  x, y, w, h = Speaker.highlightRect(14, 7, 6, 2)
  T.eq(x .. "," .. y .. "," .. w .. "," .. h, "117,70,36,12", "YES on Crystal's YES/NO box at (14, 7)")
  T.eq(Speaker.highlightRow({ firstItem = 2, index = 1 }), 2, "YES picked: the first row")
  T.eq(Speaker.highlightRow({ firstItem = 2, index = 2 }), 4, "NO picked: two rows down")
  T.eq(Speaker.label("CANCEL"), "Cancel", "a label in mixed case")
  T.eq(Speaker.label("PC"), "PC", "PC stays in capitals")
  T.eq(Speaker.label("Yes"), "Yes", "a mixed-case label is left alone")
  T.check(SmallFont.width("PKMN TRAINER RED") <= Speaker.MAX_WIDTH, "Crystal's longest trainer tab fits")
  T.eq(Speaker.current({ gleamingSpeaker = "ELM" }), "ELM", "one name for the whole box")
  T.eq(Speaker.current({ gleamingSpeakerAt = { "ELM", false }, pageIndex = 2 }), nil, "a page without one")
  T.eq(Speaker.current({ gleamingSpeakerAt = { "ELM", false }, pageIndex = 1 }), "ELM", "page by page")
end

-- ---------------------------------------------------------- the mod, on the real TextBox.new

local run = T.sdk.loadMods({ MOD }, { generation = 2 })
local entry = run.mods.gleaming_ui
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local kit = run.loader.exports.gleaming_ui
T.eq(kit.tabOn(), true, "SPEAKER TAB is on by default")
T.check(kit.Speaker == Speaker or (kit.Speaker and kit.Speaker.as) and true or false, "Speaker is exported")

local function setOption(key, value)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_ui = run.loader.modOptions.gleaming_ui or {}
  run.loader.modOptions.gleaming_ui[key] = value
end

local TextBox = require("src.render.TextBox")
local game = { save = { generation = 2, playerName = "GOLD", rivalName = "SILVER" }, options = {} }
do
  local ok, box = pcall(TextBox.new, game, "ELM: Hello!\nHow are you?", function() end)
  T.check(ok and type(box) == "table", "TextBox.new still makes a box (" .. tostring(not ok and box or "") .. ")")
  if ok and type(box) == "table" then
    T.eq(box.gleamingSpeaker, "ELM", "the box carries ELM")
    T.check(pageText(box):find("Hello!", 1, true) ~= nil and not pageText(box):find("ELM:", 1, true),
      "and its text has no ELM:")
  end
  ok, box = pcall(TextBox.new, game, "Nothing to see.", function() end)
  T.check(ok and box.gleamingSpeaker == nil, "no name, no tab")
  ok, box = pcall(kit.Speaker.as, "YOUNGSTER JOEY", TextBox.new, game, "I'm the best!", function() end)
  T.check(ok and box.gleamingSpeaker == "YOUNGSTER JOEY", "an armed name: the trainer's")
  ok, box = pcall(TextBox.new, game, "Next box.", function() end)
  T.check(ok and box.gleamingSpeaker == nil, "and it is used once")
  setOption("speaker", false)
  T.eq(kit.tabOn(), false, "SPEAKER TAB off")
  ok, box = pcall(TextBox.new, game, "ELM: Hello!", function() end)
  T.check(ok and box.gleamingSpeaker == nil, "off: no tab")
  T.check(ok and pageText(box):find("ELM:", 1, true) ~= nil, "off: the name stays in the text, as in Crystal")
  setOption("speaker", true)
end

-- ---------------------------------------------------------- drawing, on stand-ins

do
  local Patch = require("mods.gleaming_ui.src.Patch")
  SmallFont.print = function() end
  local tab, frame = true, true
  local order = {}
  local engine = {
    TextBox = { new = function(_, text) return { text = text } end, draw = function() order[#order + 1] = "box" end },
    ChoiceBox = {},
    Font = { drawBox = function() order[#order + 1] = "card" end },
    UIVisibility = { bottomVisible = function() return true end },
  }
  local shown
  function engine.ChoiceBox.draw(self)
    engine.Font.drawBox(self.tx, self.ty, self.tw, self.th)
    order[#order + 1] = "labels"
    shown = table.concat(self.labels or {}, "/")
  end
  Speaker.install(Patch, engine, function() return tab end, function() return frame end)

  local box = engine.TextBox.new({}, "BUENA: Hi!")
  box.boxTx, box.boxTy = 0, 12
  reset(); order = {}
  engine.TextBox.draw(box)
  T.check(has(Palette.COL.bar), "the tab: the dark bar")
  T.eq(order[1], "box", "drawn over the box")
  local top = math.huge
  for _, r in ipairs(G.rects) do top = math.min(top, r.y) end
  T.eq(top, 91, "its top 5 over the box")
  tab = false
  reset()
  engine.TextBox.draw(box)
  T.check(not has(Palette.COL.bar), "SPEAKER TAB off: none")
  tab = true

  local choice = { tx = 14, ty = 7, tw = 6, th = 5, firstItem = 1, index = 2, labels = { "YES", "NO" } }
  G.color = { 0, 0, 0, 1 }
  reset(); order = {}
  local seen
  local drawRect = G.rectangle
  G.rectangle = function(...)
    if not seen then seen = #order end
    return drawRect(...)
  end
  engine.ChoiceBox.draw(choice)
  G.rectangle = drawRect
  T.check(has(Palette.COL.picked), "the YES/NO highlight")
  T.eq(seen, 1, "drawn after the card and before the labels")
  local hy = math.huge
  for _, r in ipairs(G.rects) do hy = math.min(hy, r.y) end
  T.eq(hy, (7 + 3) * 8 - 2, "on NO when NO is picked")
  T.check(G.color[1] == 0 and G.color[4] == 1, "the labels' colour comes back")
  T.eq(shown, "Yes/No", "the labels in mixed case")
  T.eq(table.concat(choice.labels, "/"), "YES/NO", "the box keeps its own labels")
  frame = false
  reset()
  engine.ChoiceBox.draw(choice)
  T.check(not has(Palette.COL.picked), "FRAME CRYSTAL: no highlight")
  T.eq(shown, "YES/NO", "FRAME CRYSTAL: Crystal's capitals")
  reset()
  engine.Font.drawBox(0, 0, 5, 5)
  T.check(not has(Palette.COL.picked), "a box outside YES/NO gets none")
end

-- ---------------------------------------------------------- the debug tab

do
  local Debug = require("mods.gleaming_ui.src.Debug")
  T.eq(Debug.countNames({ a = "ELM: Hi!\fBye.\fKURT: Yo.", b = "LEADER: CHUCK", c = 5 }, Speaker.split), 2,
    "Names found counts named paragraphs, not signs")
  local page
  local api = { addPage = function(p) page = p return p end }
  Debug.register(api, { TextBox = {}, Speaker = Speaker, KIT = 1 })
  T.eq(page and page.id, "gleaming_ui", "the UI tab is the mod's page")
  local labels = {}
  for _, r in ipairs(page.rows()) do labels[#labels + 1] = r.label end
  T.eq(table.concat(labels, ","), "Named line,Page by page,Trainer,YES/NO,Map sign,Names found,Kit", "its rows")
end

run.release()
T.finish("gleaming_ui speaker")
