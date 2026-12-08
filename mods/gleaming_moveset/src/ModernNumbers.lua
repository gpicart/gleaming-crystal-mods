-- Crystal's own moves on the numbers of the later games (plan, "Crystal's
-- own moves"; PR 4).  Gleaming's lists were balanced on these: in Crystal,
-- Leech Life has 20 power and Giga Drain 60, so a list that counts on them
-- is weak.
--
-- Only the moves the lists use and only what changed, typed by hand from the
-- later games (the table gpicart approved).  Crystal's own values are never
-- written here: the first time a move is touched, whatever the game's data
-- holds is kept, and MOVESETS CRYSTAL puts it back.
--
-- Left out on purpose, as each one is a new rule and not a number: Growth
-- raising Attack too, Rapid Spin's Speed, Low Kick by weight, Explosion
-- without halving Defense, Hi Jump Kick's crash damage, and the 5 PP of
-- Scarlet and Violet's healing moves.
local Modern = {}

-- Fields per move: power, accuracy, pp, effect, effectChance, description
-- (two lines of at most 18 characters, as the mod's own moves).
Modern.MOVES = {
  -- Power, and the accuracy or PP that came with it.
  TACKLE       = { power = 40, accuracy = 100 },
  VINE_WHIP    = { power = 45, pp = 25 },
  LEECH_LIFE   = { power = 80, pp = 10 },
  LICK         = { power = 30 },
  ROCK_SMASH   = { power = 40 },
  RAPID_SPIN   = { power = 50 },
  FIRE_SPIN    = { power = 35, accuracy = 85 },
  GIGA_DRAIN   = { power = 75, pp = 10 },
  DIG          = { power = 80 },
  PIN_MISSILE  = { power = 25, accuracy = 95 },
  CRABHAMMER   = { power = 100, accuracy = 90 },
  HI_JUMP_KICK = { power = 130, pp = 10 },
  OUTRAGE      = { power = 120, pp = 10 },
  THRASH       = { power = 120, pp = 10 },
  PETAL_DANCE  = { power = 120, pp = 10 },
  ZAP_CANNON   = { power = 120 },
  FLAMETHROWER = { power = 90 },
  ICE_BEAM     = { power = 90 },
  THUNDERBOLT  = { power = 90 },
  SURF         = { power = 90 },
  FIRE_BLAST   = { power = 110 },
  BLIZZARD     = { power = 110 },
  THUNDER      = { power = 110 },
  HYDRO_PUMP   = { power = 110 },

  -- Accuracy.
  DISABLE      = { accuracy = 100 },
  GLARE        = { accuracy = 100 },
  SCARY_FACE   = { accuracy = 100 },
  TOXIC        = { accuracy = 90 },
  WRAP         = { accuracy = 90 },
  THUNDER_WAVE = { accuracy = 90 },
  SWAGGER      = { accuracy = 85 },

  -- PP.
  ABSORB       = { pp = 25 },
  MEGA_DRAIN   = { pp = 15 },
  SWORDS_DANCE = { pp = 20 },
  BARRIER      = { pp = 20 },
  GROWTH       = { pp = 20 },

  -- Another of Crystal's own effects, with a description that says so.
  WATERFALL    = { effect = "EFFECT_FLINCH_HIT", effectChance = 20,
                   description = "A charge that may<NEXT>make foe flinch." },
  CRUNCH       = { effect = "EFFECT_DEFENSE_DOWN_HIT", effectChance = 20,
                   description = "Bites hard. May<NEXT>lower DEFENSE." },
  ACID         = { effect = "EFFECT_SP_DEF_DOWN_HIT", effectChance = 10,
                   description = "An attack that may<NEXT>lower SPCL.DEF." },
  STRING_SHOT  = { effect = "EFFECT_SPEED_DOWN_2",
                   description = "Sharply lowers the<NEXT>foe's SPEED." },
}

-- The fields this module may change, and the cart's byte that follows a
-- percentage (gen1recomp src/mods/Schemas.lua, GEN2_MOVE_RAW: out of 255).
Modern.FIELDS = { power = true, accuracy = true, pp = true, effect = true,
  effectChance = true, description = true }
Modern.RAW = { accuracy = "accuracyRaw", effectChance = "effectChanceRaw" }

local function raw(percent) return math.floor(percent * 255 / 100) end

-- A switcher over `data` (the merged game data).  apply("GLEAMING") puts
-- the numbers above in; apply("CRYSTAL") gives back what was there.
function Modern.new(data)
  local self = { crystal = {} }

  function self.apply(mode)
    local moves = data and data.moves
    if type(moves) ~= "table" then return false end
    for id, values in pairs(Modern.MOVES) do
      local def = moves[id]
      if type(def) == "table" then
        local kept = self.crystal[id]
        if kept == nil then
          kept = {}
          for key in pairs(values) do
            kept[key] = def[key]
            if Modern.RAW[key] then kept[Modern.RAW[key]] = def[Modern.RAW[key]] end
          end
          self.crystal[id] = kept
        end
        if mode == "CRYSTAL" then
          for key, value in pairs(kept) do def[key] = value end
        else
          for key, value in pairs(values) do
            def[key] = value
            if Modern.RAW[key] then def[Modern.RAW[key]] = raw(value) end
          end
        end
      end
    end
    return true
  end

  return self
end

return Modern
