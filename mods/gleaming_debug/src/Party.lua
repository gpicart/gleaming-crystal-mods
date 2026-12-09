-- The party in the debug menu (docs/dev/debug-plan.md, pull request 2),
-- written for Crystal's own records: DVs and stat experience, no natures
-- or abilities.
--
-- The root's row "Party" opens the party: a row a Pokemon, then "Add a
-- Pokemon".  A Pokemon's page:
--
--   Species     any species the game has (Kanto and Johto tabs); the level,
--               DVs, stat experience and item stay, the moves become the new
--               species' level-up moves at that level
--   Level       1 to 100; the stats and the experience follow, the moves stay
--   Move 1-4    a slot picks from the species' moves (level-up, TM/HM, egg,
--               tutor) or, on the All tab, any move the game has, new ones
--               another mod added included; "Remove" empties the slot and
--               the ones under it move up
--   Level-up moves   the four the species knows at its level, again
--   Held item   any item (the Held tab: the ones with a held effect)
--   Shiny       Crystal's shininess is the DVs: on sets Defense, Speed and
--               Special to 10 and Attack to 10 unless it already fits; off
--               moves Speed off 10
--   DVs         Attack, Defense, Speed, Special 0 to 15 (HP follows them),
--               "All 15"
--   Stat exp    the five, 0 to 65535, "All max"
--   Happiness   0 to 255
--   First / Remove   to the front of the party / out of it (never the last)
--
-- After the Pokemon, "Add a Pokemon" and "Copy a trainer's team" (the
-- party becomes that battle's team, src/Battle.lua).
--
-- Every change backs the save up first (ctx.touch).  The pages are the
-- debug mod's own list and number pages, opened through its API like any
-- other mod's.
local Party = {}

Party.ORDER = 20
Party.MAX_PARTY = 6
Party.MAX_MOVES = 4
Party.MAX_DV = 15
Party.MAX_STAT_EXP = 65535
Party.MAX_HAPPINESS = 255
Party.NEW_LEVEL = 5
Party.DVS = { { "attack", "Attack" }, { "defense", "Defense" }, { "speed", "Speed" }, { "special", "Special" } }
Party.STAT_EXP = { { "hp", "HP" }, { "attack", "Attack" }, { "defense", "Defense" }, { "speed", "Speed" },
  { "special", "Special" } }
Party.KANTO_LAST = 151

-- ------------------------------------------------------------ lists (pure)

-- Every species, in the Pokedex's order: { species, dex, name }.
function Party.speciesRows(pokemon, Names)
  local out = {}
  for species, def in pairs(pokemon or {}) do
    if type(def) == "table" and def.baseStats and (def.dex or def.index) then
      out[#out + 1] = { species = species, dex = tonumber(def.dex) or tonumber(def.index) or 9999,
        name = Names.of(def, species) }
    end
  end
  table.sort(out, function(a, b)
    if a.dex ~= b.dex then return a.dex < b.dex end
    return a.species < b.species
  end)
  return out
end

-- The moves a species learns (level-up, TM/HM, egg, tutor), each once,
-- by name.
function Party.movePool(def, moves, Names)
  local seen, out = {}, {}
  local function add(id)
    if type(id) == "string" and not seen[id] and (not moves or moves[id]) then
      seen[id] = true
      out[#out + 1] = id
    end
  end
  for _, e in ipairs((def and def.levelMoves) or {}) do add(type(e) == "table" and e.move or e) end
  for _, key in ipairs({ "tmhm", "eggMoves", "tutorMoves" }) do
    for _, id in ipairs((def and def[key]) or {}) do add(id) end
  end
  local function name(id) return Names.of(moves and moves[id], id) end
  table.sort(out, function(a, b) return name(a) < name(b) end)
  return out
end

-- Every move the game has (another mod's new ones too), by name.
function Party.allMoves(moves, Names)
  local out = {}
  for id, def in pairs(moves or {}) do
    if type(def) == "table" and def.name and id ~= "NO_MOVE" and id ~= "STRUGGLE" then out[#out + 1] = id end
  end
  table.sort(out, function(a, b) return Names.of(moves[a], a) < Names.of(moves[b], b) end)
  return out
end

-- ------------------------------------------------------------ edits (pure but for Mon)

-- Puts move `id` in `slot` (a slot past the last is added at the end); nil
-- removes the slot and the ones under it move up.  A move the Pokemon knows
-- in another slot is refused.  Answers whether it changed, and why not.
function Party.setMove(mon, slot, id, moves)
  mon.moves = mon.moves or {}
  if id == nil then
    if not mon.moves[slot] then return false, "empty slot" end
    if #mon.moves <= 1 then return false, "a Pokemon needs one move" end
    table.remove(mon.moves, slot)
    return true
  end
  for i, m in ipairs(mon.moves) do
    if i ~= slot and m.id == id then return false, "already known" end
  end
  local pp = moves and moves[id] and moves[id].pp or 0
  local entry = { id = id, pp = pp, maxPp = pp }
  if slot > #mon.moves then
    if #mon.moves >= Party.MAX_MOVES then return false, "four moves already" end
    mon.moves[#mon.moves + 1] = entry
  else
    mon.moves[slot] = entry
  end
  return true
end

-- The stats, the HP and the experience after a change of species, level,
-- DVs or stat exp.  The Pokemon comes out healed.
function Party.recompute(mon, data, Mon)
  local def = data.pokemon[mon.species]
  if mon.dvs then mon.dvs.hp = Mon.hpDV(mon.dvs) end
  mon.experience = Mon.experienceForLevel(Mon.growthFor(data, def.growthRate), mon.level)
  mon.shiny = nil
  mon.hp = nil
  Mon.refreshStats(mon, data)
  mon.hp = mon.maxHp
  mon.status = nil
  return mon
end

function Party.setSpecies(mon, species, data, Mon)
  local def = data.pokemon[species]
  if not def then return false end
  mon.species = species
  mon.moves = Mon.movesAtLevel(def, mon.level, data.moves)
  Party.recompute(mon, data, Mon)
  return true
end

function Party.setLevel(mon, level, data, Mon)
  mon.level = math.max(1, math.min(100, level))
  Party.recompute(mon, data, Mon)
  return true
end

function Party.resetMoves(mon, data, Mon)
  mon.moves = Mon.movesAtLevel(data.pokemon[mon.species], mon.level, data.moves)
  return true
end

-- Crystal's shininess is the DVs (Defense, Speed and Special 10, Attack 2,
-- 3, 6, 7, 10, 11, 14 or 15).
function Party.setShiny(mon, on, data, Mon)
  local dvs = mon.dvs
  if on then
    dvs.defense, dvs.speed, dvs.special = 10, 10, 10
    if not (dvs.attack and dvs.attack % 4 >= 2) then dvs.attack = 10 end
  elseif Mon.vanillaShiny(dvs) then
    dvs.speed = 11
  end
  Party.recompute(mon, data, Mon)
  if not on then mon.shiny = false end
  return true
end

function Party.setDv(mon, key, value, data, Mon)
  mon.dvs[key] = math.max(0, math.min(Party.MAX_DV, value))
  Party.recompute(mon, data, Mon)
  return true
end

function Party.setStatExp(mon, key, value, data, Mon)
  mon.statExp = mon.statExp or Mon.newStatExp()
  mon.statExp[key] = math.max(0, math.min(Party.MAX_STAT_EXP, value))
  Party.recompute(mon, data, Mon)
  return true
end

-- A new Pokemon at the end of the party (nil and why when it is full).
function Party.add(save, species, level, data, Mon)
  save.party = save.party or {}
  if #save.party >= Party.MAX_PARTY then return nil, "the party is full" end
  local mon = Mon.new(data, species, level)
  if not mon then return nil, "no such species" end
  Mon.stampOT(save, mon)
  save.party[#save.party + 1] = mon
  return mon
end

function Party.remove(save, index)
  if #(save.party or {}) <= 1 then return false, "the last Pokemon stays" end
  table.remove(save.party, index)
  return true
end

function Party.first(save, index)
  local mon = table.remove(save.party, index)
  table.insert(save.party, 1, mon)
  return true
end

-- A Pokemon page's rows with the rows other mods give in place of the
-- menu's own (the API's monRow, `given` by the replaced label) and the new
-- ones they add.
local function bound(g, mon)
  return { label = g.label, colour = g.colour,
    value = g.value and function(ctx) return g.value(mon, ctx) end,
    action = g.action and function(ctx) return g.action(mon, ctx) end }
end

-- `added` (optional) is the API's new rows ({ after = <label> }), each put
-- after the row it names, at the end when the page has none.
function Party.giveRows(rows, given, mon, added)
  for i, row in ipairs(rows) do
    local g = given and given[row.label]
    if g then rows[i] = bound(g, mon) end
  end
  for _, g in ipairs(added or {}) do
    local at = #rows + 1
    for i, row in ipairs(rows) do
      if row.label == g.after then at = i + 1 end
    end
    table.insert(rows, at, bound(g, mon))
  end
  return rows
end

-- ------------------------------------------------------------ the pages

-- The species list (Kanto and Johto tabs); `onPick(species, ctx)` on A.
-- The battle's wild tab picks its species here too.
function Party.pickSpecies(api, deps, ctx, onPick, title)
  local Names = deps.Names
  local data = ctx.game.data
  local all = Party.speciesRows(data.pokemon, Names)
  api.list({
    title = title, tabs = { "Kanto", "Johto" }, hint = "A Pick   SEL Region   B Back",
    rows = function(tab)
      local rows = {}
      for _, s in ipairs(all) do
        if (tab == 1) == (s.dex <= Party.KANTO_LAST) then
          rows[#rows + 1] = { species = s.species, label = s.name, value = string.format("#%03d", s.dex) }
        end
      end
      return rows
    end,
    onPick = function(row, pctx) onPick(row.species, pctx) end,
  })
end


function Party.register(api, deps)
  local Names, List = deps.Names, deps.List
  local function Mon() return deps.Mon or require("src.battle.gen2.Mon") end
  local GOLD = List.COL.gold

  local function monLabel(data, mon)
    local name = mon.nickname or Names.species(data, mon.species)
    return name .. (mon.shiny and " *" or "")
  end

  -- An edit: the backup first, the change, a note on the page.
  local function edit(ctx, fn, note)
    ctx.touch()
    local ok, why = fn()
    if ok == false or ok == nil then
      if why then ctx.say("Cannot: " .. tostring(why), List.COL.red) end
      return false
    end
    if note then ctx.say(note) end
    return true
  end

  local function pickMove(ctx, mon, slot)
    local data = ctx.game.data
    local def = data.pokemon[mon.species]
    local pools = { Party.movePool(def, data.moves, Names), Party.allMoves(data.moves, Names) }
    api.list({
      title = "Move " .. slot, tabs = { "Learns", "All" }, hint = "A Teach   SEL All   B Back",
      rows = function(tab)
        local rows = {}
        if mon.moves[slot] then
          rows[1] = { label = "Remove", dim = true, remove = true }
        end
        for _, id in ipairs(pools[tab] or {}) do
          local m = data.moves[id]
          rows[#rows + 1] = { id = id, label = Names.move(data, id),
            value = Names.pretty(tostring(m.type or "")):gsub("_type$", "") .. " " ..
              ((tonumber(m.power) or 0) > 0 and tostring(m.power) or "-") }
        end
        return rows
      end,
      onPick = function(row, pctx)
        local id = not row.remove and row.id or nil
        local ok = edit(pctx, function() return Party.setMove(mon, slot, id, data.moves) end)
        if ok then pctx.close() end
      end,
    })
  end

  local function pickSpecies(ctx, onPick, title) return Party.pickSpecies(api, deps, ctx, onPick, title) end

  local function pickItem(ctx, mon)
    local data = ctx.game.data
    api.list({
      title = "Held item", tabs = { "Held", "All" }, hint = "A Give   SEL All   B Back",
      rows = function(tab)
        local rows = { { label = "None", dim = true } }
        for _, id in ipairs(deps.Items.ids(data.items, tab == 1 and "held" or nil, Names)) do
          rows[#rows + 1] = { id = id, label = Names.item(data, id) }
        end
        return rows
      end,
      onPick = function(row, pctx)
        if edit(pctx, function() mon.item = row.id return true end) then pctx.close() end
      end,
    })
  end

  local function numberRow(label, get, min, max, set, opts)
    opts = opts or {}
    return { label = label, value = function() return tostring(get()) end, colour = opts.colour,
      action = function()
        api.number({ title = opts.title or label, label = label, min = min, max = max, value = get(),
          step = opts.step, big = opts.big,
          onSet = function(v, nctx) edit(nctx, function() return set(v) end, label .. " " .. v) end })
      end }
  end

  local function openDvs(mon, data)
    api.list({
      title = "DVs", hint = "A Change   B Back",
      rows = function()
        local rows = {}
        for _, d in ipairs(Party.DVS) do
          rows[#rows + 1] = numberRow(d[2], function() return mon.dvs[d[1]] or 0 end, 0, Party.MAX_DV,
            function(v) return Party.setDv(mon, d[1], v, data, Mon()) end, { big = 5 })
        end
        rows[#rows + 1] = { label = "HP", value = tostring(Mon().hpDV(mon.dvs)), dim = true }
        rows[#rows + 1] = { label = "All 15", action = function(ctx)
          edit(ctx, function()
            for _, d in ipairs(Party.DVS) do mon.dvs[d[1]] = Party.MAX_DV end
            Party.recompute(mon, data, Mon())
            return true
          end, "All DVs 15")
        end }
        return rows
      end,
    })
  end

  local function openStatExp(mon, data)
    api.list({
      title = "Stat exp", hint = "A Change   B Back",
      rows = function()
        local rows = {}
        for _, d in ipairs(Party.STAT_EXP) do
          rows[#rows + 1] = numberRow(d[2], function() return (mon.statExp or {})[d[1]] or 0 end, 0,
            Party.MAX_STAT_EXP, function(v) return Party.setStatExp(mon, d[1], v, data, Mon()) end,
            { step = 1000, big = 10000 })
        end
        rows[#rows + 1] = { label = "All max", action = function(ctx)
          edit(ctx, function()
            mon.statExp = mon.statExp or Mon().newStatExp()
            for _, d in ipairs(Party.STAT_EXP) do mon.statExp[d[1]] = Party.MAX_STAT_EXP end
            Party.recompute(mon, data, Mon())
            return true
          end, "Stat exp maxed")
        end }
        rows[#rows + 1] = { label = "All 0", action = function(ctx)
          edit(ctx, function()
            mon.statExp = Mon().newStatExp()
            Party.recompute(mon, data, Mon())
            return true
          end, "Stat exp 0")
        end }
        return rows
      end,
    })
  end

  local function openMon(ctx, mon)
    local game = ctx.game
    local data = game.data
    api.list({
      title = monLabel(data, mon), hint = "A Change   B Back",
      rows = function()
        local rows = {
          { label = "Species", value = Names.species(data, mon.species), action = function(c)
            pickSpecies(c, function(species, pctx)
              if edit(pctx, function() return Party.setSpecies(mon, species, data, Mon()) end) then pctx.close() end
            end, "Species")
          end },
          numberRow("Level", function() return mon.level end, 1, 100,
            function(v) return Party.setLevel(mon, v, data, Mon()) end, { colour = GOLD }),
        }
        for slot = 1, Party.MAX_MOVES do
          local m = mon.moves[slot]
          if m or slot == #mon.moves + 1 then
            rows[#rows + 1] = { label = "Move " .. slot, value = m and Names.move(data, m.id) or "-",
              action = function(c) pickMove(c, mon, slot) end }
          end
        end
        rows[#rows + 1] = { label = "Level-up moves", value = "reset", action = function(c)
          edit(c, function() return Party.resetMoves(mon, data, Mon()) end, "Moves of Lv " .. mon.level)
        end }
        rows[#rows + 1] = { label = "Held item", value = Names.item(data, mon.item),
          action = function(c) pickItem(c, mon) end }
        rows[#rows + 1] = { label = "Shiny", value = mon.shiny and "On" or "Off",
          colour = mon.shiny and List.COL.green or nil,
          action = function(c)
            edit(c, function() return Party.setShiny(mon, not mon.shiny, data, Mon()) end,
              "Shiny " .. (mon.shiny and "off" or "on") .. ": the DVs changed")
          end }
        local dv = mon.dvs or {}
        rows[#rows + 1] = { label = "DVs", value = string.format("%d/%d/%d/%d", dv.attack or 0, dv.defense or 0,
          dv.speed or 0, dv.special or 0), action = function() openDvs(mon, data) end }
        local se = mon.statExp or {}
        local total = 0
        for _, d in ipairs(Party.STAT_EXP) do total = total + (se[d[1]] or 0) end
        rows[#rows + 1] = { label = "Stat exp", value = tostring(total),
          action = function() openStatExp(mon, data) end }
        rows[#rows + 1] = numberRow("Happiness", function() return mon.happiness or 0 end, 0, Party.MAX_HAPPINESS,
          function(v) mon.happiness = v return true end, { step = 1, big = 50 })
        rows[#rows + 1] = { label = "Move to first", action = function(c)
          local i
          for k, m in ipairs(game.save.party) do if m == mon then i = k end end
          if i then edit(c, function() return Party.first(game.save, i) end, "First in the party") end
        end }
        rows[#rows + 1] = { label = "Remove from party", action = function(c)
          local i
          for k, m in ipairs(game.save.party) do if m == mon then i = k end end
          if i and edit(c, function() return Party.remove(game.save, i) end) then c.close() end
        end }
        return Party.giveRows(rows, deps.monRows and deps.monRows(), mon, deps.monAdds and deps.monAdds())
      end,
    })
  end

  local function openParty(ctx)
    local game = ctx.game
    api.list({
      title = "Party", hint = "A Edit   B Back",
      rows = function()
        local rows = {}
        for _, mon in ipairs(game.save.party or {}) do
          rows[#rows + 1] = { label = monLabel(game.data, mon), value = "Lv " .. tostring(mon.level),
            action = function(c) openMon(c, mon) end }
        end
        if #rows < Party.MAX_PARTY then
          rows[#rows + 1] = { label = "Add a Pok\xc3\xa9mon", dim = true, action = function(c)
            pickSpecies(c, function(species, pctx)
              local mon, why
              if edit(pctx, function()
                mon, why = Party.add(game.save, species, Party.NEW_LEVEL, game.data, Mon())
                return mon ~= nil, why
              end, Names.species(game.data, species) .. " joined at Lv " .. Party.NEW_LEVEL) then
                pctx.close()
              end
            end, "Add a Pok\xc3\xa9mon")
          end }
        end
        if deps.Battle and deps.Battle.openCopy then
          rows[#rows + 1] = { label = "Copy a trainer's team", dim = true,
            action = function(c) deps.Battle.openCopy(c) end }
        end
        return rows
      end,
    })
  end

  api.addRow({ order = Party.ORDER, label = "Party",
    value = function(ctx) return #((ctx.game.save and ctx.game.save.party) or {}) .. " Pok\xc3\xa9mon" end,
    action = openParty })
end

return Party
