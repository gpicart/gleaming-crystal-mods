-- The party menu's view (docs/dev/ui-plan.md, gleaming_party PR 1): what
-- src/PartyView.lua draws, read off the engine's PartyMenu, which keeps the
-- model (the cursor, the switch, the submenu, the item and TM modes).
--
--   Party.view(menu, kit)  { rows, cursor, held, prompt, card, result,
--                            submenu }
--
-- Crystal's names are its own (the ROM's capitals); the small font shows
-- moves, items and types in mixed case ("Thundershock", "Poké Ball").
--
-- Pure: tested without LOVE.
local Party = {}

-- The engine's ROM labels this screen reads (engine/pokemon/party_menu.asm).
Party.ABLE = "PlacePartyMonTMHMCompatibility.string_able"
Party.EGG_FLAVOR = {
  { below = 0x6, label = "EggSoonString" },
  { below = 0xb, label = "EggCloseString" },
  { below = 0x29, label = "EggMoreTimeString" },
  { label = "EggALotMoreTimeString" },
}
Party.TMHM = { able = "Able", notAble = "Not able", learned = "Learned" }

-- Words that stay in capitals in a mixed-case name.
local KEEP = { HP = true, PP = true, TM = true, HM = true, EXP = true, SS = true, BLK = true }

-- "THUNDERSHOCK" -> "Thundershock", "KING'S ROCK" -> "King's Rock",
-- "DOUBLE-EDGE" -> "Double-Edge", "HP UP" -> "HP Up", "POKé BALL" ->
-- "Poké Ball".  A name that already has lower case (but for the accent) is left
-- as it is.
function Party.mixedCase(text)
  text = tostring(text or "")
  if text:gsub("\195\169", ""):find("%l") then return text end
  return (text:gsub("[%a\128-\255']+", function(word)
    if KEEP[word] then return word end
    return word:sub(1, 1) .. word:sub(2):lower()
  end))
end

local function isEgg(mon)
  return type(mon) == "table" and (mon.isEgg == true or mon.egg == true)
end
Party.isEgg = isEgg

function Party.maxHp(mon)
  return mon.maxHp or (mon.stats and mon.stats.hp) or 0
end

-- PlacePartyMonTMHMCompatibility, with LEARNED for a move it knows.
function Party.tmhmLabel(menu, mon)
  local move = menu.tmhm and menu.tmhm.move
  if not move then return nil end
  for _, entry in ipairs(mon.moves or {}) do
    local id = type(entry) == "table" and entry.id or entry
    if id == move then return Party.TMHM.learned end
  end
  local able = menu:tmhmAble(mon)
  if able == nil then return nil end
  return able == menu:rom(Party.ABLE) and Party.TMHM.able or Party.TMHM.notAble
end

-- One row of the list: { name, egg, hp, maxHp, gender, status, fainted,
-- label (in place of the HP numbers) }.  `statusKey` is gleaming_ui's
-- Draw.statusKey.
function Party.rowView(menu, i, mon, statusKey)
  if isEgg(mon) then return { name = "Egg", egg = true } end
  local hp = menu:shownHpFor(i, mon) or 0
  return {
    name = Party.mixedCase(mon.nickname or mon.name or mon.species or "?"),
    hp = hp, maxHp = Party.maxHp(mon), gender = mon.gender,
    status = statusKey(mon.status, hp), fainted = hp <= 0,
    label = menu.tmhm and Party.tmhmLabel(menu, mon) or nil,
  }
end

-- The bar's prompt: the switch's, Softboiled's, an empty party's, the
-- builtin one's or the caller's own (src/ui/gen2/PartyMenu.lua's drawPanel).
function Party.promptOf(menu)
  local PROMPTS = menu.PROMPTS or {}
  if #(menu.party or {}) == 0 then return menu:rom(PROMPTS.none) end
  if menu.switchFrom then return menu:rom(PROMPTS.moveTo) end
  if menu.softboiledFrom then return menu:rom(PROMPTS.useItem) end
  if menu.promptIsBuiltin then return menu:rom(menu.prompt) end
  return menu.prompt
end

-- An egg's card: the summary's hatch line (EggStatsScreen's ladder).
function Party.eggLabel(cycles)
  cycles = tonumber(cycles) or 0
  for _, entry in ipairs(Party.EGG_FLAVOR) do
    if not entry.below or cycles < entry.below then return entry.label end
  end
end

-- An egg's card: its hatch line, wrapped by `wrap`.
function Party.eggCard(menu, mon, wrap)
  local ok, text = pcall(menu.rom, menu, Party.eggLabel(mon.eggSteps))
  text = ok and tostring(text or ""):gsub("[\n\v\f]", " ") or ""
  return { egg = true, eggText = wrap and wrap(text) or { text } }
end

-- A name off one of the game's tables (items, moves), in mixed case.
local function nameOf(rows, id)
  local row = rows and rows[id]
  return Party.mixedCase((row and row.name) or tostring(id))
end

local function held(mon)
  return mon.item and mon.item ~= 0 and mon.item ~= ""
end

-- The picked Pokemon's card: { egg, eggText, level, shiny, types,
-- itemName, moves }.  `wrap(text)` cuts the egg's line to the card.
function Party.card(menu, mon, wrap)
  if not mon then return nil end
  if isEgg(mon) then return Party.eggCard(menu, mon, wrap) end
  local def = menu.pokemon and menu.pokemon[mon.species] or {}
  local card = { level = mon.level, shiny = mon.shiny and true or false, types = {}, moves = {} }
  -- A single-typed species lists its type twice.
  for _, t in ipairs(mon.types or def.types or {}) do
    if t ~= card.types[1] then card.types[#card.types + 1] = t end
  end
  if held(mon) then card.itemName = nameOf(menu.items, mon.item) end
  for _, entry in ipairs(mon.moves or {}) do
    local id = type(entry) == "table" and entry.id or entry
    if id and id ~= "NO_MOVE" then card.moves[#card.moves + 1] = nameOf(menu.moves, id) end
  end
  return card
end

-- The view of the menu as it stands.  `kit` is gleaming_ui's exports;
-- `wrap` as Party.card's.
function Party.view(menu, kit, wrap)
  local view = { rows = {} }
  for i, mon in ipairs(menu.party or {}) do
    view.rows[i] = Party.rowView(menu, i, mon, kit.Draw.statusKey)
  end
  view.cursor = menu.index
  view.held = menu.switchFrom or menu.softboiledFrom
  view.prompt = Party.promptOf(menu)
  if menu.itemResult and menu.itemResult.text and not menu:itemResultClimbing() then
    view.result = {}
    for part in tostring(menu.itemResult.text):gmatch("[^\n]+") do view.result[#view.result + 1] = part end
  end
  if menu.submenu then
    view.submenu = { items = menu.submenu.items or {}, index = menu.submenu.index,
      battle = menu.submenu.battle }
  end
  view.card = Party.card(menu, menu.party and menu.party[menu.index], wrap)
  return view
end

return Party
