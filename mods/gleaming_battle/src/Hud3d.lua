-- The cards in the 3D battle of Gmarc's Gen 2 Voxel Mod
-- (gmarcs_gen2_voxel_mod; docs/dev/ui-plan.md, decision 1).
--
-- The voxel mod draws the battle's HUD in its lib/GoldBattleHud.lua: it
-- captures Crystal's enemy HUD, player HUD and bottom (the menu, the
-- messages, the move box) on canvases of their own and lays them on glass
-- panels over the 3D picture.  This mod replaces that module's `draw` with
-- one that
--   1. calls the mod's own draw while the battle screen says its status
--      HUD is hidden, so the mod draws its bottom and glass as always and
--      no HP box or panel of its own;
--   2. draws the two cards (src/Cards.lua) at the mod's own scale, on the
--      frame the mod's layout answered.
-- With BATTLE HUD CRYSTAL, before the battle screen has its HUD, or after
-- an error in this mod's drawing (logged once), the mod's own draw stands.
-- The flat screen is never touched: Crystal's HUD stays there.
local here = (...):gsub("Hud3d$", "")
local Cards = require(here .. "Cards")
local Moves = require(here .. "Moves")
local Weather = require(here .. "Weather")
local Names = require(here .. "Names")
local Info = require(here .. "Info")
local LevelUp = require(here .. "LevelUp")
local Buttons = require(here .. "Buttons")
local Ability = require(here .. "Ability")
local YesNo = require(here .. "YesNo")

local Hud3d = {}

Hud3d.VOXEL_ID = "gmarcs_gen2_voxel_mod"

local function hidden() return false end

-- A Pokemon's name in mixed case ("Sentret") when it is its species' own
-- name, as Gleaming Crystal writes it; a nickname stays as the player wrote
-- it.
function Hud3d.speciesCase(state, mon, name)
  local data = state.game and state.game.data
  local def = data and data.pokemon and mon.species and data.pokemon[mon.species]
  local own = (def and def.name) or mon.species
  if name ~= nil and (name == own or name == mon.species) then return Names.mixedCase(name) end
  return name
end

-- What a card shows of `side`'s Pokemon, read from the battle screen the
-- way its own HUD reads it (the HP and status one step behind the engine,
-- the level the experience bar has reached).
function Hud3d.mon(kit, state, side)
  local mon = state:activeMon(side)
  if not mon then return nil end
  local LevelDisplay = require("src.ui.LevelDisplay")
  local hp = state:hudHp(mon, side)
  local raw = state:hudStatus(mon, side)
  local okTag, label = pcall(state.statusTag, state, mon, side)
  local m = {
    name = Hud3d.speciesCase(state, mon,
      (side == "enemy" and state.enemyHudName) and state:enemyHudName(mon) or state:name(mon)),
    level = mon.level, gender = mon.gender, shiny = mon.shiny and true or false,
    status = Cards.statusKey(kit, raw, hp, okTag and label or nil),
    pixels = state:hudHpPixels(mon, side), hp = hp,
    maxHp = mon.maxHp or (mon.stats and mon.stats.hp) or 0,
    showLevel = LevelDisplay.visible(mon, "battle." .. side, state.game),
  }
  local stages = state.battle and state.battle.stages and state.battle.stages[side]
  m.up, m.down = require(here .. "Info").marks(stages)
  if side == "enemy" then
    m.caught = state:caughtMarkerVisible()
  else
    local BattleHud = require("src.ui.gen2.BattleHud")
    m.level = state.shownLevel or mon.level
    m.exp = (state.shownExp or 0) / BattleHud.EXP_LENGTH_PX
  end
  return m
end

-- The list for `side` with its card's top left at (x, y): the Pokemon's
-- card, the trainer's balls, or nothing.
function Hud3d.list(kit, state, side, x, y)
  if state.captureScreen or not state:statusHUDVisible() then return nil end
  local shown
  if side == "enemy" then shown = state.showEnemyHud else shown = state.showPlayerHud end
  if shown and not state:hudCleared(side) then
    local m = Hud3d.mon(kit, state, side)
    if m then
      local list = (side == "enemy" and Cards.enemy or Cards.player)(kit, m, x, y)
      -- With Gleaming Abilities: the ability's tab while its line is read.
      local tab = Ability.tab(state, side)
      if tab then
        local tx, ty = Ability.tabAt(side, x, y, side == "enemy" and Cards.ENEMY_H or Cards.PLAYER_H)
        for _, d in ipairs(Ability.tabList(kit, tab.name, tx, ty)) do list[#list + 1] = d end
        Hud3d.tabDrawn = (Hud3d.tabDrawn or 0) + 1
      end
      return list
    end
  end
  if state.ballRows and state.ballRows[side] then
    -- The player's balls sit where the bottom of the card would.
    local by = side == "player" and y + Cards.PLAYER_H - Cards.BALLS_H or y
    return Cards.balls(kit, side, x, by)
  end
  return nil
end

-- Gleaming Comforts' STAT TAGS for `side` while its card is up, as pills
-- from (x, y), and their width, or nil (that mod or its option off, no
-- change).  With `maxW` the pills wrap past that width; `limit` (default
-- 4) is how many at most.
function Hud3d.tagList(kit, state, side, comforts, x, y, maxW, limit)
  if not (comforts and comforts.statTagsOn and comforts.StatTags) then return nil end
  if not comforts.statTagsOn() then return nil end
  if state.captureScreen or state.tutorial or not state:statusHUDVisible() then return nil end
  local shown
  if side == "enemy" then shown = state.showEnemyHud else shown = state.showPlayerHud end
  if not shown or state:hudCleared(side) then return nil end
  local stages = state.battle and state.battle.stages and state.battle.stages[side]
  local ok, tags = pcall(comforts.StatTags.list, stages, limit or 4)
  if not ok or type(tags) ~= "table" or #tags == 0 then return nil end
  return Cards.tags(kit, tags, x, y, maxW)
end

-- ------------------------------------------------------------ the move box

-- Whether the move box is open on `state`, as the battle draws it (the
-- screen's own answers: call it before the voxel mod's draw hides them).
function Hud3d.movesOpen(state)
  if state.phase ~= "moves" or state.captureScreen then return false end
  return state:bottomUIVisible() == true
end

-- gleaming_split's category of `move` and its drawing, or nil
-- (`split` = that mod's exports, or nil when it is not installed).
function Hud3d.category(split, data, move, def)
  if not (split and split.categoryOf and split.mark) then return nil end
  if split.enabled and not split.enabled() then return nil end
  local types = data and data.type_chart and data.type_chart.types
  local ok, category = pcall(split.categoryOf, move.id, def and def.type, types)
  if not (ok and category) then return nil end
  local rows, inks = split.mark(category)
  if not rows then return nil end
  return category, { rows = rows, inks = inks }
end

-- The rows and the tab's record for the move box, read from the battle
-- screen as Crystal's own box reads it (the move's type as the data has
-- it, the PP left, "Disabled!" for a disabled move), with Gleaming
-- Comforts' EFFECTIVENESS marks when that mod and its option are on.
-- Gleaming Comforts' EFFECTIVENESS marks for the rows ({ [row] = "up",
-- "down" or "none" }) and the multipliers' labels ("×2"), or nil when that
-- mod or its option is off.
function Hud3d.effectiveness(comforts, state)
  local marks, labels = {}, {}
  if not (comforts and comforts.effectivenessOn and comforts.BattleMarks and comforts.Effectiveness) then
    return nil
  end
  if not comforts.effectivenessOn() then return nil end
  local ok, rows = pcall(comforts.BattleMarks.moveRows, state)
  if not ok or type(rows) ~= "table" then return nil end
  for i, multiplier in pairs(rows) do
    marks[i] = comforts.Effectiveness.mark(multiplier)
    labels[i] = comforts.Effectiveness.label and comforts.Effectiveness.label(multiplier) or nil
  end
  return marks, labels
end

function Hud3d.moves(state, split, comforts)
  local data = state.game and state.game.data
  local defs = data and data.moves or {}
  local battle = state.battle
  local fighter = battle and battle.player
  local Mon = require("src.battle.gen2.Mon")
  local list = state:playerMoves() or {}
  local rows, infos = {}, {}
  local marks, labels = Hud3d.effectiveness(comforts, state)
  marks, labels = marks or {}, labels or {}
  for i, move in ipairs(list) do
    local def = defs[move.id] or {}
    local disabled = (fighter and battle.moveDisabled and battle:moveDisabled(fighter, move.id)) and true or false
    rows[i] = {
      name = Names.mixedCase(def.name or move.id), type = def.type,
      pp = move.pp or 0, maxPp = move.maxPp or Mon.maxPpOf(move, data),
      grey = (move.pp or 0) <= 0 or disabled, mark = marks[i],
    }
    local category, mark = Hud3d.category(split, data, move, def)
    local never = def.effect == "EFFECT_ALWAYS_HIT"
    infos[i] = {
      type = def.type, category = category, mark = mark, power = def.power,
      accuracy = (not never) and def.accuracy or nil, disabled = disabled, label = labels[i],
    }
  end
  return rows, infos[state.moveIndex or 1]
end

-- The `call` entries of a card's list, drawn by the battle's own font and
-- ball tiles.
function Hud3d.context(kit, state)
  local Chrome = require("src.ui.gen2.Chrome")
  local navy = kit.Palette.COL.outline
  return {
    text = function(d)
      local G = love.graphics
      local paper = d.paper or navy
      G.push()
      G.translate(d.x, d.y)
      Chrome.printThrough(d.text, 0, 0, { paper, paper, paper, d.ink }, false, true)
      G.pop()
    end,
    balls = function(d)
      local battle = state.battle
      local party = battle and (d.side == "enemy" and battle.enemyParty or battle.party)
      if state.hud and state.hud.drawBallRow then state.hud:drawBallRow(party, d.x / 8, d.y / 8, 1) end
    end,
  }
end

-- The frame's device pixels per GB pixel, as the voxel mod's draw has it.
local function dpiOf()
  local ok, field = pcall(require, "src.render.Playfield")
  if ok and type(field) == "table" and type(field.pixelScale) == "function" and type(field.ratio) == "function" then
    return field.ratio()
  end
  return 1
end

-- The cards over a frame the mod's layout answered (`r`: x, y, w, h in
-- device pixels and the whole `scale`).
-- The weather to show on the chip now, or nil: only at the battle menu,
-- with the HUD and the bottom up, for a weather with a drawing.
function Hud3d.weather(state)
  local weather = state.battle and state.battle.weather
  if state.phase ~= "menu" or not (weather and Weather.known(weather)) or state.captureScreen then return nil end
  if not (state:bottomUIVisible() and state:statusHUDVisible()) then return nil end
  return weather
end

-- `open` says whether the move box is open (Hud3d.movesOpen before the
-- voxel mod's draw); `others` = { split, comforts }: those mods' exports,
-- each nil when it is not installed.
function Hud3d.drawCards(kit, state, e, r, capture, open, others, chip, menu)
  others = others or {}
  local s = r.scale
  if not (s and s > 0) then return end
  local L = Cards.layout(math.floor(r.w / s), math.floor(r.h / s))
  local cx, cy = Cards.CAPTURE_X, Cards.CAPTURE_Y
  local Font = require("src.render.Font")
  local ctx = Hud3d.context(kit, state)
  local layers = {}
  local function layer(key, list)
    return capture(e, "gleamingBattle." .. key, function()
      local wasBattle = Font.useBattleExtra(true)
      local ok, err = pcall(kit.Draw.list, list, ctx)
      Font.useBattleExtra(wasBattle)
      if not ok then error(err, 0) end
    end)
  end
  for _, side in ipairs({ "enemy", "player" }) do
    local list = Hud3d.list(kit, state, side, cx, cy)
    if list then layers[side] = layer(side, list) end
  end
  if open then
    local rows, info = Hud3d.moves(state, others.split, others.comforts)
    layers.moves = layer("moves", Moves.list(kit, rows, state.moveIndex, state.moveSwapIndex, info, cx,
      cy + Moves.TAB_LIFT))
  end
  local weather = Hud3d.weather(state)
  if weather then layers.weather = layer("weather", Weather.chip(kit, weather, cx, cy)) end
  local quick = menu and Hud3d.menuLayers(kit, state, others.comforts, layers, layer, cx, cy)
  if chip then
    -- With SELECT's chip, START's as wide, the two lined up on both sides.
    layers.chip = layer("chip", Info.chip(kit, cx, cy, quick or nil))
    Hud3d.chipDrawn = (Hud3d.chipDrawn or 0) + 1
  end
  Hud3d.drawn = (Hud3d.drawn or 0) + ((layers.enemy and 1 or 0) + (layers.player and 1 or 0))
  Hud3d.movesDrawn = (Hud3d.movesDrawn or 0) + (layers.moves and 1 or 0)
  Hud3d.weatherDrawn = (Hud3d.weatherDrawn or 0) + (layers.weather and 1 or 0)
  local dpi = dpiOf()
  local G = love.graphics
  G.push("all")
  G.scale(1 / dpi, 1 / dpi)
  G.setShader()
  G.setColor(1, 1, 1, 1)
  G.setBlendMode("alpha", "premultiplied")
  local function put(canvas, at, dy)
    if canvas then G.draw(canvas, r.x + (at.x - cx) * s, r.y + (at.y - cy - (dy or 0)) * s, 0, s, s) end
  end
  put(layers.weather, L.weather)
  put(layers.moves, L.moves, Moves.TAB_LIFT)
  put(layers.enemy, L.enemy)
  put(layers.player, layers.moves and L.playerMoves or L.player)
  Hud3d.putMenu(kit, put, layers, L, quick)
  G.pop()
end

-- The coloured buttons and SELECT's chip as layers (into `layers`);
-- answers the chip's width, or nil with no chip.
function Hud3d.menuLayers(kit, state, comforts, layers, layer, cx, cy)
  layers.buttons = layer("buttons", Buttons.list(kit, Buttons.labels(state:menuLabels(), state.contest),
    state.menuIndex, cx, cy))
  Hud3d.buttonsDrawn = (Hud3d.buttonsDrawn or 0) + 1
  local hint = Buttons.quickHint(comforts, state.game)
  if not hint then return nil end
  -- START's chip and SELECT's share one width, lined up on both sides.
  local list, w = Buttons.quickChip(kit, hint, cx, cy, Info.chipWidth(kit))
  layers.quick = layer("quick", list)
  Hud3d.quickDrawn = (Hud3d.quickDrawn or 0) + 1
  return w
end

-- The buttons at the bottom right, the chips left of them: START's on the
-- top row, SELECT's on the bottom one.  With no buttons, START's chip on
-- the menu glass's edge.
function Hud3d.putMenu(kit, put, layers, L, quickW)
  if not layers.buttons then
    put(layers.chip, L.chip)
    return
  end
  local b = L.buttons
  put(layers.buttons, b)
  put(layers.chip, { x = b.x - Buttons.CHIP_GAP - (quickW or Info.chipWidth(kit)),
    y = b.y + math.floor((Buttons.H - Info.CHIP_H) / 2) })
  if quickW then
    put(layers.quick, { x = b.x - Buttons.CHIP_GAP - quickW,
      y = b.y + Buttons.ALL_H - Buttons.QUICK_H })
  end
end

-- Whether the battle menu is up as the voxel mod would draw it (its empty
-- message, the menu box): the coloured buttons stand in for its glass.
function Hud3d.buttonsWanted(state, info)
  if info or state.phase ~= "menu" or state.captureScreen then return false end
  if state.message ~= nil and state.message ~= "" then return false end
  return state:bottomUIVisible() == true
end

-- The replacement of GoldBattleHud.draw(state, e, shot, w, h, capture).
-- While the move box is open the voxel mod is told the bottom is hidden as
-- well: it draws no message box, list or TYPE/ box (nor their glass), and
-- this mod's move box takes their place.
function Hud3d.draw(kit, modDraw, state, e, shot, w, h, capture, others)
  local open = Hud3d.movesOpen(state)
  local info = Info.isOpen(state)
  local chip = not info and Info.chipShown(state) and state:bottomUIVisible() == true
  local menu = Hud3d.buttonsWanted(state, info)
  local own = rawget(state, "statusHUDVisible")
  local ownBottom = rawget(state, "bottomUIVisible")
  state.statusHUDVisible = hidden
  local hide = open or info or menu
  if hide then state.bottomUIVisible = hidden end
  Hud3d.inVoxel = true
  local ok, r
  if YesNo.asking(state) then
    -- Crystal's YES/NO would be under the player card: this mod draws it.
    ok, r = pcall(YesNo.withoutCrystalBox, require("src.ui.gen2.Chrome"), modDraw, state, e, shot, w, h, capture)
  else
    ok, r = pcall(modDraw, state, e, shot, w, h, capture)
  end
  Hud3d.inVoxel = false
  state.statusHUDVisible = own
  if hide then state.bottomUIVisible = ownBottom end
  if not ok then error(r, 0) end
  if type(r) == "table" then
    if info then
      Hud3d.drawInfo(kit, state, e, r, capture)
    else
      Hud3d.drawCards(kit, state, e, r, capture, open, others, chip, menu)
    end
    Hud3d.drawLevelUp(kit, state, e, r, capture)
    Hud3d.drawYesNo(kit, state, e, r, capture)
  end
  return r
end

-- Pastes `canvas` at GB (x, y) of the frame `r` (its top left drawn at
-- the capture's CAPTURE_X/Y).
local function paste(r, canvas, x, y)
  if not canvas then return end
  local s = r.scale
  local dpi = dpiOf()
  local G = love.graphics
  G.push("all")
  G.scale(1 / dpi, 1 / dpi)
  G.setShader()
  G.setColor(1, 1, 1, 1)
  G.setBlendMode("alpha", "premultiplied")
  G.draw(canvas, r.x + (x - Cards.CAPTURE_X) * s, r.y + (y - Cards.CAPTURE_Y) * s, 0, s, s)
  G.pop()
end

-- The INFO panel (src/Info.lua) over the 3D battle: the two cards at the
-- top middle, the weather's message as a card at the bottom.
function Hud3d.drawInfo(kit, state, e, r, capture)
  local s = r.scale
  if not (s and s > 0) then return end
  local W, H = math.floor(r.w / s), math.floor(r.h / s)
  local pw = 152
  local x = math.floor((W - pw) / 2)
  local model = Info.model(state, function(side)
    local m = Hud3d.mon(kit, state, side)
    return m and m.name
  end)
  local Font = require("src.render.Font")
  local ctx = Hud3d.context(kit, state)
  local function layer(key, list)
    return capture(e, "gleamingBattle." .. key, function()
      local wasBattle = Font.useBattleExtra(true)
      local ok, err = pcall(kit.Draw.list, list, ctx)
      Font.useBattleExtra(wasBattle)
      if not ok then error(err, 0) end
    end)
  end
  local cx, cy = Cards.CAPTURE_X, Cards.CAPTURE_Y
  paste(r, layer("info", Info.panel(kit, model, cx, cy, pw)), x, 4)
  paste(r, layer("infoMessage", Info.message(kit, model.lines, cx, cy, pw)), x, H - Info.MESSAGE_H - 4)
  Hud3d.infoDrawn = (Hud3d.infoDrawn or 0) + 1
end

-- The level-up card's draw list (src/LevelUp.lua) at (x, y).
function Hud3d.levelUpList(kit, state, box, x, y)
  local name = Hud3d.speciesCase(state, box.mon, state:name(box.mon))
  return LevelUp.card(kit, box, tostring(name), x, y)
end

-- The level-up card over the 3D battle, top right, over the other cards.
function Hud3d.drawLevelUp(kit, state, e, r, capture)
  local box = state.phase == "stats-box" and state.statsBoxMon and rawget(state, "gleamingLevelBox")
  if not box or box.mon ~= state.statsBoxMon then return end
  local s = r.scale
  if not (s and s > 0) then return end
  local W = math.floor(r.w / s)
  local list = Hud3d.levelUpList(kit, state, box, Cards.CAPTURE_X, Cards.CAPTURE_Y)
  local Font = require("src.render.Font")
  local ctx = Hud3d.context(kit, state)
  local canvas = capture(e, "gleamingBattle.levelUp", function()
    local wasBattle = Font.useBattleExtra(true)
    local ok, err = pcall(kit.Draw.list, list, ctx)
    Font.useBattleExtra(wasBattle)
    if not ok then error(err, 0) end
  end)
  paste(r, canvas, W - 4 - LevelUp.W, 4)
  Hud3d.levelUpDrawn = (Hud3d.levelUpDrawn or 0) + 1
end

-- A YES/NO question (src/YesNo.lua) over the 3D battle: Crystal's box is
-- in the bottom the voxel mod drew under the cards, so the card is drawn
-- last, right above the player card.
function Hud3d.drawYesNo(kit, state, e, r, capture)
  local asking = YesNo.asking(state)
  if not asking then return end
  local s = r.scale
  if not (s and s > 0) then return end
  local L = Cards.layout(math.floor(r.w / s), math.floor(r.h / s))
  local list = YesNo.card(kit, YesNo.labels(state), asking.index, Cards.CAPTURE_X, Cards.CAPTURE_Y)
  local Font = require("src.render.Font")
  local ctx = Hud3d.context(kit, state)
  local canvas = capture(e, "gleamingBattle.yesNo", function()
    local wasBattle = Font.useBattleExtra(true)
    local ok, err = pcall(kit.Draw.list, list, ctx)
    Font.useBattleExtra(wasBattle)
    if not ok then error(err, 0) end
  end)
  local at = YesNo.at(L, Cards.W, Cards.GAP)
  paste(r, canvas, at.x, at.y)
  Hud3d.yesNoDrawn = (Hud3d.yesNoDrawn or 0) + 1
end

-- Whether this mod draws `state`'s HP boxes as cards now: BATTLE HUD
-- GLEAMING, and the 3D cards or the flat screen's in place with no error.
function Hud3d.drawsHud(state, on)
  if not (on and on()) then return false end
  local ok, mode = pcall(function() return state:bgMode() end)
  if ok and mode == "voxel" then return Hud3d.installed == true and not Hud3d.failed end
  local Flat = require(here .. "Flat")
  return Flat.hudInstalled == true and not Flat.hudFailed
end

-- Whether this mod draws `state`'s move box now: BATTLE HUD GLEAMING, and
-- in 3D the cards in place with no error, on the flat screen its own box
-- (src/Flat.lua) in place with no error.  gleaming_split and Gleaming
-- Comforts ask it, to leave their marks out of Crystal's box
-- (exports.drawsMoveBox).
function Hud3d.drawsMoveBox(state, on)
  if not (on and on()) then return false end
  local ok, mode = pcall(function() return state:bgMode() end)
  if ok and mode == "voxel" then return Hud3d.installed == true and not Hud3d.failed end
  local Flat = require(here .. "Flat")
  return Flat.installed == true and not Flat.failed
end

-- Replaces the voxel mod's HUD draw.  `V` is its library (exports.lib),
-- `on()` whether BATTLE HUD is GLEAMING, `log(fmt, ...)` the mod's log,
-- `others()` = { split, comforts }: gleaming_split's and Gleaming Comforts'
-- exports, each nil when not installed (the category, the EFFECTIVENESS
-- marks).
-- Returns whether it is in place.
function Hud3d.install(V, kit, on, log, others)
  if type(V) ~= "table" or type(V.require) ~= "function" then return false, "the voxel mod has no library" end
  local okH, H = pcall(V.require, "GoldBattleHud")
  if not (okH and type(H) == "table" and type(H.draw) == "function" and type(H.layout) == "function") then
    return false, "the voxel mod's HUD is not where it was (lib/GoldBattleHud.lua)"
  end
  if H.gleamingBattle then return true end
  H.gleamingBattle = true
  Hud3d.installed, Hud3d.failed = true, false
  local modDraw = H.draw
  H.draw = function(state, e, shot, w, h, capture)
    if Hud3d.failed or not on() then return modDraw(state, e, shot, w, h, capture) end
    local good, result = pcall(Hud3d.draw, kit, modDraw, state, e, shot, w, h, capture, others and others())
    if good then return result end
    Hud3d.failed = true
    state.statusHUDVisible = rawget(state, "statusHUDVisible") == hidden and nil or rawget(state, "statusHUDVisible")
    state.bottomUIVisible = rawget(state, "bottomUIVisible") == hidden and nil or rawget(state, "bottomUIVisible")
    if log then log("battle cards off for this session, the voxel mod's HUD instead: %s", tostring(result)) end
    return modDraw(state, e, shot, w, h, capture)
  end
  return true
end

return Hud3d
