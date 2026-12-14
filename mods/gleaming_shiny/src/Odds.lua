-- SHINY ODDS: the extra roll and the shiny it makes
-- (docs/dev/options-plan.md, gleaming_shiny).
--
-- In Gen 2 a shiny IS its DVs: Defense, Speed and Special 10 and Attack one
-- of 2, 3, 6, 7, 10, 11, 14 or 15 (Mon.vanillaShiny).  So a shiny made by
-- this mod is given those DVs, once, when the Pokemon is created; it then
-- stays shiny in a trade, on a link and for every other mod, and the
-- engine's `shiny.roll` hook (read on every draw) is left alone.
local Mon = require("src.battle.gen2.Mon")
local Unown = require("src.core.gen2.Unown")

local Odds = {}

-- The row's values: the denominator of the extra roll.  CRYSTAL (0) adds
-- nothing; ALWAYS is 1 in 1.
Odds.CRYSTAL = 0
Odds.ALWAYS = 1
Odds.DEFAULT = 512
Odds.CHOICES = {
  { "CRYSTAL", Odds.CRYSTAL },
  { "1/4096", 4096 }, { "1/2048", 2048 }, { "1/1024", 1024 }, { "1/512", 512 },
  { "1/256", 256 }, { "1/128", 128 }, { "1/64", 64 }, { "1/32", 32 },
  { "1/16", 16 }, { "1/8", 8 }, { "1/4", 4 }, { "1/2", 2 },
  { "ALWAYS", Odds.ALWAYS },
}

-- The row's values with the game's own odds named for the game played:
-- CRYSTAL on Crystal, ORIGINAL on Gold and Silver (gen1recomp's GameVersion
-- id); the value stays 0.
function Odds.choices(version)
  local out = {}
  for i, choice in ipairs(Odds.CHOICES) do out[i] = { choice[1], choice[2] } end
  if version == "gold" or version == "silver" then out[1][1] = "ORIGINAL" end
  return out
end

-- The eight Attack DVs Crystal's shiny check accepts, and the three others.
Odds.SHINY_ATTACK = { 2, 3, 6, 7, 10, 11, 14, 15 }
Odds.SHINY_DV = 10

-- `random(n)` answers 1..n (love.math.random / math.random with one
-- argument).
function Odds.roll(denominator, random)
  denominator = tonumber(denominator) or Odds.CRYSTAL
  if denominator < 1 then return false end
  if denominator == 1 then return true end
  return random(denominator) == 1
end

-- The Attack DVs a shiny of this species may take.  Unown's letter is read
-- from its DVs, and a shiny's DVs give only I (Attack 2, 3, 10, 11) or V
-- (6, 7, 14, 15): only the letters the player has unlocked are kept, as
-- Crystal never shows a letter still locked.  `unlocked(letter)` nil keeps
-- all.
function Odds.attackChoices(species, unlocked)
  if species ~= Unown.SPECIES or not unlocked then return Odds.SHINY_ATTACK end
  local out = {}
  for _, attack in ipairs(Odds.SHINY_ATTACK) do
    local letter = Unown.letterFromDVs({ attack = attack, defense = Odds.SHINY_DV,
      speed = Odds.SHINY_DV, special = Odds.SHINY_DV })
    if unlocked(letter) then out[#out + 1] = attack end
  end
  return out
end

-- Gives `mon` Crystal's shiny DVs, in place (a roamer's slot holds the same
-- table), and works its stats, gender and Unown letter out again.  A
-- Pokemon at full health stays at full health; an Egg keeps its zero HP.  Answers false when the
-- species can take no shiny DVs (an Unown with neither I nor V unlocked).
--
-- With Gleaming IVs (`ivs`, its exports) a Pokemon on IVs keeps its IVs,
-- gender and letter: the mod's shiny mark is set (ivs.setShiny) instead,
-- and any Unown letter can be shiny.
function Odds.makeShiny(mon, data, random, unlocked, ivs)
  if type(mon) ~= "table" then return false end
  if Odds.onIvs(mon, ivs) then
    local full = not mon.isEgg and (mon.hp == nil or mon.maxHp == nil or mon.hp >= mon.maxHp)
    ivs.setShiny(mon, true, data)
    if data then Mon.refreshStats(mon, data) end
    if full then mon.hp = mon.maxHp end
    return mon.shiny == true
  end
  local choices = Odds.attackChoices(mon.species, unlocked)
  if #choices == 0 then return false end
  local full = not mon.isEgg and (mon.hp == nil or mon.maxHp == nil or mon.hp >= mon.maxHp)
  local dvs = mon.dvs or {}
  mon.dvs = dvs
  dvs.attack = choices[random(#choices)]
  dvs.defense, dvs.speed, dvs.special = Odds.SHINY_DV, Odds.SHINY_DV, Odds.SHINY_DV
  dvs.hp = Mon.hpDV(dvs)
  mon.shiny = true
  Mon.refreshStats(mon, data)
  if full then mon.hp = mon.maxHp end
  return true
end

-- The whole rule for a Pokemon being created for the player: nothing if it
-- is shiny already (Crystal's own roll said yes), else the extra roll, and
-- on a yes the shiny DVs.  Answers true when it made the Pokemon shiny.
--   ctx.denominator  the row's value
--   ctx.data         the game's data (species records)
--   ctx.random       random(n) -> 1..n
--   ctx.unlocked     letter -> bool, for Unown (nil: every letter)
--   ctx.ivs          Gleaming IVs' exports, when it is installed
function Odds.apply(mon, ctx)
  if type(mon) ~= "table" or type(ctx) ~= "table" then return false end
  if mon.shiny then return false end
  if Odds.onIvs(mon, ctx.ivs) then
    if ctx.ivs.isShiny(mon, ctx.data) then return false end
  elseif Mon.vanillaShiny(mon.dvs) then
    return false
  end
  if not Odds.roll(ctx.denominator, ctx.random) then return false end
  return Odds.makeShiny(mon, ctx.data, ctx.random, ctx.unlocked, ctx.ivs)
end

-- Whether a Pokemon is on Gleaming IVs (whose shiny is a mark, not DVs).
function Odds.onIvs(mon, ivs)
  return type(ivs) == "table" and type(ivs.isIvs) == "function" and type(ivs.setShiny) == "function"
    and type(mon) == "table" and ivs.isIvs(mon.dvs) == true
end

-- The chance that a new Pokemon is shiny, Crystal's 1 in 8192 and the extra
-- roll together (for the docs and the debug rows).
function Odds.chance(denominator)
  local crystal = 1 / 8192
  denominator = tonumber(denominator) or Odds.CRYSTAL
  if denominator < 1 then return crystal end
  return crystal + (1 - crystal) / denominator
end

return Odds
