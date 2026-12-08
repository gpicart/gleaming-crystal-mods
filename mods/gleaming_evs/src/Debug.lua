-- Gleaming EVs' rows in the debug menu (gleaming_debug, a development tool;
-- docs/dev/evs-plan.md, PR 6).  Only used when that mod is installed:
-- main.lua asks `mod.find("gleaming_debug")` when the game is ready and
-- hands its exports here.  Nothing here runs in a game without it.
--
-- On the Mods page, in the EVs tab:
--
--   Party EVs      each Pokemon with its total; A opens its six EVs
--   Fight a yield  one tab a stat, the species that give it; A fights one
--                  at level 2 and the party keeps what it earned
--
-- A Pokemon's page: the six EVs (0 to 252, the one changed is kept before
-- the rest when the total passes 510), the total, four spreads that max two
-- stats, and Clear.  The party editor's own "Stat exp" row (Crystal's five
-- words) becomes "EVs" and opens the same page.
local Debug = {}

Debug.ID = "gleaming_evs"
Debug.TITLE = "EVs"
Debug.FIGHT_LEVEL = 2

-- The summary's order (HP, ATK, DEF, SPATK, SPDEF, SPEED), not Evs.ORDER.
Debug.STATS = {
  { "hp", "HP", "HP" }, { "attack", "Attack", "Atk" }, { "defense", "Defense", "Def" },
  { "specialAttack", "Sp. Atk", "SpA" }, { "specialDefense", "Sp. Def", "SpD" }, { "speed", "Speed", "Spe" },
}

-- Two stats at 252 and the 6 left over in a third, the stats kept first.
Debug.SPREADS = {
  { label = "Attack + Speed", first = { "attack", "speed", "hp" } },
  { label = "Sp. Atk + Speed", first = { "specialAttack", "speed", "hp" } },
  { label = "HP + Defense", first = { "hp", "defense", "specialDefense" } },
  { label = "HP + Sp. Def", first = { "hp", "specialDefense", "defense" } },
}

-- ------------------------------------------------------------ pure

function Debug.pretty(text)
  text = tostring(text or "?"):gsub("_", " ")
  return (text:gsub("[^%s]+", function(w)
    if not w:match("%a") then return w end
    return w:sub(1, 1):upper() .. w:sub(2):lower()
  end))
end

function Debug.speciesName(data, id)
  local def = data and data.pokemon and data.pokemon[id]
  local name = type(def) == "table" and def.name
  if type(name) ~= "string" or name == "" then name = id end
  return Debug.pretty(name)
end

-- "312/510".
function Debug.totalText(Evs, evs)
  return ("%d/%d"):format(Evs.total(evs or {}), Evs.TOTAL)
end

-- A spread with one stat changed, made legal with that stat first.
function Debug.setOne(Evs, evs, key, value)
  local out = Evs.copy(evs or Evs.zero())
  out[key] = value
  return Evs.legal(out, { key })
end

-- One of Debug.SPREADS as six EVs: 252, 252 and what is left.
function Debug.spread(Evs, entry)
  local out = Evs.zero()
  for _, key in ipairs(entry.first) do out[key] = Evs.MAX end
  return Evs.legal(out, entry.first)
end

-- "2 Atk 1 Spe".
function Debug.yieldText(yield)
  local parts = {}
  for _, s in ipairs(Debug.STATS) do
    local n = yield and yield[s[1]] or 0
    if n > 0 then parts[#parts + 1] = n .. " " .. s[3] end
  end
  return table.concat(parts, " ")
end

-- The species that give `key`, the most first, then in the Pokedex's order:
-- { species, name, amount, text }.
function Debug.givers(Yields, data, key)
  local out = {}
  for species, def in pairs(data and data.pokemon or {}) do
    local y = type(def) == "table" and def.dex and Yields.BY_SPECIES[species]
    if y and (y[key] or 0) > 0 then
      out[#out + 1] = { species = species, name = Debug.speciesName(data, species), amount = y[key],
        dex = def.dex, text = Debug.yieldText(y) }
    end
  end
  table.sort(out, function(a, b)
    if a.amount ~= b.amount then return a.amount > b.amount end
    return a.dex < b.dex
  end)
  return out
end

-- ------------------------------------------------------------ the pages

-- `deps` = { Evs, Yields, get(mon, data), set(mon, evs, first, data) }.
function Debug.register(api, deps)
  local Evs = deps.Evs

  local function write(ctx, mon, evs, first, note)
    ctx.touch()
    deps.set(mon, evs, first, ctx.game.data)
    ctx.say(note)
  end

  local function openMon(mon, ctx)
    local data = ctx.game.data
    return api.list({
      title = Debug.speciesName(data, mon.species) .. " EVs", hint = "A Change   B Back",
      rows = function()
        local evs = deps.get(mon, data)
        local rows = {}
        for _, s in ipairs(Debug.STATS) do
          rows[#rows + 1] = { label = s[2], value = tostring(evs[s[1]] or 0), action = function()
            api.number({ title = s[2] .. " EVs", label = s[2], min = 0, max = Evs.MAX,
              value = evs[s[1]] or 0, step = 4, big = 52,
              onSet = function(v, nctx)
                local now = Debug.setOne(Evs, deps.get(mon, data), s[1], v)
                write(nctx, mon, now, { s[1] }, ("%s %d, total %s"):format(s[2], now[s[1]],
                  Debug.totalText(Evs, now)))
              end })
          end }
        end
        rows[#rows + 1] = { label = "Total", value = Debug.totalText(Evs, evs), dim = true }
        for _, entry in ipairs(Debug.SPREADS) do
          rows[#rows + 1] = { label = entry.label, value = "max", action = function(c)
            write(c, mon, Debug.spread(Evs, entry), entry.first, entry.label .. " maxed")
          end }
        end
        rows[#rows + 1] = { label = "Clear", value = "all 0", action = function(c)
          write(c, mon, Evs.zero(), nil, "EVs 0")
        end }
        return rows
      end,
    })
  end

  local function openParty(ctx)
    local game = ctx.game
    return api.list({
      title = "Party EVs", hint = "A Edit   B Back", empty = "No party",
      rows = function()
        local rows = {}
        for _, mon in ipairs(game.save and game.save.party or {}) do
          if not mon.isEgg then
            rows[#rows + 1] = { label = ("%s  %d"):format(Debug.speciesName(game.data, mon.species), mon.level or 0),
              value = Debug.totalText(Evs, deps.get(mon, game.data)),
              action = function(c) openMon(mon, c) end }
          end
        end
        return rows
      end,
    })
  end

  local function openFight(ctx)
    local data = ctx.game.data
    local labels = {}
    for i, s in ipairs(Debug.STATS) do labels[i] = s[3] end
    return api.list({
      title = "Fight a yield", tabs = labels, hint = "A Fight   SEL Stat   B Back",
      rows = function(tab)
        local rows = {}
        for _, g in ipairs(Debug.givers(deps.Yields, data, Debug.STATS[tab or 1][1])) do
          rows[#rows + 1] = { label = g.name, value = g.text, species = g.species }
        end
        return rows
      end,
      onPick = function(row, pctx)
        local ok, why = api.battle({ wild = { species = row.species, level = Debug.FIGHT_LEVEL }, keepParty = true })
        if not ok then pctx.say("Cannot fight: " .. tostring(why)) end
      end,
    })
  end

  if api.monRow then
    api.monRow({ replaces = "Stat exp", label = "EVs",
      value = function(mon, ctx) return Debug.totalText(Evs, deps.get(mon, ctx and ctx.game and ctx.game.data)) end,
      action = function(mon, ctx) return openMon(mon, ctx) end })
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function(ctx)
      local party = ctx and ctx.game and ctx.game.save and ctx.game.save.party or {}
      return {
        { label = "Party EVs", value = #party .. " Pok\xc3\xa9mon", action = openParty },
        { label = "Fight a yield", value = "Lv " .. Debug.FIGHT_LEVEL, action = openFight },
      }
    end,
  })
end

return Debug
