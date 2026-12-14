-- New Pokemon get a nature, and an Egg whose species another mod changes
-- keeps its own (docs/dev/natures-plan.md, pull request 1).
--
--   * Mon.randomDVs, the roll every Pokemon built with no DVs given goes
--     through (wild, gift, a wild Unown's reroll, the starter), gets a
--     nature at random on the table it answers.  A Pokemon built with DVs
--     given (a trainer's, the Battle Tower's, a scripted battle's, a
--     Day-Care Egg) has none: neutral, as in Crystal, until the player owns
--     it (src/Saves.lua).
--   * Gift.giveEgg (an Egg whose species another mod changes) builds a new
--     Egg from Crystal's four DVs only: the nature is carried over.
--
-- Both are put on when every mod has loaded (main.lua, `game.ready`),
-- outside the other mods' wraps: Gleaming IVs answers Mon.randomDVs without
-- calling the engine's, and rebuilds the Egg's table in Gift.giveEgg.
-- No public hook reaches either: they are wrapped (permission
-- engine_internals).
local Roll = {}

-- love.math.random when the game runs, math.random in a test.  Tests may set
-- Roll.random.
function Roll.random(a, b)
  if love and love.math and love.math.random then return love.math.random(a, b) end
  return math.random(a, b)
end

-- The nature a new Pokemon gets: up, down.  Pull request 4 (Synchronize)
-- decides here when the lead's applies.
-- `Natures` is src/Natures.lua.
function Roll.choose(Natures)
  return Natures.roll(Roll.random)
end

-- e: { Natures, Mon, Patch, Gift? }
function Roll.install(e)
  local Natures, Mon, Patch = e.Natures, e.Mon, e.Patch

  Patch.wrap(Mon, "randomDVs", "gleaming_natures.randomDVs", function(original, ...)
    local dvs = original(...)
    if type(dvs) == "table" and not Natures.has(dvs) then
      Natures.write(dvs, Roll.choose(Natures))
    end
    return dvs
  end)

  if e.Gift then
    Patch.wrap(e.Gift, "giveEgg", "gleaming_natures.egg", function(original, data, ctx, save, egg, ...)
      local out = original(data, ctx, save, egg, ...)
      local old = type(egg) == "table" and egg.dvs
      if out ~= egg and type(out) == "table" and type(out.dvs) == "table" and Natures.has(old) then
        Natures.write(out.dvs, Natures.read(old))
        Mon.refreshStats(out, data)
        out.hp = 0
      end
      return out
    end)
  end
end

return Roll
