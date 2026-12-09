-- Gleaming Party's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/ui-plan.md, gleaming_party PR 5).  Only used when that mod
-- is installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready and hands its exports here.  Nothing here runs in a game without it.
--
-- The rows sit on the Mods page, in the Party tab, under the mod's two
-- options (PARTY MENU and SUMMARY; the debug menu lists those itself).
-- Each opens a real screen over the menu, so every look can be checked
-- without hunting for the case in the game:
--
--   Sample party   six Pokemon that show every row: a shiny, a poisoned one
--                  with Pokerus and an item, a fainted one, a sleeping one,
--                  one with four moves, an Egg
--   Party menu     the party list, as START > POKEMON opens it
--   Summary        the first Pokemon's summary
--   Learn a move   the first Pokemon learns a move it does not know (with
--                  four moves, the forget list)
--   Move Deleter   the Move Deleter's list for the first Pokemon (B or A
--                  leaves; A deletes nothing here)
--   PP pick        an Ether's list for the first Pokemon (nothing restored)
local Debug = {}

Debug.ID = "gleaming_party"
Debug.TITLE = "Party"

-- The sample party: species, level, and what makes each row show something.
Debug.SAMPLE = {
  { species = "QUILAVA", level = 18, item = "LEFTOVERS",
    moves = { "TACKLE", "LEER", "SMOKESCREEN", "QUICK_ATTACK" } },
  { species = "PIKACHU", level = 15, status = "psn", pokerus = 0x13, hpFraction = 0.3 },
  { species = "GYARADOS", level = 30, shiny = true },
  { species = "EEVEE", level = 20, status = "slp" },
  { species = "RATTATA", level = 5, hp = 0 },
  { species = "TOGEPI", level = 5, egg = true },
}
-- Moves offered to "Learn a move", the first one not known is taught.
Debug.LEARNABLE = { "FLAMETHROWER", "SURF", "THUNDERBOLT", "PSYCHIC_M", "ICE_BEAM" }

-- The first move of Debug.LEARNABLE that `mon` does not know and the data
-- has, or nil.
function Debug.newMove(mon, moves)
  local known = {}
  for _, m in ipairs(mon and mon.moves or {}) do known[m.id] = true end
  for _, id in ipairs(Debug.LEARNABLE) do
    if not known[id] and (moves == nil or moves[id]) then return id end
  end
  return nil
end

-- One sample Pokemon from `row`, through the engine's Mon.
function Debug.make(Mon, data, save, row)
  local mon = Mon.new(data, row.species, row.level, { shiny = row.shiny })
  if save then Mon.stampOT(save, mon) end
  mon.hp = mon.maxHp
  if row.shiny then mon.shiny = true end
  if row.item then mon.item = row.item end
  if row.status then mon.status = row.status end
  if row.pokerus then mon.pokerus = row.pokerus end
  if row.hpFraction then mon.hp = math.max(1, math.floor(mon.maxHp * row.hpFraction)) end
  if row.hp then mon.hp = row.hp end
  if row.moves then
    mon.moves = {}
    for i, id in ipairs(row.moves) do
      local def = data.moves and data.moves[id]
      mon.moves[i] = { id = id, pp = def and def.pp or 10, maxPp = def and def.pp or 10 }
    end
  end
  if row.egg then
    mon.isEgg = true
    mon.eggSteps = 20
  end
  return mon
end

-- Adds the Party tab.  `api` is gleaming_debug's exports.
function Debug.register(api)
  local function lead(ctx)
    local party = ctx.game and ctx.game.save and ctx.game.save.party or {}
    for _, mon in ipairs(party) do
      if not mon.isEgg then return mon, party end
    end
    return nil, party
  end
  local function screens() return require("src.ui.Screens") end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Sample party", value = "Six", action = function(ctx)
            local game = ctx.game
            ctx.touch()
            local Mon = require("src.battle.gen2.Mon")
            local party = {}
            for i, row in ipairs(Debug.SAMPLE) do party[i] = Debug.make(Mon, game.data, game.save, row) end
            game.save.party = party
            ctx.say("Six Pokemon in the party")
          end },
        { label = "Party menu", value = "Open", action = function(ctx)
            local game = ctx.game
            screens().push(game, "Gen2PartyMenu", {
              onCancel = function() game.stack:pop() end,
              onChoose = function() game.stack:pop() end,
            })
          end },
        { label = "Summary", value = "Open", action = function(ctx)
            local game = ctx.game
            local _, party = lead(ctx)
            if #party == 0 then return ctx.say("No Pokemon") end
            screens().push(game, "Gen2SummaryMenu", { party = party, index = 1,
              onClose = function() game.stack:pop() end })
          end },
        { label = "Learn a move", value = "Lead", action = function(ctx)
            local game = ctx.game
            local mon = lead(ctx)
            if not mon then return ctx.say("No Pokemon") end
            local id = Debug.newMove(mon, game.data and game.data.moves)
            if not id then return ctx.say("Knows them all") end
            ctx.touch()
            game:learnMoveOn(mon, id, function(learned) ctx.say(learned and "Learned" or "Not learned") end)
          end },
        { label = "Move Deleter", value = "Lead", action = function(ctx)
            local mon = lead(ctx)
            if not mon then return ctx.say("No Pokemon") end
            ctx.game.world:chooseMoveToDelete(mon, function(i) ctx.say(i and ("Row " .. i) or "Cancelled") end)
          end },
        { label = "PP pick", value = "Lead", action = function(ctx)
            local game = ctx.game
            local mon = lead(ctx)
            if not mon then return ctx.say("No Pokemon") end
            screens().push(game, "Gen2MoveDeleter", { mon = mon, moves = game.data and game.data.moves,
              onChoose = function(i) game.stack:pop() ctx.say("Row " .. i) end,
              onCancel = function() game.stack:pop() end })
          end },
      }
    end,
  })
end

return Debug
