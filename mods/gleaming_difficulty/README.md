# Gleaming Difficulty

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Hard and Ultra for the original Pokemon Crystal: trained bosses and a sharper trainer AI. The DIFFICULTY option picks NORMAL (the default, Crystal as it is), HARD or ULTRA.

**In progress.** The plan is [docs/dev/ai-scaling-difficulty-plan.md](../../docs/dev/ai-scaling-difficulty-plan.md) (gleaming_difficulty, 6 pull requests). For now: the option, trained bosses and the SHARP AI. Ordinary trainers, the bosses' own teams and Ultra's six Pokemon come next.

## What it changes

- **Bosses are trained.** The Johto and Kanto leaders, the Elite Four, the Champion, Red, your rival and Team Rocket's executives bring Pokemon with EVs, as a player's are trained: 510 in all, 252 a stat at most. Each Pokemon puts them where it is strong: the side it attacks with, then Speed if it is fast or HP if it is not.
- **HARD** grows with your badges: a third of the training for Falkner and Bugsy, two thirds for Whitney, all of it from Morty on.
- **ULTRA** gives all of it from the first boss.
- The bosses' Defense, Speed and Special DVs go up with their training (to 15 at the full share). Their Attack DV stays Crystal's, so every Pokemon keeps the gender Crystal gives it, and a trainer's Pokemon is never shiny.
- **On HARD and ULTRA every trainer plays with Gleaming AI's SHARP**, whatever TRAINER AI says.
- Your rival's first battle, in Cherrygrove, the Battle Tower and link battles stay as Crystal has them.
- Nothing is stored: each team is worked out when the battle starts, so a changed option counts from the next battle, with no restart.

## For other mods

    local difficulty = mod.find("gleaming_difficulty")
    if difficulty then
      local level = difficulty.exports.difficulty()  -- "normal", "hard" or "ultra"
      local share = difficulty.exports.share()       -- thirds of the full spread a boss gets now
      local how = difficulty.exports.Legal.how(data.pokemon, "MACHAMP", 46, "ROCK_SLIDE")  -- nil: no rule gives it
    end

A trained Pokemon carries `gleamingDifficulty`. The mod wraps `trainer.party` at priority 10, further out than Gleaming Scaling, so a raised team is trained at its new level.

## Testing it by hand

`tools/boss_report.sh` builds every boss team on each DIFFICULTY on your own ROM and checks their EVs and moves; `tools/ai_report.sh --difficulty hard --mods "gleaming_ai gleaming_evs gleaming_difficulty"` plays them.

## Installing

From gen1recomp's mod manager, or download `gleaming_difficulty-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder, with Gleaming AI and Gleaming EVs. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- Needs Gleaming AI and Gleaming EVs.
- Beside Gleaming Scaling, bosses are trained at their raised level. Beside Gleaming Split, the side a Pokemon trains follows its moves' own categories.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
