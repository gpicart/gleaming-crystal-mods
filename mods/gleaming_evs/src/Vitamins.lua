-- The vitamins on EVs (docs/dev/evs-plan.md, PR 3).
--
--   * Each vitamin gives 10 EVs to its stat, up to 252 in the stat and 510
--     in all (the last one gives what is left: 6 of 10 at 246).  No ceiling
--     of 100: Crystal has no training items, so battles would have to do the
--     other 152 alone.  At 252 in the stat, or 510 in all, it is refused
--     with Crystal's "It won't have any effect." and not spent.
--   * CALCIUM raises Special Attack; ZINC, a new item, Special Defense.
--     ZINC copies CALCIUM's attributes (pocket, menus, price) and is sold
--     wherever Crystal sells CALCIUM, right after it.
--   * The rest is Crystal's VitaminEffect: the stats are worked out again
--     (current HP is not raised), the happiness of USEDITEM, the "rose"
--     line.
--
-- Crystal's vitamins are records of the engine's `item_effects` table
-- (src/core/gen2/ItemEffects.lua) with the action "vitamin"; the mod's
-- records keep that shape, written over the engine's in the game's merged
-- table when the game is ready (and in the module's own, read when no merged
-- table exists).
local Vitamins = {}

Vitamins.GAIN = 10
Vitamins.ZINC = "ZINC"
Vitamins.TEMPLATE = "CALCIUM"   -- the item ZINC copies, and follows in the marts

-- Item -> EV stat.
Vitamins.STAT = {
  HP_UP = "hp", PROTEIN = "attack", IRON = "defense", CARBOS = "speed",
  CALCIUM = "specialAttack", ZINC = "specialDefense",
}

-- The "rose" line's stat: Crystal's own words for the four, the summary's
-- labels for the two specials.
local LABEL = {
  hp = { rom = "StatStrings.health", plain = "HEALTH" },
  attack = { rom = "StatStrings.attack", plain = "ATTACK" },
  defense = { rom = "StatStrings.defense", plain = "DEFENSE" },
  speed = { rom = "StatStrings.speed", plain = "SPEED" },
  specialAttack = { plain = "SPCL.ATK" },
  specialDefense = { plain = "SPCL.DEF" },
}

Vitamins.DESCRIPTION = {
  CALCIUM = "Raises SPCL.ATK<NEXT>of one POKéMON.",
  ZINC = "Raises SPCL.DEF<NEXT>of one POKéMON.",
}

-- How many EVs a vitamin gives `evs[stat]` (0 = refused).
function Vitamins.gain(Evs, evs, stat)
  local cur = math.max(0, math.floor(tonumber(evs and evs[stat]) or 0))
  local room = math.min(Evs.MAX - cur, Evs.TOTAL - Evs.total(evs))
  return math.max(0, math.min(Vitamins.GAIN, room))
end

-- The ZINC item: CALCIUM's attributes, its own id, name and words.
function Vitamins.zincItem(template)
  local out = {}
  for k, v in pairs(template or {}) do
    if k ~= "index" and k ~= "source" then out[k] = v end
  end
  out.id = Vitamins.ZINC
  out.name = Vitamins.ZINC
  out.description = Vitamins.DESCRIPTION.ZINC
  out.pocket = out.pocket or "ITEM"
  out.price = out.price or 9800
  out.fieldMenu = out.fieldMenu or "ITEMMENU_PARTY"
  out.battleMenu = out.battleMenu or "ITEMMENU_NOUSE"
  if out.canToss == nil then out.canToss = true end
  if out.canSelect == nil then out.canSelect = false end
  return out
end

-- The use of one vitamin, in the engine's item_effects shape:
-- use(ctx = { item, mon, data }) -> { used, text }.
function Vitamins.record(deps, itemId)
  local Evs, Mon, ItemEffects, Saves = deps.Evs, deps.Mon, deps.ItemEffects, deps.Saves
  local Happiness = deps.Happiness
  local stat = Vitamins.STAT[itemId]
  local function line(data, label, ...) return ItemEffects.text(data, label, ...) end
  local function label(data)
    local l = LABEL[stat]
    if l.rom then
      local ok, text = pcall(line, data, l.rom)
      if ok and type(text) == "string" and text ~= "" and text ~= l.rom then return text end
    end
    return l.plain
  end
  return {
    action = "vitamin", field = true, needsTarget = true,
    use = function(ctx)
      local mon, data = ctx.mon, ctx.data
      -- A Pokemon still on Crystal's stat experience (caught since the last
      -- save) is converted first.
      Saves.convert(Evs, Mon, mon, data)
      if not Evs.isEvs(mon.statExp) then mon.statExp = Evs.zero() end
      local add = Vitamins.gain(Evs, mon.statExp, stat)
      if add <= 0 then
        return { used = false, text = line(data, ItemEffects.TEXT_NO_EFFECT) }
      end
      mon.statExp[stat] = (mon.statExp[stat] or 0) + add
      -- engine/items/item_effects.asm:1208: stats again, current HP kept.
      local def = data and data.pokemon and data.pokemon[Mon.partySpecies(mon)]
      if def and def.baseStats then
        local stats = Mon.writeStats(mon, Mon.stats(def.baseStats, mon.dvs, mon.level, mon.statExp))
        mon.maxHp = stats.hp
      end
      if Happiness then Happiness.change(mon, "USEDITEM") end
      local name = mon.nickname or mon.name or mon.species or "?"
      return { used = true, text = line(data, "_ItemStatRoseText", name, label(data)) }
    end,
  }
end

-- All six records, by item id.
function Vitamins.records(deps)
  local out = {}
  for itemId in pairs(Vitamins.STAT) do out[itemId] = Vitamins.record(deps, itemId) end
  return out
end

-- Puts the records in the engine's tables: the module's own (read when the
-- game has no merged table) and the game's merged one.
function Vitamins.installRecords(ItemEffects, records, data)
  for id, rec in pairs(records) do
    ItemEffects.RECORDS[id] = rec
    if data and type(data.gen2ItemEffects) == "table" then data.gen2ItemEffects[id] = rec end
  end
end

-- ZINC right after CALCIUM in every mart list that sells CALCIUM.  Running
-- it again adds nothing.  Returns how many lists got it.
function Vitamins.stockMarts(data)
  local marts = data and data.gen2Marts
  local lists = type(marts) == "table" and marts.lists
  if type(lists) ~= "table" then return 0 end
  local n = 0
  for _, list in pairs(lists) do
    if type(list) == "table" then
      local at, has = nil, false
      for i, id in ipairs(list) do
        if id == Vitamins.TEMPLATE then at = i end
        if id == Vitamins.ZINC then has = true end
      end
      if at and not has then
        table.insert(list, at + 1, Vitamins.ZINC)
        n = n + 1
      end
    end
  end
  return n
end

return Vitamins
