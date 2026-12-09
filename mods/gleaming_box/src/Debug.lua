-- Gleaming Box's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/dex-dexnav-box-plan.md, gleaming_box PR 4).  Only used
-- when that mod is installed: main.lua asks `mod.find("gleaming_debug")`
-- when the game is ready and hands its exports here.  Nothing here runs in
-- a game without it.
--
-- The rows sit on the Mods page, in the Boxes tab, under the mod's option
-- (PC BOXES; the debug menu lists it itself):
--
--   Sample boxes   box 1 nearly full (a shiny with an item, an Egg, two
--                  more holding items), box 2 full, box 3 with one Pokemon
--   Open boxes     the screen on Crystal's current box
--   Open on party  the screen with the cursor on the party
--   Colours        every box's colour back to green
local Debug = {}

Debug.ID = "gleaming_box"
Debug.TITLE = "Boxes"

-- Box 1's sample: what makes each cell or card show something.
Debug.SAMPLE = {
  { species = "GYARADOS", level = 30, shiny = true, item = "LEFTOVERS" },
  { species = "TOGEPI", level = 5, egg = true },
  { species = "PIKACHU", level = 15, item = "LIGHT_BALL" },
  { species = "SENTRET", level = 4 }, { species = "HOOTHOOT", level = 6 }, { species = "LEDYBA", level = 7 },
  { species = "SPINARAK", level = 8, item = "MIRACLEBERRY" }, { species = "MAREEP", level = 9 },
  { species = "BELLSPROUT", level = 10 }, { species = "GEODUDE", level = 11 }, { species = "ZUBAT", level = 12 },
  { species = "ONIX", level = 13 }, { species = "WOOPER", level = 14 }, { species = "EEVEE", level = 20 },
  { species = "SNUBBULL", level = 16 }, { species = "AMPHAROS", level = 34 }, { species = "SKARMORY", level = 40 },
}
-- Box 2 is full of these, one after another.
Debug.FILLER = { "RATTATA", "PIDGEY", "SPEAROW", "CATERPIE", "WEEDLE" }

-- One sample Pokemon from `row`, through the engine's Mon.
function Debug.make(Mon, data, save, row)
  local mon = Mon.new(data, row.species, row.level, { shiny = row.shiny })
  if save then Mon.stampOT(save, mon) end
  mon.hp = mon.maxHp
  if row.shiny then mon.shiny = true end
  if row.item then mon.item = row.item end
  if row.egg then
    mon.isEgg = true
    mon.eggSteps = 20
  end
  return mon
end

-- The three sample boxes: { [1] = ..., [2] = ..., [3] = ... }.
function Debug.sample(Mon, data, save, perBox)
  perBox = perBox or 20
  local boxes = { {}, {}, {} }
  for i, row in ipairs(Debug.SAMPLE) do boxes[1][i] = Debug.make(Mon, data, save, row) end
  for i = 1, perBox do
    boxes[2][i] = Debug.make(Mon, data, save, { species = Debug.FILLER[(i - 1) % #Debug.FILLER + 1], level = 5 + i })
  end
  boxes[3][1] = Debug.make(Mon, data, save, { species = "HERACROSS", level = 25 })
  return boxes
end

-- Adds the Boxes tab.  `api` is gleaming_debug's exports, `open(game,
-- opts)` the mod's, `clearColours()` empties the colours' save data.
function Debug.register(api, open, clearColours)
  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Sample boxes", value = "Three", action = function(ctx)
            local game = ctx.game
            ctx.touch()
            local Mon = require("src.battle.gen2.Mon")
            local sample = Debug.sample(Mon, game.data, game.save)
            game.save.boxes = game.save.boxes or {}
            for i, list in ipairs(sample) do game.save.boxes[i] = list end
            ctx.say("Boxes 1, 2 and 3 filled")
          end },
        { label = "Open boxes", value = "Open", action = function(ctx) open(ctx.game, {}) end },
        { label = "Open on party", value = "Open", action = function(ctx) open(ctx.game, { party = true }) end },
        { label = "Colours", value = "Reset", action = function(ctx)
            ctx.touch()
            clearColours()
            ctx.say("Every box green")
          end },
      }
    end,
  })
end

return Debug
