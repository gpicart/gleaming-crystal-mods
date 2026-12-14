-- The mint tea (docs/dev/natures-plan.md, pull request 3): a lady in
-- Goldenrod's Flower Shop brews a cup that changes a Pokemon's nature, for
-- ¥500 (Gleaming Comforts' price when installed: half with CASUAL).
--
-- The talk, as Gleaming Crystal's: the price and YES / NO, a Pokemon, the
-- stat the tea should bring out, then one of that stat's five natures (each
-- says the stat it lowers; the row's neutral one lowers nothing).  The
-- nature it already has is free and nothing changes; B at any step ends the
-- talk and nothing is charged.  An Egg is refused.
--
-- The same talk is exported (`tea`): Gleaming House's trainer runs it as
-- his MINT TEA row, with his own lines.
--
-- Her lines are written new: Gleaming's came from Polished Crystal's ROM,
-- which a mod for Crystal cannot read.
local here = (...):gsub("Tea$", "")
local Natures = require(here .. "Natures")
local ListBox = require(here .. "ListBox")

local Tea = {}

Tea.PRICE = 500
Tea.TALK = "gleaming_natures:tea"
Tea.SCRIPT = "gleaming_natures:tea"
Tea.TAG = "mint_tea"
-- Between the two flower boxes on the shop's back wall (the place she has
-- in Gleaming Crystal; the owner's pick from the picture), facing the room.
Tea.MAP = "GOLDENROD_FLOWER_SHOP"
Tea.X, Tea.Y = 4, 1
-- Her place per game ("gold", "silver", "crystal"): Gold's and Silver's
-- Flower Shop is Crystal's room, same blocks and same people (Floria
-- wanders by the counter, far from the back wall), so the cell is the same.
Tea.PLACES = {
  crystal = { map = Tea.MAP, x = Tea.X, y = Tea.Y },
  gold = { map = Tea.MAP, x = Tea.X, y = Tea.Y },
  silver = { map = Tea.MAP, x = Tea.X, y = Tea.Y },
}

-- Her place in the game `version`; Crystal's for any other.
function Tea.placeFor(version)
  return Tea.PLACES[version] or Tea.PLACES.crystal
end

-- The game running now (gen1recomp's GameVersion), Crystal when unknown.
function Tea.version()
  local ok, GameVersion = pcall(require, "src.core.GameVersion")
  local v = ok and GameVersion.get and GameVersion.get()
  return type(v) == "string" and v or "crystal"
end
Tea.SPRITE = "SPRITE_GRANNY"
Tea.STANDING_DOWN = 6

Tea.TEXT = {
  hello = "Would you like a\ncup of MINT TEA,\vdearie?\fIt brings out a\nnew side of a\vPOKéMON's nature.\f"
    .. "Only ¥{PRICE} a\ncup. Shall I put\vthe kettle on?",
  poor = "Oh my, you don't\nhave enough money,\vdearie.",
  which = "Which POKéMON is\nthe tea for?",
  egg = "An EGG can't\ndrink tea, dearie!",
  raise = "What should the\ntea bring out?",
  nature = "And which nature\nwould suit it?",
  same = "{NAME} already\nhas that nature!\fThis cup is on\nthe house, dearie.",
  serve = "Here you are.\nDrink it slowly…",
  changed = "{NAME} feels\n{NATURE} now!",
  bye = "Do come again for\nanother cup.",
}

-- The stat rows, in the grid's order (Natures.STATS), and the short names
-- of the stat a nature lowers.
Tea.RAISE_LABELS = { "ATTACK", "DEFENSE", "SPEED", "SPCL.ATK", "SPCL.DEF" }
Tea.SHORT = { "ATK", "DEF", "SPE", "SPA", "SPD" }

-- "¥5,000"'s digits.
function Tea.thousands(n)
  local s = tostring(math.floor(n))
  return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- A line of `lines` (Tea.TEXT, or another's taking its place key by key)
-- with {PRICE}, {NAME} and {NATURE} filled in.
function Tea.line(key, fill, lines)
  local text = (lines and lines[key]) or Tea.TEXT[key] or key
  for k, v in pairs(fill or {}) do text = text:gsub("{" .. k .. "}", (tostring(v):gsub("%%", "%%%%"))) end
  return text
end

-- The five natures that raise stat `row` (1-5, Natures.STATS' order): their
-- names, column by column (the stat each lowers).
function Tea.natureRow(row)
  local out = {}
  for col = 1, #Natures.STATS do out[col] = Natures.nameOf(row - 1, col - 1) end
  return out
end

-- The menu's rows for stat `row`: "ADAMANT  -SPA", the neutral one bare.
function Tea.natureLabels(row)
  local out = {}
  for col, name in ipairs(Tea.natureRow(row)) do
    local label = name:upper()
    if col ~= row then label = label .. string.rep(" ", 9 - #label) .. "-" .. Tea.SHORT[col] end
    out[col] = label
  end
  return out
end

-- ------------------------------------------------------------ the map

-- The script: the mod command between opentext and closetext.
function Tea.script()
  return {
    { op = "faceplayer" },
    { op = "opentext" },
    { op = "modcommand", verb = Tea.TALK, args = {} },
    { op = "closetext" },
    { op = "end" },
  }
end

-- Puts the lady in the Flower Shop and her script in the game's pool; a
-- second run adds nothing.  False when the game has no Flower Shop.
-- `version` picks her place (default: the game running).
function Tea.apply(data, version)
  local at = Tea.placeFor(version or Tea.version())
  local maps = data and data.gen2Maps
  local def = type(maps) == "table" and maps[at.map]
  if type(def) ~= "table" then return false end
  data.gen2Scripts = data.gen2Scripts or {}
  data.gen2Scripts[Tea.SCRIPT] = Tea.script()
  def.objects = def.objects or {}
  local n = 0
  for _, o in ipairs(def.objects) do
    if o.gleamingNatures == Tea.TAG then return true end
    if (o.index or 0) > n then n = o.index end
  end
  table.insert(def.objects, {
    type = 0, sprite = Tea.SPRITE, movement = Tea.STANDING_DOWN,
    x = at.x, y = at.y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
    palette = 0, sight = 0, eventFlag = 0xFFFF, scriptKey = Tea.SCRIPT,
    index = n + 1, gleamingNatures = Tea.TAG,
  })
  return true
end

-- ------------------------------------------------------------ the talk

-- The talk from a script's mod command, inside an open text box.
--   deps: game, S (the engine's Specials.shared), price(n) (n as the player
--         pays it now), set(mon, name) (writes the nature and the stats),
--         get(mon) (its nature's name), sfx(name) (optional)
--   opts: lines (lines in place of Tea.TEXT's, by key), price (a base other
--         than Tea.PRICE)
-- Answers what happened: "no", "poor", "none", "egg", "same" or "changed".
function Tea.run(deps, vm, opts)
  opts = opts or {}
  local g, S = deps.game, deps.S
  if not (vm and g and S) then return nil end
  local lines = opts.lines
  local data = g.data or {}
  local player = g.save and g.save.player
  local function money() return player and tonumber(player.money) or 0 end
  local base = opts.price or Tea.PRICE
  local price = deps.price and deps.price(base) or base
  local function say(key, fill) vm:showRaw(Tea.line(key, fill, lines)) end
  local function ask(key, labels, withMoney)
    return ListBox.ask(g, S, vm, Tea.line(key, nil, lines), labels, { money = withMoney and money or nil })
  end
  local function nameOf(mon)
    local def = data.pokemon and data.pokemon[mon.species]
    return mon.nickname or (def and def.name) or tostring(mon.species)
  end

  S.showRawHeld(vm, Tea.line("hello", { PRICE = Tea.thousands(price) }, lines))
  if not coroutine.yield({ kind = "yesorno" }) then say("bye") return "no" end
  if money() < price then say("poor") return "poor" end
  say("which")
  local _, mon = S.selectMon(vm, "choose")
  if not mon then say("bye") return "none" end
  if mon.isEgg or mon.egg then say("egg") return "egg" end
  local row = ask("raise", Tea.RAISE_LABELS, true)
  if row < 1 or row > #Natures.STATS then say("bye") return "none" end
  local col = ask("nature", Tea.natureLabels(row))
  if col < 1 or col > #Natures.STATS then say("bye") return "none" end
  local nature = Tea.natureRow(row)[col]
  if deps.get(mon) == nature then say("same", { NAME = nameOf(mon) }) return "same" end
  if money() < price then say("poor") return "poor" end
  say("serve")
  if deps.set(mon, nature) ~= nature then say("bye") return "none" end
  if player then player.money = math.max(0, money() - price) end
  if deps.sfx then deps.sfx("Sfx_Transaction") end
  say("changed", { NAME = nameOf(mon), NATURE = nature:upper() })
  return "changed"
end

return Tea
