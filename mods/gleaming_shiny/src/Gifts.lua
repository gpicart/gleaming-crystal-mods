-- SHINY ODDS on the Pokemon Crystal gives the player (docs/dev/options-plan.md,
-- gleaming_shiny, PR 2): gifts, gift Eggs and the Day-Care's Eggs.
--
--   * A gift (`givepoke`: the starter, Eevee, Dratini, Tyrogue...) takes the
--     roll once it is built.  World:givePoke is wrapped because the public
--     `pokemon.before_give` comes before the Pokemon exists and hands over no
--     DVs.  A gift that carries another trainer's name (Kenya the Spearow,
--     Shuckie) is that trainer's Pokemon, like a trade's, and is left alone.
--   * A gift Egg (`giveegg`: the Togepi Egg) takes it as it goes into the
--     party; World:giveEgg is wrapped for the same reason.  The Odd Egg is
--     built by its own special and keeps its own odds.
--   * A Day-Care Egg takes it on `breeding.egg_created`, when Crystal decides
--     the Egg's DVs (the pair becomes compatible); collecting it only moves
--     that record into the party, and it hatches with the same DVs.
--
-- An Egg's DVs are what it hatches with, so a shiny Egg hatches shiny.
local Gifts = {}

-- `apply(mon)` is the mod's rule (Odds.apply with the row's value); answers
-- true when it made the Pokemon shiny.
function Gifts.install(Patch, World, events, apply)
  Patch.wrap(World, "givePoke", "gleaming_shiny.gift", function(original, self, speciesIndex, level, item, opts)
    local mon, named = original(self, speciesIndex, level, item, opts)
    if type(mon) == "table" and not (opts and opts.otName) and not mon.isEgg then apply(mon) end
    return mon, named
  end)

  Patch.wrap(World, "giveEgg", "gleaming_shiny.egg", function(original, self, speciesIndex, level)
    local save = self and self.game and self.game.save
    local before = save and save.party and #save.party or 0
    local given = original(self, speciesIndex, level)
    local party = save and save.party
    if given and party and #party > before then
      local egg = party[#party]
      if type(egg) == "table" and egg.isEgg then apply(egg) end
    end
    return given
  end)

  events:on("breeding.egg_created", function(payload)
    local egg = type(payload) == "table" and payload.egg
    if type(egg) == "table" then apply(egg) end
  end)
end

return Gifts
