-- Gleaming Natures' rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/natures-plan.md, pull request 5).  Only used when that mod
-- is installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready and hands its exports here.  Nothing here runs in a game without it.
--
-- The party editor's Pokemon page gets a "Nature" row after "Held item":
-- the nature now, A opens the 25, one tab per stat raised (SELECT goes
-- round them), the one it has in green, and "None" (as before the mod: the
-- next save gives it the sum's).
--
-- On the Mods page, in the Natures tab:
--
--   Party natures     each Pokemon with its nature; A opens the same 25
--   Clear the party   every Pokemon of the party back to no nature, to try
--                     what a save from before the mod gets
--   Trade the lead    the first Pokemon through the link packet and back,
--                     as a trade with a game with the mod brings it
--   Trade, no mod     the same, as a game that never had the mod sends it
--                     back, with no record (it gets the sum's)
local Debug = {}

Debug.ID = "gleaming_natures"
Debug.TITLE = "Natures"
Debug.AFTER = "Held item"
Debug.GREEN = { 48, 184, 72 }
Debug.NONE = "None"

-- The five stats a nature moves, short, in Natures.STATS' order.
Debug.SHORT = { attack = "Atk", defense = "Def", speed = "Spe", specialAttack = "SpA", specialDefense = "SpD" }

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

-- "+Atk -SpA", or "neutral".  `Natures` is src/Natures.lua.
function Debug.effectText(Natures, name)
  local up, down = Natures.effect(name)
  if not up then return "neutral" end
  return "+" .. Debug.SHORT[up] .. " -" .. Debug.SHORT[down]
end

-- The tabs of the picker: "+Atk", "+Def", ...
function Debug.tabs(Natures)
  local out = {}
  for i, stat in ipairs(Natures.STATS) do out[i] = "+" .. Debug.SHORT[stat] end
  return out
end

-- The rows of one tab (1-5, the stat raised): the five natures of that row
-- of the grid, then "None".  `now` is the name the Pokemon has, or nil.
function Debug.pickRows(Natures, tab, now)
  local out = {}
  for down = 1, #Natures.STATS do
    local name = Natures.nameOf(tab - 1, down - 1)
    out[#out + 1] = { label = name, value = Debug.effectText(Natures, name), name = name,
      colour = name == now and Debug.GREEN or nil }
  end
  out[#out + 1] = { label = Debug.NONE, value = "before the mod", colour = now == nil and Debug.GREEN or nil }
  return out
end

-- Takes a Pokemon's nature off (its keys), as a Pokemon from before the mod.
function Debug.clear(Natures, mon)
  if type(mon) ~= "table" or type(mon.dvs) ~= "table" then return false end
  local had = Natures.has(mon.dvs)
  mon.dvs[Natures.KEY.up], mon.dvs[Natures.KEY.down] = nil, nil
  return had
end

-- ------------------------------------------------------------ the pages

-- `api` is gleaming_debug's exports.  `deps`: { Natures (src/Natures.lua),
-- exports (the mod's), refresh(mon, data) (works the stats out again),
-- trade(mon, data, keepRecord) (src/Link.lua's round trip: the Pokemon
-- that comes back) }.
function Debug.register(api, deps)
  local Natures, exports = deps.Natures, deps.exports
  local function dataOf(ctx) return ctx and ctx.game and ctx.game.data end
  -- What a Pokemon has now, without giving it one (exports.get would).
  local function now(mon) return Natures.name(mon and mon.dvs) end

  local function pick(mon, ctx)
    local data = dataOf(ctx)
    local up = Natures.read(mon.dvs)
    return api.list({
      title = Debug.speciesName(data, mon.species) .. " nature", hint = "A Set   SEL Raised   B Back",
      tabs = Debug.tabs(Natures), tab = (up or 0) + 1,
      rows = function(tab)
        local rows = Debug.pickRows(Natures, tab or 1, now(mon))
        for _, r in ipairs(rows) do
          r.action = function(c)
            c.touch()
            if r.name then
              exports.set(mon, r.name, data)
              c.say("Nature " .. r.name)
            else
              Debug.clear(Natures, mon)
              if deps.refresh then deps.refresh(mon, data) end
              c.say("No nature: the next save gives the sum's")
            end
          end
        end
        return rows
      end,
    })
  end

  local function openParty(ctx)
    local game = ctx.game
    return api.list({
      title = "Party natures", hint = "A Change   B Back", empty = "No party",
      rows = function()
        local rows = {}
        for _, mon in ipairs(game.save and game.save.party or {}) do
          local name = now(mon)
          rows[#rows + 1] = { label = ("%s  %d"):format(Debug.speciesName(game.data, mon.species), mon.level or 0),
            value = name and (name .. " " .. Debug.effectText(Natures, name)) or "-",
            action = function(c) pick(mon, c) end }
        end
        return rows
      end,
    })
  end

  local function trade(ctx, keep)
    local game = ctx.game
    local party = game and game.save and game.save.party
    local lead = party and party[1]
    if not lead then return ctx.say("No party") end
    local before = now(lead) or "none"
    ctx.touch()
    local back = deps.trade(lead, game.data, keep)
    if not back then return ctx.say("The packet was refused") end
    party[1] = back
    ctx.say(("Sent %s, came back %s"):format(before, now(back) or "none"))
  end

  if api.monRow then
    api.monRow({ after = Debug.AFTER, label = "Nature",
      value = function(mon) return now(mon) or "-" end,
      action = function(mon, ctx) return pick(mon, ctx) end })
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function(ctx)
      local party = ctx and ctx.game and ctx.game.save and ctx.game.save.party or {}
      return {
        { label = "Party natures", value = #party .. " Pok\xc3\xa9mon", action = openParty },
        { label = "Clear the party", value = "no nature", action = function(c)
          c.touch()
          local n = 0
          for _, mon in ipairs(party) do
            if Debug.clear(Natures, mon) then
              n = n + 1
              if deps.refresh then deps.refresh(mon, dataOf(c)) end
            end
          end
          c.say(n .. " cleared: the next save gives the sum's")
        end },
        { label = "Trade the lead", value = "with the mod", action = function(c) trade(c, true) end },
        { label = "Trade, no mod", value = "sum's", action = function(c) trade(c, false) end },
      }
    end,
  })
end

return Debug
