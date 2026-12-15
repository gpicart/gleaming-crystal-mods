-- The INFO panel (docs/dev/ui-plan.md, gleaming_battle PR 3; gpicart
-- 2026-12-09, mock battle/pr3-info/mock-info-v2): START on the battle menu
-- shows what the cards leave out.  One card per Pokemon, its name on the
-- navy bar in the game's font, its stat changes as pills ("Atk+2" on
-- green, "Spd-1" on red) and under them the effects on it and on its side
-- ("Confused", "Leech Seed", "Reflect 3").  The weather is said in the
-- message box, as the game says things: "Rain: 3 more turns."
--
-- Pure: the model is read from the engine's Gen 2 battle tables, the
-- functions answer draw lists in gleaming_ui's format (the cards' own).
local Info = {}
local here = (...):gsub("Info$", "")
local Cards = require(here .. "Cards")
local Ability = require(here .. "Ability")

-- Crystal's stat order, the pills' labels.
Info.STATS = {
  { key = "attack", label = "Atk" }, { key = "defense", label = "Def" },
  { key = "speed", label = "Spd" }, { key = "specialAttack", label = "SpA" },
  { key = "specialDefense", label = "SpD" }, { key = "accuracy", label = "Acc" },
  { key = "evasion", label = "Eva" },
}

-- The effects on a Pokemon (its volatile table) and their pills' colours.
-- `turns` names a count shown after the name.
local PURPLE, GREEN, DARK, BLUE = { 120, 96, 200 }, { 72, 150, 64 }, { 72, 64, 96 }, { 64, 132, 224 }
local ORANGE, PINK, BROWN, SLATE = { 224, 128, 40 }, { 232, 104, 152 }, { 150, 104, 64 }, { 112, 120, 140 }
Info.VOLATILES = {
  { key = "confuseCount", text = "Confused", colour = PURPLE },
  { key = "attract", text = "In love", colour = PINK },
  { key = "leechSeed", text = "Leech Seed", colour = GREEN },
  { key = "cursed", text = "Curse", colour = DARK },
  { key = "nightmare", text = "Nightmare", colour = DARK },
  { key = "perish", text = "Perish", colour = DARK, turns = true },
  { key = "substitute", text = "Substitute", colour = SLATE },
  { key = "wrapCount", text = "Trapped", colour = BROWN },
  { key = "encoreTurns", text = "Encore", colour = ORANGE },
  { key = "disabledTurns", text = "Disable", colour = ORANGE },
  { key = "focusEnergy", text = "Focus Energy", colour = ORANGE },
  { key = "mist", text = "Mist", colour = BLUE },
  { key = "lockOn", text = "Locked on", colour = SLATE },
  { key = "destinyBond", text = "Destiny Bond", colour = SLATE },
}
-- A side's screens (Battle.screens[side]: turns left) and its Spikes.
Info.SCREENS = {
  { key = "reflect", text = "Reflect", colour = BLUE },
  { key = "lightScreen", text = "Light Screen", colour = BLUE },
  { key = "safeguard", text = "Safeguard", colour = { 64, 168, 168 } },
}
Info.SPIKES = { text = "Spikes", colour = BROWN }

-- The weather's name in the message (Effects.WEATHER's ids, and
-- gleaming_moveset's hail).
Info.WEATHER = { rain = "Rain", sun = "Sunlight", sandstorm = "Sandstorm", hail = "Hail", mist = "MIST" }

local function set(v)
  if v == nil or v == false then return false end
  if type(v) == "number" then return v > 0 end
  return true
end

-- The changed stats of `stages`: { { label, stage } } in Crystal's order.
function Info.tags(stages)
  local out = {}
  if type(stages) ~= "table" then return out end
  for _, stat in ipairs(Info.STATS) do
    local stage = tonumber(stages[stat.key]) or 0
    if stage ~= 0 then out[#out + 1] = { label = stat.label, stage = stage } end
  end
  return out
end

-- Whether `stages` has a stat up and one down (the card's arrows).
function Info.marks(stages)
  local up, down = false, false
  for _, t in ipairs(Info.tags(stages)) do
    if t.stage > 0 then up = true else down = true end
  end
  return up, down
end

-- The effects on `side` of `battle`: { { text, colour } }.
function Info.effects(battle, side)
  local out = {}
  local mon = battle and battle[side]
  local v = mon and mon.volatile or {}
  for _, e in ipairs(Info.VOLATILES) do
    if set(v[e.key]) then
      local text = e.text
      if e.turns and tonumber(v[e.key]) then text = text .. " " .. math.floor(v[e.key]) end
      out[#out + 1] = { text = text, colour = e.colour }
    end
  end
  local screens = battle and battle.screens and battle.screens[side] or {}
  for _, e in ipairs(Info.SCREENS) do
    local turns = tonumber(screens[e.key]) or 0
    if turns > 0 then out[#out + 1] = { text = e.text .. " " .. math.floor(turns), colour = e.colour } end
  end
  if battle and battle.spikes and battle.spikes[side] then
    out[#out + 1] = { text = Info.SPIKES.text, colour = Info.SPIKES.colour }
  end
  return out
end

-- The message box's lines for the weather, at most `width` characters
-- each (Crystal's box: 18).
function Info.weatherLines(weather, turns, width)
  width = width or 18
  local name = weather and Info.WEATHER[weather]
  local text
  if not name then
    text = "No weather."
  else
    turns = math.max(0, math.floor(tonumber(turns) or 0))
    text = ("%s: %d more turn%s."):format(name, turns, turns == 1 and "" or "s")
  end
  local lines, line = {}, ""
  for word in text:gmatch("%S+") do
    if line == "" then
      line = word
    elseif #line + 1 + #word <= width then
      line = line .. " " .. word
    else
      lines[#lines + 1] = line
      line = word
    end
  end
  if line ~= "" then lines[#lines + 1] = line end
  return lines
end

-- Everything the panel shows, from the battle screen `state`.
function Info.model(state, names)
  local battle = state.battle or {}
  local model = { sides = {} }
  for _, side in ipairs({ "enemy", "player" }) do
    local mon = battle[side]
    local stages = battle.stages and battle.stages[side]
    model.sides[side] = {
      name = names and names(side) or (mon and (mon.nickname or mon.species)) or "?",
      gender = mon and mon.gender,
      tags = Info.tags(stages),
      ability = Ability.infoText(battle, side),
      effects = Info.effects(battle, side),
    }
  end
  model.lines = Info.weatherLines(battle.weather, battle.weatherTurns)
  return model
end

-- ------------------------------------------------------------ draw lists

Info.CARD_H = 42
Info.GAP = 5
Info.ROW = 13
-- The panel's height: two cards.
Info.H = 2 * Info.CARD_H + Info.GAP

-- One side's card at (x, y), `w` wide.
function Info.card(kit, s, x, y, w)
  local out = {}
  local C = kit.Palette.COL
  kit.Draw.card(out, x, y, w, Info.CARD_H)
  out[#out + 1] = { rect = C.outline, x = x, y = y, w = w, h = Cards.BAR_H, r = Cards.RADIUS }
  out[#out + 1] = { rect = C.outline, x = x, y = y + Cards.BAR_H - 5, w = w, h = 5 }
  local name = tostring(s.name or "?")
  out[#out + 1] = { call = "text", text = name, x = x + 5, y = y + 2, ink = C.white, name = name }
  local mark, colour = kit.Draw.gender(s.gender)
  if mark then
    out[#out + 1] = { call = "text", text = mark, x = x + 5 + Cards.measure(name), y = y + 2, ink = colour,
      gender = s.gender }
  end
  if s.ability then
    for _, d in ipairs(Ability.infoList(kit, s.ability, x + w - 6, y)) do out[#out + 1] = d end
  end
  local ty = y + Cards.BAR_H + 3
  if #s.tags == 0 then
    out[#out + 1] = { small = "No stat changes", x = x + 6, y = ty + 2, colour = C.grey, none = true }
  else
    local tags = Cards.tags(kit, s.tags, x + 5, ty, w - 10)
    for _, d in ipairs(tags) do out[#out + 1] = d end
  end
  local px, py = x + 5, ty + Info.ROW
  for _, e in ipairs(s.effects) do
    local pill = {}
    local pw = kit.Draw.pill(pill, e.text, 0, 0, e.colour)
    if px > x + 5 and px + pw > x + w - 5 then break end
    for _, d in ipairs(pill) do
      d.x, d.y = d.x + px, d.y + py
      out[#out + 1] = d
    end
    out[#out].effect = e.text
    px = px + pw + 2
  end
  return out
end

-- The two cards, the foe's over the player's, from (x, y), `w` wide.
function Info.panel(kit, model, x, y, w)
  local out = {}
  for i, side in ipairs({ "enemy", "player" }) do
    local card = Info.card(kit, model.sides[side], x, y + (i - 1) * (Info.CARD_H + Info.GAP), w)
    for _, d in ipairs(card) do d.side = d.side or side; out[#out + 1] = d end
  end
  return out
end

-- The message as a card (the 3D battle, where Crystal's box is the voxel
-- mod's glass): the lines in the game's font, "START Back" under them.
Info.MESSAGE_H = 40
function Info.message(kit, lines, x, y, w)
  local out = {}
  local C = kit.Palette.COL
  kit.Draw.card(out, x, y, w, Info.MESSAGE_H)
  for i, line in ipairs(lines) do
    out[#out + 1] = { call = "text", text = line, x = x + 8, y = y + 6 + (i - 1) * 12, paper = C.paper, ink = C.ink,
      line = i }
  end
  Info.back(kit, out, x + w - 6, y + Info.MESSAGE_H - 11)
  return out
end

-- "START Back" in the small font, ending at `right`.
function Info.back(kit, out, right, y)
  local text = "START Back"
  out[#out + 1] = { small = text, x = right - kit.SmallFont.width(text), y = y, colour = kit.Palette.COL.grey,
    back = true }
  return out
end

-- The "START Info" chip at (x, y): a key cap and the word.
Info.CHIP_H = 10
function Info.chipWidth(kit)
  return kit.SmallFont.width("START") + 6 + kit.SmallFont.width("Info") + 8
end
-- `w` (optional) widens it, to line up with SELECT's chip.
function Info.chip(kit, x, y, w)
  local out = {}
  local C = kit.Palette.COL
  local cap = kit.SmallFont.width("START") + 6
  w = math.max(w or 0, Info.chipWidth(kit))
  out[#out + 1] = { rect = C.outline, x = x, y = y, w = w, h = Info.CHIP_H, r = 4, chip = true }
  out[#out + 1] = { rect = { 176, 184, 208 }, x = x + 1, y = y + 1, w = cap, h = Info.CHIP_H - 2, r = 3 }
  out[#out + 1] = { small = "START", x = x + 4, y = y + 2, colour = C.outline }
  out[#out + 1] = { small = "Info", x = x + cap + 4, y = y + 2, colour = C.white }
  return out
end

-- ------------------------------------------------------------ open, close

-- Whether `state`'s panel is open (a flag on the battle screen, never in a
-- save).
function Info.isOpen(state)
  return rawget(state, "gleamingInfo") == true
end

-- Whether the chip shows on `state`: the battle menu, at the moments the
-- engine lets START in (BattleState:menuAuxiliarySafe).
function Info.chipShown(state)
  if state.phase ~= "menu" or Info.isOpen(state) then return false end
  local ok, safe = pcall(state.menuAuxiliarySafe, state)
  return ok and safe == true
end

-- START on the battle menu (the public battle.menu_auxiliary hook, which
-- hands no battle screen: the stack's top is it) opens the panel; START,
-- B or A on it closes it (BattleState:update wrapped: nothing of the
-- menu's own runs while it is open).  `on()` is BATTLE HUD GLEAMING.
function Info.install(hooks, Patch, on, log)
  local okB, BattleState = pcall(require, "src.ui.gen2.BattleState")
  if not (okB and type(BattleState) == "table" and type(BattleState.update) == "function") then return false end
  hooks:wrap("battle.menu_auxiliary", function(nextHook, game, context)
    local top = on() and game and game.stack and game.stack.top and game.stack:top()
    if top and top.battle and top.phase == "menu" then
      top.gleamingInfo = true
      pcall(top.playSfx, top, "Sfx_ReadText2")
      Info.opened = (Info.opened or 0) + 1
      return true
    end
    return nextHook(game, context)
  end)
  Patch.wrap(BattleState, "update", "gleaming_battle.info", function(original, self, dt, ...)
    if not Info.isOpen(self) then return original(self, dt, ...) end
    if self.phase ~= "menu" or not on() then
      self.gleamingInfo = nil
      return original(self, dt, ...)
    end
    local input = self.game and self.game.input
    if input and (input:wasPressed("start") or input:wasPressed("b") or input:wasPressed("a")) then
      self.gleamingInfo = nil
      pcall(self.playSfx, self, "Sfx_ReadText2")
    end
  end)
  if log then log("INFO panel on START at the battle menu") end
  return true
end

return Info
