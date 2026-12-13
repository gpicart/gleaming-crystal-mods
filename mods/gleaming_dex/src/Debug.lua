-- Gleaming Dex's rows in the debug menu (gleaming_debug, a development tool;
-- docs/dev/dex-dexnav-box-plan.md, gleaming_dex PR 5).  Only used when that
-- mod is installed: main.lua asks `mod.find("gleaming_debug")` when the game
-- is ready and hands its exports here.  Nothing here runs in a game without
-- it.
--
-- The rows sit on the Mods page, in the Dex tab, under the mod's option
-- (POKEDEX; the debug menu lists it itself):
--
--   Fill the dex   every species seen and caught
--   Only seen      every species seen, none caught (Stats, Bio and Moves
--                  dimmed, sizes and text "?????")
--   Some caught    every species seen, one in three caught
--   Empty dex      nothing seen
--   Unown dex      the Unown dex unlocked with all 26 letters
--   Pokedex        the Pokedex, as START > POKEDEX opens it
--   New entry      the new entry after a catch, for the lead Pokemon (or
--                  Chikorita)
--   Evolve lead    the lead Pokemon evolves now (its first evolution), its
--                  new species taken off the Pokedex first, so its new
--                  entry opens after the evolution
local Debug = {}

Debug.ID = "gleaming_dex"
Debug.TITLE = "Dex"
Debug.LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

-- Every species of the Pokedex: the dex entries' keys (data.gen2Pokedex,
-- what the engine's Pokedex reads).
function Debug.species(data)
  local out = {}
  local entries = data and data.gen2Pokedex and data.gen2Pokedex.entries or {}
  for species in pairs(entries) do out[#out + 1] = species end
  table.sort(out)
  return out
end

-- Fills save.pokedex: every species seen when `seen`; caught when
-- `caught(i, species)` says so.  Returns how many are caught.
function Debug.fill(save, list, seen, caught)
  save.pokedex = save.pokedex or {}
  save.pokedex.seen, save.pokedex.caught = {}, {}
  local n = 0
  for i, species in ipairs(list) do
    if seen then save.pokedex.seen[species] = true end
    if seen and caught and caught(i, species) then
      save.pokedex.caught[species] = true
      n = n + 1
    end
  end
  return n
end

-- The lead's first evolution: { mon, row } or nil (an Egg, no lead, a
-- species that does not evolve).
function Debug.leadEvolution(save, data)
  local lead = save and save.party and save.party[1]
  if not lead or lead.isEgg then return nil end
  local def = data and data.pokemon and data.pokemon[lead.species]
  local row = def and def.evolutions and def.evolutions[1]
  if not (row and row.into) then return nil end
  return { mon = lead, row = row }
end

-- Adds the Dex tab.  `api` is gleaming_debug's exports.
function Debug.register(api)
  local function screens() return require("src.ui.Screens") end
  local function list(ctx) return Debug.species(ctx.game.data) end
  local function fill(ctx, seen, caught, said)
    ctx.touch()
    local n = Debug.fill(ctx.game.save, list(ctx), seen, caught)
    ctx.say(said:format(n))
  end
  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Fill the dex", value = "All", action = function(ctx)
            fill(ctx, true, function() return true end, "%d caught")
          end },
        { label = "Only seen", value = "Seen", action = function(ctx)
            fill(ctx, true, nil, "All seen, %d caught")
          end },
        { label = "Some caught", value = "1 in 3", action = function(ctx)
            fill(ctx, true, function(i) return i % 3 == 1 end, "%d caught")
          end },
        { label = "Empty dex", value = "None", action = function(ctx)
            fill(ctx, false, nil, "Empty (%d)")
          end },
        { label = "Unown dex", value = "A-Z", action = function(ctx)
            local Unown = require("src.core.gen2.Unown")
            local save = ctx.game.save
            ctx.touch()
            save.engineFlags = save.engineFlags or {}
            save.engineFlags[Unown.ENGINE_UNOWN_DEX] = true
            save.unownDex = {}
            for i = 1, #Debug.LETTERS do save.unownDex[i] = Debug.LETTERS:sub(i, i) end
            ctx.say("26 letters")
          end },
        { label = "Pokedex", value = "Open", action = function(ctx)
            local game = ctx.game
            screens().push(game, "Gen2PokedexMenu", { onClose = function() game.stack:pop() end })
          end },
        { label = "New entry", value = "Lead", action = function(ctx)
            local game = ctx.game
            local lead = (game.save.party or {})[1]
            local species = lead and not lead.isEgg and lead.species or "CHIKORITA"
            game.save.pokedex = game.save.pokedex or { seen = {}, caught = {} }
            game.save.pokedex.seen[species], game.save.pokedex.caught[species] = true, true
            screens().push(game, "Gen2PokedexMenu", { entrySpecies = species, newEntry = true,
              onClose = function() game.stack:pop() end })
          end },
        { label = "Evolve lead", value = "Now", action = function(ctx)
            local game = ctx.game
            local save = game.save
            local evo = Debug.leadEvolution(save, game.data)
            if not evo then return ctx.say("No evolution") end
            ctx.touch()
            save.pokedex = save.pokedex or { seen = {}, caught = {} }
            save.pokedex.seen[evo.row.into], save.pokedex.caught[evo.row.into] = nil, nil
            screens().push(game, "Gen2EvolutionAnim", { mon = evo.mon, entry = evo.row, index = 1,
              party = save.party, save = save, force = true,
              onDone = function()
                game.stack:pop()
                if game.restartMapMusicAfterEvolution then pcall(game.restartMapMusicAfterEvolution, game) end
              end })
          end },
      }
    end,
  })
end

return Debug
