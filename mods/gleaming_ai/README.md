# Gleaming AI

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

A trainer AI for the original Pokemon Crystal that plays better, from Gleaming Crystal.

**In progress.** The plan is [docs/dev/ai-scaling-difficulty-plan.md](../../docs/dev/ai-scaling-difficulty-plan.md). IMPROVED, for every trainer: no turn wasted on a move that cannot work as the battle stands, a knock-out taken when it is there, and no healing, switching or sacrifice moves when the battle does not call for them. SHARP weighs every choice by how it changes the battle, also when you set up or switch. The AI reads the damage its moves and the moves you have shown would do, what your Pokemon's types suggest it carries, the HP, status and stat changes of both Pokemon, who moves first, the Pokemon each side has left, and what happened earlier in the battle. It never reads the move you chose this turn. What Crystal's AI does, and what each step changes, is measured in [docs/dev/ai-baseline.md](../../docs/dev/ai-baseline.md).

## The option

TRAINER AI, in the mod's options:

- **CRYSTAL**: the game's own AI.
- **IMPROVED** (default): Crystal's AI without its plain mistakes, for every trainer.
- **SHARP**: IMPROVED, and trainers that weigh every choice by how it changes the battle: a harder fight, for every trainer.

Wild Pokemon, the Battle Tower and link battles always keep Crystal's AI.

## For other mods

    local ai = mod.find("gleaming_ai")
    if ai then
      local level = ai.exports.level(battle)   -- "crystal", "improved" or "sharp"
      ai.exports.request(function(battle)      -- raise the level for some battles
        return "sharp"                         -- or nil to leave it
      end)
    end

The highest level asked for wins; a request never lowers the player's choice.

## Installing

From gen1recomp's mod manager, or download `gleaming_ai-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Gleaming Split, Gleaming Moveset and Gleaming Debug are optional.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
