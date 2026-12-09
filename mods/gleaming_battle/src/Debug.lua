-- Gleaming Battle's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/ui-plan.md, gleaming_battle PR 4).  Only used when that mod
-- is installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready and hands its exports here.  Nothing here runs in a game without it.
--
-- The rows sit on the Mods page, in the Battle HUD tab, under the mod's
-- option (BATTLE HUD; the debug menu lists it itself).  Each starts a test
-- battle as the debug menu's Battle page does (no black out, the world put
-- back after it):
--
--   Wild battle     a shiny Sentret at the lead's level: the cards, the move
--                   box, the buttons, INFO on START
--   Level-up        the lead one point short of its next level against a
--                   level 2 Sentret: one hit, then the level-up card
--   Trainer battle  Falkner: a trainer's balls on the cards
local Debug = {}

Debug.ID = "gleaming_battle"
Debug.TITLE = "Battle HUD"

-- The party's first Pokemon that is not an Egg, or nil.
function Debug.lead(party)
  for _, mon in ipairs(party or {}) do
    if not mon.isEgg and (mon.hp or 0) > 0 then return mon end
  end
  return nil
end

-- `mon` one experience point short of its next level (nothing at 100).
-- Answers whether it changed.
function Debug.almostLevel(Mon, data, mon)
  local def = data and data.pokemon and data.pokemon[mon.species]
  if not def or (mon.level or 100) >= 100 then return false end
  local growth = Mon.growthFor(data, def.growthRate)
  mon.experience = Mon.experienceForLevel(growth, mon.level + 1) - 1
  return true
end

-- Adds the Battle HUD tab.  `api` is gleaming_debug's exports.
function Debug.register(api)
  local function fight(ctx, spec)
    local okB, why = api.battle(spec)
    if not okB then ctx.say(tostring(why or "No battle")) end
  end
  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Wild battle", value = "Fight", action = function(ctx)
            local mon = Debug.lead(ctx.game.save.party)
            if not mon then return ctx.say("No Pokemon") end
            fight(ctx, { wild = { species = "SENTRET", level = mon.level, shiny = true } })
          end },
        { label = "Level-up", value = "Fight", action = function(ctx)
            local game = ctx.game
            local mon = Debug.lead(game.save.party)
            if not mon then return ctx.say("No Pokemon") end
            if not Debug.almostLevel(require("src.battle.gen2.Mon"), game.data, mon) then
              return ctx.say("Already 100")
            end
            ctx.touch()
            fight(ctx, { wild = { species = "SENTRET", level = 2 } })
          end },
        { label = "Trainer battle", value = "Falkner", action = function(ctx)
            fight(ctx, { trainer = { class = "FALKNER", member = 1 } })
          end },
      }
    end,
  })
end

return Debug
