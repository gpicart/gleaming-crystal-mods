-- The battle items in battle (docs/dev/items-plan.md, pull requests 1 and
-- 2): the numbers of src/Items.lua put where the engine reads them.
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
--               what the holder's move dealt (to the foe or its
--               Substitute), once a move, after it: the Shell Bell heals an
--               eighth of it, then Life Orb takes a tenth of the max HP.
--               The Choice items lock their holder into the move it uses
--               (kept in the battle's volatile state, which a switch and the
--               end of the battle clear).
--   Battle:moveDisabled, Battle:hasUsableMoves
--               the Choice lock and the Assault Vest: the battle menu
--               refuses the move, the trainer AI never scores it (it reads
--               Battle:usableMoves), Struggle when nothing is left.
--   BattleState:chooseMove
--               the menu's refusal says why.
--   Battle:dealDamage
--               the Focus Sash: at full HP a hit that would knock the holder
--               out leaves it 1 HP, with its line; the sash is used up and
--               given back when the battle ends.
--   battle.damage_dealt (public event)
--               the Rocky Helmet: a contact move's attacker loses a sixth of
--               its max HP.
--
-- Magic Guard (Gleaming Abilities) spares Life Orb and the Rocky Helmet.
local Items = require(((...):gsub("Rules$", "Items")))

local Rules = {}

Rules.TEXT = {
  GleamingLifeOrbText = "{USER}\nlost some of its\vHP!{PROMPT}",
  GleamingShellBellText = "{USER}\nrestored HP with\vits SHELL BELL!{PROMPT}",
  GleamingRockyHelmetText = "{USER}\nwas hurt by the\vROCKY HELMET!{PROMPT}",
  GleamingFocusSashText = "{USER}\nhung on using its\vFOCUS SASH!{PROMPT}",
  GleamingChoiceLockText = "The {STRBUF}\nallows only one\vmove!",
  GleamingVestLockText = "The ASSAULT VEST\nbans status moves!",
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

-- What the holders of an after-move item dealt during their move: mon ->
-- damage (nil when no move of theirs is running).
local dealing = setmetatable({}, { __mode = "k" })

Rules.AFTER_MOVE = { LIFE_ORB = true, SHELL_BELL = true }

local function loseHp(b, mon, amount, label)
  amount = math.min(mon.hp, amount)
  if amount <= 0 then return 0 end
  mon.hp = mon.hp - amount
  b:emit({ kind = "damage", side = b:sideOf(mon), amount = amount, hp = mon.hp, anim = false })
  b:emit({ kind = "message", text = b:romText(label, mon, mon) })
  return amount
end

-- Life Orb's cost on `mon` after a move that dealt `dealt`.  Returns the
-- HP lost.  `spared(b, mon)` is Magic Guard's question.
function Rules.lifeOrb(b, mon, dealt, spared)
  if (dealt or 0) <= 0 or not alive(mon) or mon.item ~= "LIFE_ORB" then return 0 end
  if spared and spared(b, mon) then return 0 end
  return loseHp(b, mon, Items.lifeOrbCost(maxHp(mon)), "GleamingLifeOrbText")
end

-- The Shell Bell after a move that dealt `dealt`.  Returns the HP healed.
function Rules.shellBell(b, mon, dealt)
  if (dealt or 0) <= 0 or not alive(mon) or mon.item ~= "SHELL_BELL" then return 0 end
  local amount = math.min(maxHp(mon) - mon.hp, Items.bellHeal(dealt))
  if amount <= 0 then return 0 end
  mon.hp = mon.hp + amount
  b:emit({ kind = "heal", side = b:sideOf(mon), amount = amount, hp = mon.hp })
  b:emit({ kind = "message", text = b:romText("GleamingShellBellText", mon, mon) })
  return amount
end

-- The Rocky Helmet on a landed hit (`p` is battle.damage_dealt's payload).
-- `contact(moveId)` and `spared(b, mon)` answer the marks and Magic Guard.
-- Returns the HP the attacker lost.
function Rules.rockyHelmet(p, contact, spared)
  local b, attacker, holder = p and p.battle, p and p.user, p and p.target
  if not b or type(attacker) ~= "table" or type(holder) ~= "table" or attacker == holder then return 0 end
  if holder.item ~= "ROCKY_HELMET" or (p.damage or 0) <= 0 or not alive(attacker) then return 0 end
  local moveId = p.moveId or (p.move and p.move.id)
  if not (moveId and contact(moveId)) then return 0 end
  if spared and spared(b, attacker) then return 0 end
  return loseHp(b, attacker, Items.helmetCost(maxHp(attacker)), "GleamingRockyHelmetText")
end

-- Whether a move is a status move (no power of its own).
function Rules.isStatus(b, moveId)
  local def = b and b.moveDef and b:moveDef(moveId)
  return type(def) == "table" and (def.power or 0) == 0
end

-- Why `mon` can't use `moveId` because of its item, or nil.
function Rules.lockOf(b, mon, moveId)
  if type(mon) ~= "table" or not mon.item or not moveId or moveId == "STRUGGLE" then return nil end
  if not (Items.CHOICE_LOCK[mon.item] or mon.item == "ASSAULT_VEST") then return nil end
  local volatile = mon.volatile
  local locked = volatile and volatile.gleamingChoice
  -- A locked move the holder no longer knows (Mimic's copy gone) frees it.
  if locked then
    local knows = false
    for _, m in ipairs(mon.moves or {}) do if m.id == locked then knows = true break end end
    if not knows then locked = nil end
  end
  return Items.lockOf(mon.item, moveId, locked, mon.item == "ASSAULT_VEST" and Rules.isStatus(b, moveId))
end

-- Focus Sashes used up in battle, given back when it ends: mon -> item.
Rules.usedSashes = setmetatable({}, { __mode = "k" })

-- Gives back the sashes used up in battle.  Returns how many.
function Rules.giveBackSashes()
  local n = 0
  for mon, item in pairs(Rules.usedSashes) do
    if mon.item == nil then
      mon.item = item
      n = n + 1
    end
    Rules.usedSashes[mon] = nil
  end
  return n
end

-- Wraps the engine.  `abilityOf(b, mon)` answers a battler's ability or nil
-- (Gleaming Abilities' active, when installed).
function Rules.install(Patch, Battle, abilityOf, BattleState)
  local function spared(b, mon)
    return abilityOf and abilityOf(b, mon) == "MAGIC_GUARD"
  end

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

  Patch.wrap(Battle, "useMove", "gleaming_items.after_move", function(original, self, attacker, defender,
      moveId, ...)
    if type(attacker) ~= "table" then return original(self, attacker, defender, moveId, ...) end
    local outer = dealing[attacker]
    -- The Choice lock, on the move the holder chose (not one another move
    -- calls, not Struggle).
    if outer == nil and Items.CHOICE_LOCK[attacker.item or ""] and moveId and moveId ~= "STRUGGLE" then
      local volatile = self:volatile(attacker)
      if not volatile.gleamingChoice then volatile.gleamingChoice = moveId end
    end
    if not Rules.AFTER_MOVE[attacker.item or ""] then
      return original(self, attacker, defender, moveId, ...)
    end
    dealing[attacker] = 0
    local ok, a, b, c = pcall(original, self, attacker, defender, moveId, ...)
    local dealt = dealing[attacker]
    dealing[attacker] = outer
    if not ok then error(a, 0) end
    -- A move called by another (Metronome, Sleep Talk) counts once, with
    -- the outer move.
    if outer then
      dealing[attacker] = outer + dealt
    else
      Rules.shellBell(self, attacker, dealt)
      Rules.lifeOrb(self, attacker, dealt, spared)
    end
    return a, b, c
  end)

  Patch.wrap(Battle, "moveDisabled", "gleaming_items.locks", function(original, self, mon, moveId, ...)
    if original(self, mon, moveId, ...) then return true end
    return Rules.lockOf(self, mon, moveId) ~= nil
  end)

  Patch.wrap(Battle, "hasUsableMoves", "gleaming_items.locks", function(original, self, mon, ...)
    if not original(self, mon, ...) then return false end
    if type(mon) ~= "table" or not (Items.CHOICE_LOCK[mon.item or ""] or mon.item == "ASSAULT_VEST") then
      return true
    end
    for _, move in ipairs(mon.moves or {}) do
      if (move.pp or 0) > 0 and not self:moveDisabled(mon, move.id) then return true end
    end
    return false
  end)

  if BattleState and BattleState.chooseMove then
    Patch.wrap(BattleState, "chooseMove", "gleaming_items.locks", function(original, self, index, ...)
      local b = self.battle
      local move = self.phase == "moves" and self.playerMoves and self:playerMoves()[index]
      local why = move and (move.pp or 0) > 0 and b and Rules.lockOf(b, b.player, move.id)
      if why then
        self.moveIndex = index
        self.moveSwapIndex = nil
        if why == "choice" then
          local def = b:itemDef(b.player.item)
          self:refuseMove("GleamingChoiceLockText")
          self.message = self:rom("GleamingChoiceLockText", (def and def.name) or b.player.item)
        else
          self:refuseMove("GleamingVestLockText")
        end
        return true
      end
      return original(self, index, ...)
    end)
  end

  Patch.wrap(Battle, "dealDamage", "gleaming_items.focus_sash", function(original, self, attacker, defender,
      damage, opts, ...)
    local sash = type(defender) == "table" and defender.item == "FOCUS_SASH" and type(attacker) == "table"
      and attacker ~= defender and (self:volatile(defender).substitute or 0) <= 0
      and not self:volatile(defender).endure
      and Items.sashHolds(defender.hp, maxHp(defender), math.floor(damage or 0))
    if not sash then return original(self, attacker, defender, damage, opts, ...) end
    local dealt = original(self, attacker, defender, defender.hp - 1, opts, ...)
    if alive(defender) and defender.item == "FOCUS_SASH" then
      defender.item = nil
      Rules.usedSashes[defender] = "FOCUS_SASH"
      self:emit({ kind = "message", text = self:romText("GleamingFocusSashText", defender, defender) })
    end
    return dealt
  end)
end

-- The Rocky Helmet's listener and the sashes' return, on the mod's events.
-- `contact(moveId)` answers the contact mark.
function Rules.listen(events, contact, abilityOf)
  local function spared(b, mon)
    return abilityOf and abilityOf(b, mon) == "MAGIC_GUARD"
  end
  events:on("battle.damage_dealt", function(p) Rules.rockyHelmet(p, contact, spared) end)
  events:on("battle.ended", function() Rules.giveBackSashes() end)
end

return Rules
