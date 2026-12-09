-- Gleaming Abilities: the later games' abilities for Pokemon Crystal
-- (docs/dev/abilities-plan.md).
--
-- This file only puts the pieces in place:
--   * the ABILITIES option (ON by default), the mod's own page under
--     START > MODS; OFF is Crystal's battle exactly;
--   * the table of the 251 species (src/Species.lua) and of the 132
--     abilities, their names and lines (src/Abilities.lua);
--   * each Pokemon's slot (src/Slot.lua), written on the player's Pokemon
--     the first time the mod sees them and carried where the engine
--     rebuilds one (src/Saves.lua);
--   * the marks of every move (contact, sound, punch, bite, pulse, powder,
--     ball; src/Flags.lua), Gleaming Moveset's 94 moves included;
--   * the exports other mods use: on, of, list, name, text, works, setSlot,
--     flags, hasFlag, addFlags.
--
-- Pull request 2 adds the battle's line (src/Announce.lua), the summary's
-- ABILITY page (src/SummaryPage.lua) and the first rules
-- (src/FirstRules.lua); pull request 4 the abilities that change a number
-- (src/NumberRules.lua); pull request 5 moves stopped or drunk
-- (src/Stops.lua), status (src/StatusGuard.lua), stat drops
-- (src/StageGuard.lua), trapping and running (src/Trapping.lua); pull
-- request 6 entering, contact and the turn's end (src/EntryRules.lua,
-- src/ContactRules.lua, src/TurnEndRules.lua) and the hidden ability's
-- chance (src/Hidden.lua); pull request 7 wave 4, the hard ones
-- (src/Wave4Core.lua, src/Wave4.lua); pull request 9 the trainers' slot and
-- a layer on Crystal's trainer AI (src/TrainerAi.lua); pull request 8 the
-- two items that change an ability (src/Items.lua); pull request 10 the
-- debug menu's rows (src/Debug.lua, with gleaming_debug); pull request 12
-- the abilities outside battle (src/Field.lua).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Abilities = require(src .. "Abilities")
  local Species = require(src .. "Species")
  local Slot = require(src .. "Slot")
  local Saves = require(src .. "Saves")
  local Patch = require(src .. "Patch")
  local Announce = require(src .. "Announce")
  local FirstRules = require(src .. "FirstRules")
  local NumberRules = require(src .. "NumberRules")
  local SummaryPage = require(src .. "SummaryPage")
  local Flags = require(src .. "Flags")
  local Stops = require(src .. "Stops")
  local StatusGuard = require(src .. "StatusGuard")
  local StageGuard = require(src .. "StageGuard")
  local Trapping = require(src .. "Trapping")
  local Wave3 = require(src .. "Wave3")
  local EntryRules = require(src .. "EntryRules")
  local ContactRules = require(src .. "ContactRules")
  local TurnEndRules = require(src .. "TurnEndRules")
  local Hidden = require(src .. "Hidden")
  local Wave4Core = require(src .. "Wave4Core")
  local Wave4 = require(src .. "Wave4")
  local TrainerAi = require(src .. "TrainerAi")
  local Mon = require("src.battle.gen2.Mon")

  mod.options:define({
    { key = "abilities", type = "toggle", label = "ABILITIES", default = true },
  })

  -- The hidden ability's chance, ahead of the slot's DV fallback and of
  -- every rule that reads a wild Pokemon's ability (pull request 6).
  local okWorld, World = pcall(require, "src.world.gen2.World")
  Hidden.install(mod.events, Patch, Slot, Species, okWorld and World or nil,
    require("src.core.gen2.Gift"), FirstRules.isBattle)

  Saves.install(Patch, Slot, require("src.core.gen2.Breeding"), require("src.core.gen2.Gift"))
  Saves.listen(mod.events, Slot, Mon)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Abilities = Abilities
  exports.Species = Species
  exports.Slot = Slot
  exports.Flags = Flags

  -- Whether ABILITIES is ON.
  exports.on = function() return mod.options:get("abilities") ~= false end

  -- A Pokemon's own ability id and slot (1, 2 or 3).  A Pokemon with no
  -- slot reads its DVs' (nothing is written).  Transform is not followed:
  -- this is the Pokemon's own ability.  Nil for a species not in the table.
  exports.of = function(mon)
    if type(mon) ~= "table" then return nil end
    local slot = Slot.get(mon)
    local id = Species.ability(Mon.partySpecies(mon), slot)
    if not id then return nil end
    return id, slot
  end

  -- The species' three ability ids, { first, second, hidden }; the third is
  -- nil for the ten species with no hidden ability.
  exports.list = function(species) return Species.list(species) end

  exports.name = function(id) return Abilities.name(id) end
  exports.text = function(id) return Abilities.text(id) end
  exports.works = function(id) return Abilities.works(id) end

  -- Writes a Pokemon's slot (1, 2 or 3).  False for anything else.
  exports.setSlot = function(mon, slot) return Slot.set(mon, slot) end

  -- A move's marks as a set ({ contact = true, punch = true }), by id or by
  -- move record; an empty set for a move with none.  A copy.
  exports.flags = function(move) return Flags.of(move) end

  -- Whether a move has one mark ("contact", "sound", "punch", "bite",
  -- "pulse", "powder" or "ball").
  exports.hasFlag = function(move, mark) return Flags.has(move, mark) end

  -- Gives a move (a mod's own, or one of Crystal's) marks: a list
  -- ({ "contact", "punch" }) or a set ({ contact = true, sound = false },
  -- false takes a mark off).  An unknown mark is an error.
  exports.addFlags = function(moveId, marks) return Flags.add(moveId, marks) end

  -- Its ability in this battle: what a rule wrote on the battler for this
  -- battle (Trace and the like, from the waves), else its own.  Nil with
  -- ABILITIES OFF.
  -- Mold Breaker (during its user's move) and Neutralizing Gas (while its
  -- holder stands) make abilities read as none (src/Wave4Core.lua).
  exports.active = function(battle, mon)
    if not exports.on() or type(mon) ~= "table" then return nil end
    local id = Wave4Core.own(mon, exports.of)
    if id and Wave4Core.suppressed(battle, mon, id, exports.of) then return nil end
    return id
  end

  -- The weather as abilities see it: none while a Cloud Nine Pokemon is out.
  exports.weather = function(battle) return Wave4Core.weather(battle, exports.active) end

  -- False for a Pokemon that only attacks can hurt (Magic Guard): a rule
  -- dealing indirect damage asks first.
  exports.indirectOk = function(battle, mon) return exports.active(battle, mon) ~= "MAGIC_GUARD" end

  -- fn(battle, mon, id) when an ability's line is queued in battle.
  exports.onShown = function(fn) Announce.onShown(fn) end
  exports.shown = function() return Announce.shown end
  exports.summaryDrawn = function() return SummaryPage.drawn end

  -- The battle's line and the first rules (pull request 2).
  Announce.register(mod.content.rom_text)
  for _, id in ipairs(FirstRules.WORKS) do Abilities.WORKS[id] = true end
  FirstRules.install(mod.events, mod.hooks, exports.on, exports.active, Announce, Abilities.name)

  -- Wave 2: stops and status, stat stages, trapping and running.  Every
  -- rule reads abilities through exports.active (Mold Breaker and
  -- Neutralizing Gas, wave 4, answer there).
  local Battle = require("src.battle.gen2.Battle")
  local wave2 = {
    on = exports.on,
    isBattle = FirstRules.isBattle,
    abilityOf = exports.active,
    hasFlag = Flags.has,
    current = Stops.current,
    Effects = require("src.battle.gen2.Effects"),
    say = function(b, mon, id) Announce.say(b, mon, id, Abilities.name(id)) end,
  }
  wave2.afterMove = function(b, entry)
    StatusGuard.afterMove(wave2, b, entry)
    StatusGuard.sweepBoth(wave2, b)
  end
  for _, part in ipairs({ Stops, StatusGuard, StageGuard, Trapping }) do
    for _, id in ipairs(part.WORKS) do Abilities.WORKS[id] = true end
    for label, line in pairs(part.TEXT or {}) do mod.content.rom_text:register(label, line) end
  end
  Stops.install(wave2, Patch, Battle, mod.content, mod.hooks)
  StatusGuard.install(wave2, Patch, Battle, mod.events)
  StageGuard.install(wave2, Patch, Battle)
  Trapping.install(wave2, Patch, Battle, mod.hooks)
  -- The ability of `holder` that keeps `foe` from switching out or running
  -- (Shadow Tag, Arena Trap, Magnet Pull), or nil.  Gleaming AI reads it.
  exports.traps = function(battle, holder, foe)
    if not exports.on() or not FirstRules.isBattle(battle) then return nil end
    return Trapping.traps(wave2, battle, holder, foe)
  end
  local function sweep(p)
    if exports.on() and p and FirstRules.isBattle(p.battle) then StatusGuard.sweepBoth(wave2, p.battle) end
  end
  mod.events:on("battle.started", sweep)
  mod.events:on("battle.battler_switched", sweep)
  mod.events:on("battle.turn_ended", sweep)

  -- Wave 1: the abilities that change a number (pull request 4).
  for _, id in ipairs(NumberRules.WORKS) do Abilities.WORKS[id] = true end
  NumberRules.install(mod.hooks, Patch, require("src.battle.gen2.Battle"), require("src.battle.gen2.Effects"),
    require("src.battle.gen2.Damage"), Flags, exports.on, exports.active, Announce, Abilities.name,
    mod.content.rom_text)

  -- Wave 3 (pull request 6): entering and leaving, contact and hits, the
  -- turn's end and the weather abilities.
  Wave3.register(mod.content.rom_text)
  local wave3 = {
    abilityOf = exports.active,
    nameOf = Abilities.name,
    say = function(b, m, id) Announce.say(b, m, id, Abilities.name(id)) end,
    entryFirst = function(b, m) FirstRules.entry(b, m, exports.active, Announce, Abilities.name) end,
    hasFlag = Flags.has,
    Effects = require("src.battle.gen2.Effects"),
    Damage = require("src.battle.gen2.Damage"),
  }
  local Damage = wave3.Damage
  local function isSpecial(b, kind)
    local types = b.data and b.data.type_chart and b.data.type_chart.types
    local ok, physical = pcall(Damage.isPhysical, kind, types)
    return ok and not physical
  end
  for _, list in ipairs({ EntryRules.WORKS, ContactRules.WORKS, TurnEndRules.WORKS }) do
    for _, id in ipairs(list) do Abilities.WORKS[id] = true end
  end
  EntryRules.install(mod.events, exports.on, FirstRules.isBattle, wave3)
  ContactRules.install(mod.events, exports.on, FirstRules.isBattle, wave3)
  TurnEndRules.install(Patch, Battle, mod.events, mod.hooks, exports.on, FirstRules.isBattle, wave3, isSpecial)

  -- Wave 4 (pull request 7): the hard ones and what was left.  Installed
  -- after the other waves, so its wraps sit outside theirs (Contrary flips a
  -- stage change before Clear Body sees it).
  for _, id in ipairs(Wave4.WORKS) do Abilities.WORKS[id] = true end
  Wave4.install({
    events = mod.events, hooks = mod.hooks, on = exports.on, active = exports.active, of = exports.of,
    Core = Wave4Core, Announce = Announce, nameOf = Abilities.name, romText = mod.content.rom_text,
    Patch = Patch, Battle = require("src.battle.gen2.Battle"), Effects = require("src.battle.gen2.Effects"),
    Flags = Flags,
  })

  -- Trainers and Crystal's AI (pull request 9): the trainer's slot, and a
  -- layer that dismisses a move the player's ability makes useless once the
  -- trainer has seen that ability.  With gleaming_ai at IMPROVED or SHARP
  -- that mod reads abilities itself, through useless and seen.
  local function gleamingAiSteps(b)
    local ai = mod.find and mod.find("gleaming_ai")
    local e = ai and ai.exports
    if not (e and e.level and e.LEVELS) then return false end
    local ok, level = pcall(e.level, b)
    return ok and level ~= nil and level ~= e.LEVELS.CRYSTAL
  end
  local aiCtx = { abilityOf = exports.active, hasFlag = Flags.has }
  TrainerAi.install({
    events = mod.events, content = mod.content, isBattle = FirstRules.isBattle, Slot = Slot,
    on = exports.on, abilityOf = exports.active, hasFlag = Flags.has,
    onShown = Announce.onShown, steps = gleamingAiSteps,
  })

  -- Whether `mon`'s ability line was shown in `battle` (with `id`: that
  -- ability's), as the trainer AI counts what it has seen.
  exports.seen = function(battle, mon, id) return TrainerAi.seen(battle, mon, id) end

  -- The ability that makes `moveId` (used by `attacker` on `defender`)
  -- useless, whoever holds it, or nil: a move stopped or drunk, a status
  -- the target is immune to, a stat drop it keeps (or answers, Defiant and
  -- Competitive), Magic Bounce, Sturdy against a one-hit KO, Own Tempo
  -- against confusion, Damp against an explosion, Rest under Insomnia.  The
  -- attacker's Mold Breaker counts.  It does not ask whether it was seen.
  exports.useless = function(battle, attacker, defender, moveId)
    if not exports.on() then return nil end
    return TrainerAi.useless(aiCtx, battle, attacker, defender, moveId)
  end

  -- Changing an ability (pull request 8): ABILITY CAP and ABILITYPATCH,
  -- sold after the vitamins.
  local Items = require(src .. "Items")
  local ItemEffects = require("src.core.gen2.ItemEffects")
  local template = mod.content.items:get(Items.TEMPLATE)
  local itemRecords = {}
  for _, entry in ipairs(Items.LIST) do
    mod.content.items:register(entry.id, Items.item(template, entry))
    itemRecords[entry.id] = Items.record(entry.id, { Slot = Slot, Species = Species, Mon = Mon,
      ItemEffects = ItemEffects, nameOf = Abilities.name })
  end
  Items.installRecords(ItemEffects, itemRecords)
  mod.events:on("game.ready", function(payload)
    local data = payload and payload.game and payload.game.data
    Items.installRecords(ItemEffects, itemRecords, data)
    Items.stockMarts(data)
  end)

  -- Outside battle (pull request 12): encounters, Pickup, Eggs, rods.
  local Field = require(src .. "Field")
  for _, id in ipairs(Field.WORKS) do Abilities.WORKS[id] = true end
  local runningGame
  mod.events:on("game.ready", function(payload) runningGame = payload and payload.game end)
  Field.install({
    on = exports.on, of = exports.of, hooks = mod.hooks, events = mod.events, Patch = Patch,
    World = okWorld and World or nil, Mon = Mon, Breeding = require("src.core.gen2.Breeding"),
    game = function() return runningGame end,
  })

  -- The summary's ABILITY page, on Crystal's screen.
  SummaryPage.install(Patch, require("src.ui.gen2.SummaryMenu"), require("src.ui.gen2.Chrome"),
    require("src.render.Font"), exports, function()
      local party = mod.find and mod.find("gleaming_party")
      return party and party.exports or nil
    end)

  -- The debug menu's rows (src/Debug.lua, pull request 10), only when
  -- gleaming_debug, a development tool, is installed.  No manifest entry
  -- names it, so a player's launcher never lists it.
  mod.events:on("game.ready", function(payload)
    local debug = mod.find and mod.find("gleaming_debug")
    if not (debug and debug.exports and debug.exports.addPage) then return end
    local game = payload and payload.game
    local pokemon = game and game.data and game.data.pokemon or {}
    local species = {}
    for id in pairs(Species.BY_SPECIES) do species[#species + 1] = id end
    local function dex(id)
      local def = pokemon[id]
      return type(def) == "table" and (tonumber(def.dex) or tonumber(def.index)) or 9999
    end
    table.sort(species, function(a, b)
      if dex(a) ~= dex(b) then return dex(a) < dex(b) end
      return a < b
    end)
    require(src .. "Debug").register(debug.exports, exports, { ids = Abilities.ORDER, species = species })
    exports.debugTab = true
  end)
end
