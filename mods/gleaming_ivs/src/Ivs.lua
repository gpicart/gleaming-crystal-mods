-- Modern individual values: the numbers, where they are kept, and the rules,
-- no engine in sight.
--
-- Six IVs, 0 to 31: { hp, attack, defense, speed, specialAttack,
-- specialDefense }.
--
-- They live INSIDE the Pokemon's own `dvs` table (docs/dev/ivs-plan.md, "How
-- it is stored").  The save reader clamps every value of that table to 0-15
-- but keeps every key, and every routine of the engine that matters is
-- handed that table and not the Pokemon, so the IVs are cut into nibbles:
--
--   attack, defense,    Crystal's own four keys: the top four bits of the
--   speed, special      Attack, Defense, Speed and Special Attack IVs.  The
--                       table stays a legal set of Crystal DVs worth the
--                       same stats (a point lower at most).
--   hp                  Crystal's HP DV of those four, as Mon.new writes it.
--   ivLow               the low bit of those four IVs (Attack 8, Defense 4,
--                       Speed 2, Special Attack 1, the HP DV's order).
--   ivHp, ivSpD         the top four bits of the HP and Special Defense IVs.
--   ivLow2              their low bits (HP 2, Special Defense 1).
--   ivMark              1: "this table is IVs".
--   ivShiny             the shiny mark: 1 shiny, 0 not.  Missing on a table
--                       converted before the marks existed (it gets them
--                       the next time the mod sees the Pokemon).
--   ivGender            the kept gender: 1 male, 2 female, 3 unknown;
--                       missing until it is decided.
--   ivLetter, ivLetter2 Unown's kept letter: (letter - 1) % 16, and
--                       (letter - 1) // 16 + 1; missing for any other
--                       species.
--
-- A table WITHOUT ivMark is Crystal's DVs and is read with Crystal's rules:
-- an enemy trainer's, a Battle Tower or a link opponent's Pokemon keeps what
-- Crystal gives it.  Nothing outside this file reads the mod's keys.
local Ivs = {}

Ivs.MAX = 31
Ivs.ORDER = { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }

-- The mod's own keys in a `dvs` table.  Every value is a whole number from
-- 0 to 15, so the save's clamp leaves it as it is.
Ivs.KEY = {
  mark = "ivMark",
  low = "ivLow",
  hp = "ivHp",
  spd = "ivSpD",
  low2 = "ivLow2",
  shiny = "ivShiny",
  gender = "ivGender",
  letter = "ivLetter",
  letter2 = "ivLetter2",
}
Ivs.MARK = 1

-- Crystal's four keys, in the HP DV's bit order (Attack 8 ... Special 1),
-- with the IV each one holds the top bits of.
local CRYSTAL = {
  { dv = "attack", iv = "attack", bit = 8 },
  { dv = "defense", iv = "defense", bit = 4 },
  { dv = "speed", iv = "speed", bit = 2 },
  { dv = "special", iv = "specialAttack", bit = 1 },
}
Ivs.CRYSTAL_KEYS = { "attack", "defense", "speed", "special" }

local function int(v)
  v = tonumber(v) or 0
  if v ~= v then return 0 end  -- NaN
  return math.floor(v)
end

local function clampIv(v) return math.max(0, math.min(Ivs.MAX, int(v))) end
local function nibble(v) return math.max(0, math.min(15, int(v))) end
local function bitOf(value, bit) return math.floor(int(value) / bit) % 2 end

-- Crystal's HP DV: the low bit of each of the four others (Mon.hpDV).
function Ivs.crystalHpDv(dvs)
  return (int(dvs.attack) % 2) * 8 + (int(dvs.defense) % 2) * 4
    + (int(dvs.speed) % 2) * 2 + (int(dvs.special) % 2)
end

-- True for a table of IVs, false for Crystal's DVs and anything else.
function Ivs.isIvs(dvs)
  return type(dvs) == "table" and dvs[Ivs.KEY.mark] == Ivs.MARK
end

-- Six IVs, cut to 0-31; a missing one is 0.  A new table.
function Ivs.copy(ivs)
  local out = {}
  for _, key in ipairs(Ivs.ORDER) do out[key] = clampIv(ivs and ivs[key]) end
  return out
end

function Ivs.zero() return Ivs.copy(nil) end

function Ivs.perfect()
  local out = {}
  for _, key in ipairs(Ivs.ORDER) do out[key] = Ivs.MAX end
  return out
end

-- The six IVs a marked table holds, as a new table.  Nil for a table that
-- is not IVs.
function Ivs.unpack(dvs)
  if not Ivs.isIvs(dvs) then return nil end
  local K = Ivs.KEY
  local low, low2 = nibble(dvs[K.low]), nibble(dvs[K.low2])
  local out = {}
  for _, c in ipairs(CRYSTAL) do
    out[c.iv] = nibble(dvs[c.dv]) * 2 + bitOf(low, c.bit)
  end
  out.hp = nibble(dvs[K.hp]) * 2 + bitOf(low2, 2)
  out.specialDefense = nibble(dvs[K.spd]) * 2 + bitOf(low2, 1)
  return out
end

-- Writes six IVs into a `dvs` table, Crystal's four keys and the mod's.
-- Any other key in it (the marks pull request 2 adds) is kept.  Returns the
-- table.
function Ivs.pack(ivs, into)
  ivs = Ivs.copy(ivs)
  into = type(into) == "table" and into or {}
  local K = Ivs.KEY
  local low = 0
  for _, c in ipairs(CRYSTAL) do
    into[c.dv] = math.floor(ivs[c.iv] / 2)
    low = low + (ivs[c.iv] % 2) * c.bit
  end
  into[K.low] = low
  into[K.hp] = math.floor(ivs.hp / 2)
  into[K.spd] = math.floor(ivs.specialDefense / 2)
  into[K.low2] = (ivs.hp % 2) * 2 + ivs.specialDefense % 2
  into.hp = Ivs.crystalHpDv(into)
  into[K.mark] = Ivs.MARK
  return into
end

-- Crystal's DVs as IVs: each DV x 2 + 1, the HP DV for HP, the Special DV
-- for both special stats.  A DV of 15 is 31 and no stat goes down (Crystal's
-- term is the DV x 2).  The Crystal keys of the packed table are the DVs
-- themselves (the top bits of DV x 2 + 1), so the shiny, gender and Unown
-- letter Crystal reads from them do not move.
function Ivs.fromDvs(dvs)
  dvs = type(dvs) == "table" and dvs or {}
  local function iv(dv) return nibble(dv) * 2 + 1 end
  local special = dvs.special
  if special == nil then special = dvs.specialAttack or dvs.specialDefense end
  return {
    hp = iv(Ivs.crystalHpDv({ attack = dvs.attack, defense = dvs.defense,
      speed = dvs.speed, special = special })),
    attack = iv(dvs.attack), defense = iv(dvs.defense), speed = iv(dvs.speed),
    specialAttack = iv(special), specialDefense = iv(special),
  }
end

-- A new marked table: the IVs of `dvs` (converted from Crystal's when it is
-- not marked), with every other key of `dvs` carried over.
function Ivs.converted(dvs)
  local ivs = Ivs.isIvs(dvs) and Ivs.unpack(dvs) or Ivs.fromDvs(dvs)
  local out = {}
  if type(dvs) == "table" then
    for k, v in pairs(dvs) do out[k] = v end
  end
  return Ivs.pack(ivs, out)
end

-- The modern stat: floor((base x 2 + IV + EV term) x level / 100) + 5, and
-- for HP + level + 10.  `terms` are the six stat-experience or EV terms as
-- the engine's own formula worked them out (src/Stats.lua).
function Ivs.stats(baseStats, ivs, level, terms)
  baseStats = baseStats or {}
  local function value(key)
    return math.floor((((baseStats[key] or 1) * 2 + ivs[key] + terms[key]) * level) / 100)
  end
  local out = {}
  for _, key in ipairs(Ivs.ORDER) do out[key] = value(key) + 5 end
  out.hp = value("hp") + level + 10
  return out
end

-- ---------------------------------------------------------- the marks
--
-- The shiny, the gender and Unown's letter are kept on the table, apart
-- from the IVs (docs/dev/ivs-plan.md, pull request 2).

local GENDER_CODE = { male = 1, female = 2, unknown = 3 }
local GENDER_NAME = { "male", "female", "unknown" }
Ivs.SHINY_ODDS = 8192        -- Crystal's 1 in 8192
Ivs.NUM_LETTERS = 26

-- True for a table on IVs that carries its marks.
function Ivs.hasMarks(dvs)
  return Ivs.isIvs(dvs) and dvs[Ivs.KEY.shiny] ~= nil
end

-- true / false, or nil for a table without the mark.
function Ivs.shinyMark(dvs)
  if not Ivs.isIvs(dvs) or dvs[Ivs.KEY.shiny] == nil then return nil end
  return dvs[Ivs.KEY.shiny] == 1
end

function Ivs.setShinyMark(dvs, yes)
  dvs[Ivs.KEY.shiny] = yes and 1 or 0
  return yes and true or false
end

-- "male", "female", "unknown", or nil while it is not decided.
function Ivs.genderMark(dvs)
  if not Ivs.isIvs(dvs) then return nil end
  return GENDER_NAME[dvs[Ivs.KEY.gender]]
end

-- Writes a gender; anything that is not one of the three clears it.
function Ivs.setGenderMark(dvs, gender)
  dvs[Ivs.KEY.gender] = GENDER_CODE[gender]
  return GENDER_CODE[gender] and gender or nil
end

-- Unown's letter, 1 (A) to 26 (Z), or nil.
function Ivs.letterMark(dvs)
  if not Ivs.isIvs(dvs) then return nil end
  local hi, lo = dvs[Ivs.KEY.letter2], dvs[Ivs.KEY.letter]
  if type(hi) ~= "number" or type(lo) ~= "number" or hi < 1 then return nil end
  local letter = (hi - 1) * 16 + lo + 1
  if letter < 1 or letter > Ivs.NUM_LETTERS then return nil end
  return letter
end

-- Writes a letter 1-26; anything else clears it.
function Ivs.setLetterMark(dvs, letter)
  letter = tonumber(letter)
  if not letter or letter % 1 ~= 0 or letter < 1 or letter > Ivs.NUM_LETTERS then
    dvs[Ivs.KEY.letter], dvs[Ivs.KEY.letter2] = nil, nil
    return nil
  end
  dvs[Ivs.KEY.letter] = (letter - 1) % 16
  dvs[Ivs.KEY.letter2] = math.floor((letter - 1) / 16) + 1
  return letter
end

-- The mod's marks of one table onto another (the IVs are not touched).
function Ivs.copyMarks(from, into)
  for _, key in ipairs({ Ivs.KEY.shiny, Ivs.KEY.gender, Ivs.KEY.letter, Ivs.KEY.letter2 }) do
    into[key] = from[key]
  end
  return into
end

-- The gender a species' ratio (BaseData's genderRatio byte) allows for a
-- wanted one: a genderless species is "unknown", an all-male or all-female
-- one is that, and a mixed one takes "male" or "female" as asked.  Nil when
-- the ratio leaves the choice open and `wanted` is not one of the two.
function Ivs.genderFor(ratio, wanted)
  if ratio == nil or ratio == 0xff then return "unknown" end
  if ratio == 0 then return "male" end
  if ratio == 0xfe then return "female" end
  if wanted == "male" or wanted == "female" then return wanted end
  return nil
end

-- A gender rolled from the ratio alone: female when a byte 0-255 is at most
-- the ratio, the odds Crystal's own rule gives (a ratio of 31 is 1 in 8).
-- `random(a, b)` answers a..b.
function Ivs.rollGender(ratio, random)
  local fixed = Ivs.genderFor(ratio, nil)
  if fixed then return fixed end
  return random(0, 255) <= ratio and "female" or "male"
end

-- Six IVs rolled 0-31 each.
function Ivs.roll(random)
  local out = {}
  for _, key in ipairs(Ivs.ORDER) do out[key] = random(0, Ivs.MAX) end
  return out
end

-- ---------------------------------------------------------- Hidden Power
--
-- The modern rule over the six IVs: each IV's low bit (HP 1, Attack 2,
-- Defense 4, Speed 8, Special Attack 16, Special Defense 32) gives a number
-- from 0 to 63, and x 15 / 63 picks one of the sixteen types, in Crystal's
-- own order.  Six IVs of 31 give Dark.  The power is always 60.
Ivs.HIDDEN_POWER_TYPES = {
  "FIGHTING", "FLYING", "POISON", "GROUND", "ROCK", "BUG", "GHOST", "STEEL",
  "FIRE", "WATER", "GRASS", "ELECTRIC", "PSYCHIC_TYPE", "ICE", "DRAGON", "DARK",
}
Ivs.HIDDEN_POWER_POWER = 60
local HIDDEN_POWER_BITS = {
  { "hp", 1 }, { "attack", 2 }, { "defense", 4 }, { "speed", 8 },
  { "specialAttack", 16 }, { "specialDefense", 32 },
}

-- The type's id (Battle.HIDDEN_POWER_TYPES' spelling) for six IVs.
function Ivs.hiddenPowerType(ivs)
  ivs = Ivs.copy(ivs)
  local sum = 0
  for _, b in ipairs(HIDDEN_POWER_BITS) do sum = sum + (ivs[b[1]] % 2) * b[2] end
  return Ivs.HIDDEN_POWER_TYPES[math.floor(sum * 15 / 63) + 1]
end

return Ivs
