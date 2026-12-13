-- Gleaming Shiny's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/options-plan.md, PR 2).  Only used when that mod is
-- installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready and hands its exports here.  Nothing here runs in a game without it.
--
-- On the Mods page, in the Shiny tab (under the SHINY ODDS row the page
-- draws itself from the mod's option):
--
--   Chance now      Crystal's 1 in 8192 and the extra roll together
--   Fight a wild    any species at level 5, through the game's own wild
--                   battle, so it takes the mod's roll as any wild Pokemon
--   Gift a Pokemon  any species at level 5, through Crystal's `givepoke`
--                   (World:givePoke), the way a script's gift takes it
--   Gift an Egg     any species, through Crystal's `giveegg`
--                   (World:giveEgg), as the Togepi Egg
--   Shiny trainer here
--                   ON: the next trainer battle shows its last Pokemon
--                   shiny, whoever the trainer is (SHINY TRAINERS)
--
-- A gift says whether it came out shiny.
local Debug = {}

Debug.ID = "gleaming_shiny"
Debug.TITLE = "Shiny"
Debug.LEVEL = 5
Debug.PARTY_SIZE = 6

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

-- "1 in 482" (CRYSTAL: "1 in 8192").
function Debug.chanceText(Odds, denominator)
  return ("1 in %d"):format(math.floor(1 / Odds.chance(denominator) + 0.5))
end

-- Every species with a Pokedex number, in its order:
-- { species, name, index, dex }.
function Debug.species(data)
  local out = {}
  for id, def in pairs(data and data.pokemon or {}) do
    if type(def) == "table" and def.dex and def.index then
      out[#out + 1] = { species = id, name = Debug.speciesName(data, id), index = def.index, dex = def.dex }
    end
  end
  table.sort(out, function(a, b) return a.dex < b.dex end)
  return out
end

-- "Eevee Lv 5 given: SHINY".
function Debug.giftLine(name, what, mon)
  if not mon then return name .. ": not given" end
  return ("%s %s given: %s"):format(name, what, (mon.shiny and "SHINY") or "not shiny")
end

-- ------------------------------------------------------------ the pages

-- `deps` = { Odds, odds() -> the row's denominator, forceTrainer(on),
-- forced() }.
function Debug.register(api, deps)
  local Odds = deps.Odds

  local function speciesList(title, hint, onPick)
    return function(ctx)
      local data = ctx.game.data
      return api.list({
        title = title, hint = hint,
        rows = function()
          local rows = {}
          for _, s in ipairs(Debug.species(data)) do
            rows[#rows + 1] = { label = s.name, value = ("%03d"):format(s.dex), entry = s }
          end
          return rows
        end,
        onPick = function(row, pctx) return onPick(row.entry, pctx or ctx) end,
      })
    end
  end

  local function partyFull(game)
    local party = game and game.save and game.save.party or {}
    return #party >= Debug.PARTY_SIZE
  end

  local openFight = speciesList("Fight a wild", "A Fight   B Back", function(entry, ctx)
    local ok, why = api.battle({ wild = { species = entry.species, level = Debug.LEVEL } })
    if not ok then ctx.say("Cannot fight: " .. tostring(why)) end
  end)

  local openGift = speciesList("Gift a Pokemon", "A Give   B Back", function(entry, ctx)
    local game = ctx.game
    local world = game and game.world
    if not (world and world.givePoke) then return ctx.say("No world to give from") end
    if partyFull(game) then return ctx.say("Party full") end
    ctx.touch()
    local mon = world:givePoke(entry.index, Debug.LEVEL, 0)
    ctx.say(Debug.giftLine(entry.name, "Lv " .. Debug.LEVEL, mon))
  end)

  local openEgg = speciesList("Gift an Egg", "A Give   B Back", function(entry, ctx)
    local game = ctx.game
    local world = game and game.world
    if not (world and world.giveEgg) then return ctx.say("No world to give from") end
    if partyFull(game) then return ctx.say("Party full") end
    ctx.touch()
    local given = world:giveEgg(entry.index)
    local party = game.save and game.save.party or {}
    ctx.say(Debug.giftLine(entry.name, "Egg", given and party[#party] or nil))
  end)

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function(ctx)
      local party = ctx and ctx.game and ctx.game.save and ctx.game.save.party or {}
      local count = ("party %d/%d"):format(#party, Debug.PARTY_SIZE)
      return {
        { label = "Chance now", value = function() return Debug.chanceText(Odds, deps.odds()) end, dim = true },
        { label = "Fight a wild", value = "Lv " .. Debug.LEVEL, action = openFight },
        { label = "Gift a Pokemon", value = count, action = openGift },
        { label = "Gift an Egg", value = count, action = openEgg },
        { label = "Shiny trainer here", value = function() return deps.forced and deps.forced() and "ON" or "OFF" end,
          action = function(c)
            if not deps.forceTrainer then return end
            local on = not deps.forced()
            deps.forceTrainer(on)
            if c and c.say then c.say(on and "Next trainer: last Pokemon shiny" or "Next trainer: as it comes") end
          end },
      }
    end,
  })
end

return Debug
