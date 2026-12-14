-- Gleaming Moments' rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/screens-rest-plan.md, PR 10).  Only used when that mod is
-- installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready and hands its exports here.  Nothing here runs in a game without
-- it.
--
-- The rows sit on the Mods page, in the Moments tab, under the mod's
-- option (MOMENTS; the debug menu lists it itself):
--
--   Evolve        the party's first Pokemon evolves into the first species
--                 its row names, as after a level up (B can stop it); the
--                 party is changed for real
--   Hatch         an Egg of the first Pokemon's species, ready, hatches as
--                 on a walk (Huh?, the animation, the card, the nickname)
--   Hall of Fame  the party is inducted, without the credits: a team is
--                 added to the save's Hall of Fame
--   PC viewer     the Hall of Fame on the PC
--
-- Each one that changes the save backs it up first (ctx.touch).
local Debug = {}

Debug.ID = "gleaming_moments"
Debug.TITLE = "Moments"

-- The first evolution a species' row names, or nil.
function Debug.firstEvolution(data, species)
  local def = data and data.pokemon and data.pokemon[species]
  for _, row in ipairs(def and def.evolutions or {}) do
    if row.into then return row end
  end
  return nil
end

-- deps: Screens, Mon, Breeding, Core (the Hall of Fame's roster).
function Debug.rows(deps)
  local function lead(ctx)
    local save = ctx.game and ctx.game.save
    return save, save and save.party and save.party[1]
  end
  return {
    { label = "Evolve", value = "Party 1", action = function(ctx)
        local game = ctx.game
        local save, mon = lead(ctx)
        local row = mon and Debug.firstEvolution(game.data, mon.species)
        if not row then return ctx.say("The first Pokemon does not evolve") end
        ctx.touch()
        deps.Screens.push(game, "Gen2EvolutionAnim", { mon = mon, entry = row, index = 1, party = save.party,
          save = save, onDone = function() game.stack:pop() end })
      end },
    { label = "Hatch", value = "Party 1", action = function(ctx)
        local game = ctx.game
        local save, mon = lead(ctx)
        local world = game and game.world
        if not (mon and world and world.hatchEggs) then return ctx.say("No Pokemon to copy") end
        if #save.party >= 6 then return ctx.say("The party is full") end
        ctx.touch()
        local egg = deps.Mon.new(game.data, mon.species, 5)
        deps.Mon.stampOT(save, egg)
        egg.isEgg, egg.eggSteps = true, 0
        save.party[#save.party + 1] = egg
        world:hatchEggs()
      end },
    { label = "Hall of Fame", value = "Induct", action = function(ctx)
        local game = ctx.game
        local save = game and game.save
        if not (save and save.party and save.party[1]) then return ctx.say("No party") end
        ctx.touch()
        local entry = deps.Core.induct(save, save.party)
        deps.Screens.push(game, "Gen2HallOfFame", { save = save, mode = "induct", entry = entry,
          text = game.world and game.world.text, onDone = function() game.stack:pop() end })
      end },
    { label = "PC viewer", value = "Open", action = function(ctx)
        local game = ctx.game
        if not (game and game.save) then return end
        if deps.Core.teamCount(game.save) == 0 then return ctx.say("No team in the Hall of Fame yet") end
        deps.Screens.push(game, "Gen2HallOfFame", { save = game.save, mode = "view",
          onDone = function() game.stack:pop() end })
      end },
  }
end

-- Adds the Moments tab.  `api` is gleaming_debug's exports.
function Debug.register(api, deps)
  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function() return Debug.rows(deps) end,
  })
end

return Debug
