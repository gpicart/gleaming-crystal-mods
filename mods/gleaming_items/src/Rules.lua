-- The battle items in battle (docs/dev/items-plan.md, pull request 1): the
-- numbers of src/Items.lua put where the engine reads them.
--
--   battle.damage (public hook)
--               the attacker's Muscle Band, Wise Glasses, Expert Belt, Life
--               Orb and Choice Band or Specs on the hit's final multiplier;
--               the defender's Assault Vest the same way, its Eviolite on
--               its Defense and Special Defense.  Physical or special is
--               the formula's own question (Damage.isPhysical on the opts'
--               types), which Gleaming Split, further out on the same hook,
--               has already answered with the move's category.
--   Battle:effectiveSpeed
--               the Choice Scarf.
--   Battle:useMove, Battle:hitOnce
--               Life Orb's cost: a move whose hits dealt damage (to the
--               foe or its Substitute) takes a tenth of the holder's max HP
--               once, after the move, with its line.  Magic Guard (Gleaming
--               Abilities) spares it.
local Items = require(((...):gsub("Rules$", "Items")))

local Rules = {}

Rules.TEXT = {
  GleamingLifeOrbText = "{USER}\nlost some of its\vHP!{PROMPT}",
}

-- Inside Gleaming Split (1000) and beside Gleaming Abilities (310): their
-- factors multiply, the order does not matter.
Rules.DAMAGE_PRIORITY = 300

local function alive(mon) return type(mon) == "table" and (mon.hp or 0) > 0 end
local function maxHp(mon) return mon.maxHp or (mon.stats and mon.stats.hp) or 1 end

local function mult(opts, f)
  opts.finalMultiplier = (opts.finalMultiplier or 1) * f[1] / f[2]
end

-- The species a battler counts as for Eviolite: its own, not a Transform's.
local function ownSpecies(b, mon)
  local volatile = b and b.volatile and b:volatile(mon)
  return ((volatile and volatile.preTransform) or mon).species
end

-- The battle.damage link.  `Damage` is the engine's formula module.
function Rules.damageHook(Damage)
  return function(next, c)
    local b, user, target, opts = c.battle, c.user, c.target, c.opts
    if not (opts and type(user) == "table" and type(target) == "table") or (opts.power or 0) <= 0
        or (c.moveId or (c.move and c.move.id)) == "STRUGGLE" then
      return next(c)
    end
    local physical = Damage.isPhysical(opts.moveType, opts.types)
    opts.defender = opts.defender or {}
    if user.item and Items.BY_ID[user.item] then
      local eff = 10
      if user.item == "EXPERT_BELT" then
        eff = Damage.typeMultiplier(opts.moveType, opts.defender.types, opts.matchups)
      end
      local f = Items.attackFactor(user.item, physical, eff)
      if f then mult(opts, f) end
    end
    if target.item and Items.BY_ID[target.item] then
      local f = Items.defenseFactor(target.item, physical)
      if f then mult(opts, f) end
      if target.item == "EVIOLITE" then
        local data = b and b.data
        local def = data and data.pokemon and data.pokemon[ownSpecies(b, target)]
        if Items.canEvolve(def) then
          local e = Items.EVIOLITE_DEFENSE
          local d = opts.defender
          if d.defense then d.defense = math.floor(d.defense * e[1] / e[2]) end
          if d.specialDefense then d.specialDefense = math.floor(d.specialDefense * e[1] / e[2]) end
        end
      end
    end
    return next(c)
  end
end

-- What Life Orb's holders dealt during their move: mon -> damage.
local dealing = setmetatable({}, { __mode = "k" })

-- Life Orb's cost on `mon` after a move that dealt `dealt`.  Returns the
-- HP lost.  `spared(b, mon)` is Magic Guard's question.
function Rules.lifeOrb(b, mon, dealt, spared)
  if (dealt or 0) <= 0 or not alive(mon) or mon.item ~= "LIFE_ORB" then return 0 end
  if spared and spared(b, mon) then return 0 end
  local amount = math.min(mon.hp, Items.lifeOrbCost(maxHp(mon)))
  mon.hp = mon.hp - amount
  b:emit({ kind = "damage", side = b:sideOf(mon), amount = amount, hp = mon.hp, anim = false })
  b:emit({ kind = "message", text = b:romText("GleamingLifeOrbText", mon, mon) })
  return amount
end

-- Wraps the engine.  `abilityOf(b, mon)` answers a battler's ability or nil
-- (Gleaming Abilities' active, when installed).
function Rules.install(Patch, Battle, abilityOf)
  Patch.wrap(Battle, "effectiveSpeed", "gleaming_items.speed", function(original, self, mon)
    local speed = original(self, mon)
    if type(mon) == "table" and mon.item and Items.BY_ID[mon.item] then
      speed = math.max(1, Items.speed(mon.item, speed))
    end
    return speed
  end)

  Patch.wrap(Battle, "hitOnce", "gleaming_items.dealt", function(original, self, attacker, ...)
    local dealt = original(self, attacker, ...)
    if dealing[attacker] and type(dealt) == "number" and dealt > 0 then
      dealing[attacker] = dealing[attacker] + dealt
    end
    return dealt
  end)

  local function spared(b, mon)
    return abilityOf and abilityOf(b, mon) == "MAGIC_GUARD"
  end
  Patch.wrap(Battle, "useMove", "gleaming_items.life_orb", function(original, self, attacker, ...)
    if not (type(attacker) == "table" and attacker.item == "LIFE_ORB") then
      return original(self, attacker, ...)
    end
    local outer = dealing[attacker]
    dealing[attacker] = 0
    local ok, a, b, c = pcall(original, self, attacker, ...)
    local dealt = dealing[attacker]
    dealing[attacker] = outer
    if not ok then error(a, 0) end
    -- A move called by another (Metronome, Sleep Talk) pays once, with the
    -- outer move.
    if outer then
      dealing[attacker] = outer + dealt
    else
      Rules.lifeOrb(self, attacker, dealt, spared)
    end
    return a, b, c
  end)
end

return Rules
