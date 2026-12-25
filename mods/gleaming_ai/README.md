# Gleaming AI

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

A trainer AI for the original Pokemon Gold, Silver and Crystal that plays better, from Gleaming Crystal.

IMPROVED, for every trainer: no turn wasted on a move that cannot work as the battle stands, a knock-out taken when it is there, no healing, switching or sacrifice moves when the battle does not call for them, and after a faint the Pokemon that suits the battle comes in, not just the next one. SHARP weighs every choice by how it changes the battle, also when you set up, switch or heal, and picks the Pokemon it sends in the same way. On SHARP a Pokemon close to falling only spends its turn on a move that stops your next hit, and a field move like Spikes waits for a battle long enough to pay. The AI reads the damage its moves and the moves you have shown would do, what your Pokemon's types suggest it carries, the HP, status and stat changes of both Pokemon, who moves first, the Pokemon each side has left, and what happened earlier in the battle. It never reads the move you chose this turn. With Gleaming Abilities installed it also reads abilities: its own Pokemon's always, yours on SHARP from the start and on IMPROVED once your Pokemon's ability has shown itself in the battle. It counts the moves an ability stops or absorbs, Intimidate as a Pokemon comes in, the weather as Cloud Nine leaves it, and Shadow Tag, Arena Trap and Magnet Pull. What Crystal's AI does, and what each step changes, is measured in [docs/dev/ai-baseline.md](../../docs/dev/ai-baseline.md); the plan is [docs/dev/ai-scaling-difficulty-plan.md](../../docs/dev/ai-scaling-difficulty-plan.md).

Part of the [Hard Mode Pack](../gleaming_pack_challenge/README.md).

## The option

TRAINER AI, in the mod's options:

- **CRYSTAL** (**ORIGINAL** on Gold and Silver): the game's own AI.
- **IMPROVED** (default): Crystal's AI without its plain mistakes, for every trainer.
- **SHARP**: IMPROVED, and trainers that weigh every choice by how it changes the battle: a harder fight, for every trainer.

Items from the trainer's bag: CRYSTAL keeps Crystal's rule, where only the trainer's highest-level Pokemon uses one, a potion at half HP or less. IMPROVED and SHARP heal only in danger: at half HP or less, and the moves you have shown (on SHARP also the ones your Pokemon's types suggest) take what is left in two hits or fewer; and a potion is kept in the bag when a move you have already used would knock the Pokemon out through the HP it gives back: the trainer attacks instead. On SHARP the trainer's last Pokemon standing may heal too. A Full Heal, and a Full Restore that cures a status, keep Crystal's rule. Gleaming Difficulty gives the bosses their bags on HARD and ULTRA ([plan](../../docs/dev/boss-bags-plan.md), [heals in danger](../../docs/dev/ai-gaps-plan.md)).

Stat drops: on IMPROVED and SHARP a trainer lowers your Pokemon's stat (Flash, Kinesis, Sand-Attack, Growl and the like) down to -2 and no further while one of its attacks does damage, even a resisted one; Crystal's AI could use them to -6.

Switching: CRYSTAL keeps Crystal's switch, a roll by the trainer class when your Pokemon has the better types. IMPROVED adds a switch when nothing the Pokemon knows can work, or all it has left are stat drops already at -2 (a Kadabra with only Teleport and Flash), and holds a switch back when it has a knock-out in hand, has built up its stats or just came in. On SHARP the trainer also switches out when a move you have shown would knock its Pokemon out first, and when none of its attacks does more than a quarter, and Crystal's type switch is no longer a roll. Every switch on SHARP needs a Pokemon on the bench that takes your hits well ([plan](../../docs/dev/ai-gaps-plan.md)).

Wild Pokemon, the Battle Tower and link battles keep the game's own AI, with two exceptions that fight like a boss and never use Explosion, Self-Destruct, Roar, Whirlwind or Teleport while they have another move (those would take the catch away or end the battle):

- the day's alpha of Gleaming Daily, on IMPROVED and SHARP;
- on SHARP (and so on Gleaming Difficulty's HARD and ULTRA), the one-off Pokemon a place's script puts in front of you: Lugia, Ho-Oh, Suicune, the red Gyarados, Sudowoodo, Snorlax and Celebi. Met in the grass or on the water, the same species keep the game's AI.

They never switch or use items.

## Gold and Silver

The mod works on Pokemon Gold and Silver as on Crystal: gen1recomp plays the three games with the same Gen 2 battle code and the same trainer AI, and the trainers' teams are read from the ROM being played. Measured with the simulator on Gold, IMPROVED takes about 98 knock-outs of 100 where the game's own AI takes 75. Gleaming Split and Gleaming Abilities are read there when they are installed, as on Crystal.

## For other mods

    local ai = mod.find("gleaming_ai")
    if ai then
      local level = ai.exports.level(battle)   -- "crystal", "improved" or "sharp"
      local kind = ai.exports.wildKind(battle) -- "alpha", "static" or nil
      ai.exports.request(function(battle)      -- raise the level for some battles
        return "sharp"                         -- or nil to leave it
      end)
    end

The highest level asked for wins; a request never lowers the player's choice.

`ai.exports.log()` lists the last trainer battle's decisions (the turn, the trainer's Pokemon, what it did and which rules decided it), and `ai.exports.stats` the layers' counters since the game started. With Gleaming Debug installed the same appear on its Mods page, in the AI card, with a quick battle against any boss.

## Installing

From gen1recomp's mod manager, or download `gleaming_ai-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Gold, Silver and Crystal, gen1recomp v0.4.7 or newer.
- Gleaming Split, Gleaming Moveset, Gleaming Abilities and Gleaming Debug are optional. With Gleaming Split the AI reads each move's own category; Gleaming Moveset's moves are read like Crystal's; with Gleaming Abilities (ABILITIES on) it reads abilities, and that mod's own small layer on Crystal's AI steps aside at IMPROVED and SHARP.
- Changes one engine function no hook reaches (the Pokemon a trainer sends in after a faint), so it asks for the `engine_internals` permission.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
