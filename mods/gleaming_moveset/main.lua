-- Gleaming Moveset: Gleaming Crystal's movesets for Pokemon Crystal, and
-- the moves they need (docs/dev/moveset-plan.md).
--
-- This file only puts the pieces in place:
--   * every new move goes into the engine's `moves` registry (a script
--     index above Crystal's 251; saves keep it by its string id), its
--     category to Gleaming Split, and an animation into `battle_anims`;
--   * the small rules a record cannot carry (src/Rules.lua): high critical
--     moves join Crystal's table, and a two-turn move's own first line;
--   * the effects Crystal lacks go into `move_effects` (src/MechanicsI.lua);
--   * the Fairy type (src/Fairy.lua): its chart rows, the species and
--     Crystal moves that are Fairy, and its place in the Pokedex search;
--   * MOVESETS picks the lists (level-up, and egg in src/EggLists.lua) and
--     the numbers of Crystal's own moves (src/ModernNumbers.lua), in the
--     game's data, when the game is ready and again whenever the option is
--     changed (no restart); with either MOVESETS the player's evolved
--     Pokemon also learn their pre-evolutions' moves (src/LineMoves.lua);
--   * the new TMs, TM51 to TM105 (src/TmItems.lua), and who learns every
--     TM, HM and tutor move (src/Machines.lua), switched with MOVESETS too;
--   * where the new TMs are found and the five new tutors (src/Places.lua),
--     in the tutors' own sprite (src/TutorSprite.lua), whatever MOVESETS
--     says (the items and the moves exist either way), and the egg-move
--     tutor in the Day-Care's house (src/EggTutor.lua).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  -- Its scrolling menu (src/ListBox.lua) is Gleaming UI's kit.ListBox when
  -- that mod is installed: drawn as its box menus (MENUS).
  require(src .. "ListBox").kit = function()
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    return kit and (tonumber(kit.KIT) or 0) >= 2 and kit.ListBox or nil
  end
  local Moves = require(src .. "Moves")
  local Lists = require(src .. "Lists")
  local Movesets = require(src .. "Movesets")
  local Rules = require(src .. "Rules")
  local Patch = require(src .. "Patch")
  local SmallRules = require(src .. "SmallRules")
  local SmallRulesAi = require(src .. "SmallRulesAi")
  local MechanicsI = require(src .. "MechanicsI")
  local Modern = require(src .. "ModernNumbers")
  local Fairy = require(src .. "Fairy")
  local Effects = require(src .. "Effects")
  local Drain = require(src .. "Drain")
  local Machines = require(src .. "Machines")
  local TmItems = require(src .. "TmItems")
  local EggLists = require(src .. "EggLists")
  local Anims = require(src .. "Anims")
  local Places = require(src .. "Places")
  local MasterList = require(src .. "MasterList")
  local TutorSprite = require(src .. "TutorSprite")
  local LineMoves = require(src .. "LineMoves")
  local EggTutor = require(src .. "EggTutor")
  local MartCalls = require(src .. "MartCalls")

  -- A hard dependency (manifest): the loader runs the split first, or does
  -- not run this mod at all.
  local split = mod.find("gleaming_split")
  assert(split and split.exports and split.exports.register,
    "gleaming_moveset needs gleaming_split 1.0.0 or newer")

  mod.options:define({
    { key = "movesets", type = "choice", label = "MOVESETS", default = Movesets.GLEAMING,
      choices = { { "GLEAMING", Movesets.GLEAMING }, { "CRYSTAL", Movesets.CRYSTAL } } },
  })
  local function mode()
    return mod.options:get("movesets") == Movesets.CRYSTAL and Movesets.CRYSTAL or Movesets.GLEAMING
  end

  -- Effects no Crystal move uses get no marker from the engine (it marks
  -- the ones the game's moves name), so a move standing on one names it
  -- here first: a bare "full" record, the engine's own no-op marker.  What
  -- the move does is SmallRules' (Nasty Plot's EFFECT_SP_ATK_UP_2).
  for _, effect in ipairs(SmallRules.UNUSED_EFFECTS) do
    if mod.content.move_effects:get(effect) == nil then
      mod.content.move_effects:register(effect, { kind = "full" })
    end
  end
  -- The rules Crystal has no effect for (src/MechanicsI.lua): their
  -- effects and lines first, as the moves name them.
  MechanicsI.registerContent(mod, split.exports)
  MechanicsI.install(mod)
  -- Gleaming Abilities, when installed: Sticky Hold against Knock Off,
  -- Trick and Bug Bite; Magic Guard and the hail abilities against hail.
  require(src .. "AbilitiesLink").install(mod.find)
  -- The Fairy type, before the moves that are of it.
  Fairy.register(mod.content)
  Fairy.installSearch(Patch, require("src.ui.gen2.PokedexMenu"))

  -- The moves.  The animation is borrowed from a Crystal move by name: the
  -- pool's key for that move is read from the registry (the player's own
  -- imported data), never written here.
  -- Crystal's effects are in the `move_effects` registry only when one of
  -- Crystal's moves uses them (gen1recomp's Battle.registerMoveEffectsInto);
  -- an effect only new moves use (EFFECT_SP_ATK_DOWN_HIT) is put there the
  -- same way, and src/Effects.lua makes the engine run it.
  Effects.install(require("src.battle.gen2.Effects"))
  Drain.install(Patch, require("src.battle.gen2.Battle"), require("src.battle.gen2.Effects"))
  for _, id in ipairs(Moves.ORDER) do
    local effect = Moves.LIST[id].effect
    if not Moves.OWN_EFFECTS[effect] and mod.content.move_effects:get(effect) == nil then
      mod.content.move_effects:register(effect, { kind = "full" })
    end
  end
  local anims = mod.content.battle_anims:get("moves")
  local borrowed = {}
  for _, id in ipairs(Moves.ORDER) do
    mod.content.moves:register(id, Moves.record(id))
    split.exports.register(id, Moves.LIST[id].category)
    local key = type(anims) == "table" and anims[Moves.LIST[id].borrowAnim] or nil
    if key then borrowed[id] = key end
  end
  if next(borrowed) then mod.content.battle_anims:patch("moves", borrowed) end

  -- The new TMs (PR 12, src/TmItems.lua): TM51 to TM105 as items, and the
  -- pack's room, order and three-digit rows for them.
  TmItems.register(mod.content, Machines)
  TmItems.installPack(Patch, require("src.inventory.Bag"), require("src.ui.gen2.PackMenu"),
    require("src.ui.gen2.Chrome"), Machines)

  -- The rules.  The lines are in place from the start; the high critical
  -- table is part of the game's data, so it is filled when the game is
  -- ready, whatever MOVESETS says (the moves exist either way).
  Rules.installChargeLines(Patch, require("src.battle.gen2.Effects"), mod.content.rom_text, Moves)
  Rules.installEveryKick(Patch, require("src.battle.gen2.Battle"), Moves)
  -- The small rules (src/SmallRules.lua): the damage and accuracy hooks
  -- sit inside the split's (priority 1000), so they see the move's category
  -- already in place; the AI layers are new ids in `ai_classes`.
  local Battle = require("src.battle.gen2.Battle")
  local EngineEffects = require("src.battle.gen2.Effects")
  SmallRules.install(Patch, Battle, EngineEffects)
  mod.hooks:wrap("battle.damage", SmallRules.damageHook(), 500)
  mod.hooks:wrap("battle.accuracy", SmallRules.accuracyHook(EngineEffects), 500)
  for id, record in pairs(SmallRulesAi.LAYERS) do
    mod.content.ai_classes:register(id, record)
  end

  -- PR 7, Mechanics II: Hail, Toxic Spikes and Trick Room, each in its own
  -- module (effect, texts, the engine seams it needs, its AI layer).
  do
    local mechanics = {}
    for _, name in ipairs({ "Hail", "ToxicSpikes", "TrickRoom" }) do
      local module = require(src .. name)
      module.install(mod, Patch, Battle)
      mechanics[#mechanics + 1] = module
    end
    -- The trainer AI's view carries no battle; the one being fought is
    -- kept here from battle.started to battle.ended.
    local current
    mod.events:on("battle.started", function(payload) current = payload and payload.battle end)
    mod.events:on("battle.ended", function(payload)
      if payload and payload.battle == current then current = nil end
    end)
    mod.content.ai_classes:register("GLEAMING_MOVESET_FIELD", { kind = "layer",
      score = function(view, def, score)
        for _, module in ipairs(mechanics) do score = module.score(view, def, score, current) end
        return score
      end })
  end

  -- The own animations (PR 14 on): composed of Crystal's pieces by name,
  -- so they are written once the game's data is there; a move whose
  -- pieces the data lacks keeps the borrowed one.
  mod.events:on("game.ready", function(payload)
    local game = payload and payload.game
    Anims.install(game and game.data)
  end)

  -- The TM balls' and gifts' flags (4096 on) are past Crystal's 2048, which a
  -- save load drops: kept in the mod's store (src/SavedFlags.lua).
  require(src .. "SavedFlags").install({ id = mod.id or "gleaming_moveset", events = mod.events, save = mod.save },
    { Places.FIRST_EVENT, Places.FIRST_EVENT + 103 })

  -- The lists.  Evolution moves are taught on evolving (src/Movesets.lua).
  Movesets.installEvolution(Patch, require("src.core.gen2.Evolution"), Lists, mode)
  local switcher
  -- The line's moves (src/LineMoves.lua): with either MOVESETS the
  -- player's evolved Pokemon also learn their pre-evolutions' level-up
  -- moves, read from the lists in use; wild and trainer Pokemon keep the
  -- species' list.
  local lineData
  local lineMoves = LineMoves.new(function() return lineData end, function() return true end)
  LineMoves.install(Patch, { Mon = require("src.battle.gen2.Mon"),
    ItemEffects = require("src.core.gen2.ItemEffects"), Breeding = require("src.core.gen2.Breeding") },
    lineMoves)
  mod.events:on("game.ready", function(payload)
    local game = payload and payload.game
    lineData = game and game.data
    Rules.highCritical(game and game.data, Moves)
    switcher = Movesets.new(game and game.data, Lists)
    switcher.apply(mode())
  end)
  mod.events:on("mod.options_changed", function(payload)
    if switcher and payload and payload.mod == "gleaming_moveset" and payload.key == "movesets" then
      switcher.apply(mode())
    end
  end)

  -- Crystal's own moves on modern numbers (PR 4), switched with MOVESETS
  -- like the lists: CRYSTAL gives Crystal's numbers back.
  local modern
  mod.events:on("game.ready", function(payload)
    local game = payload and payload.game
    modern = Modern.new(game and game.data)
    modern.apply(mode())
  end)
  mod.events:on("mod.options_changed", function(payload)
    if modern and payload and payload.mod == "gleaming_moveset" and payload.key == "movesets" then
      modern.apply(mode())
    end
  end)

  -- The egg lists (PR 11, src/EggLists.lua), switched with MOVESETS like
  -- the level-up lists: CRYSTAL gives Crystal's egg moves back.
  local eggs
  mod.events:on("game.ready", function(payload)
    local game = payload and payload.game
    eggs = EggLists.new(game and game.data)
    eggs.apply(mode())
  end)
  mod.events:on("mod.options_changed", function(payload)
    if eggs and payload and payload.mod == "gleaming_moveset" and payload.key == "movesets" then
      eggs.apply(mode())
    end
  end)

  -- Who learns every TM, HM and tutor move (PR 12, src/Machines.lua),
  -- switched with MOVESETS: CRYSTAL gives Crystal's lists back, and the new
  -- TMs keep theirs either way.
  local machines
  mod.events:on("game.ready", function(payload)
    local game = payload and payload.game
    machines = TmItems.new(game and game.data, Machines)
    machines.apply(mode())
  end)
  mod.events:on("mod.options_changed", function(payload)
    if machines and payload and payload.mod == "gleaming_moveset" and payload.key == "movesets" then
      machines.apply(mode())
    end
  end)

  -- Where the TMs are and the tutors (PR 13): the tutors' sheet is drawn
  -- when the engine first loads it; the record, the palette, the places'
  -- people, balls, lines and mart rows go on the game's data when it is
  -- ready.  A tutor's script ends in Places.TEACH, which opens Crystal's
  -- tutor screen (the party, ABLE / NOT ABLE, then the learning) for the
  -- move and answers whether it was taught.
  TutorSprite.install(require("src.render.Assets"), function(...) return love.image.newImageData(...) end)
  local game
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    local data = game and game.data
    if not data then return end
    TutorSprite.apply(data)
    Places.apply(data, TutorSprite.NAME, function(move)
      local def = data.moves and data.moves[move]
      return def and def.name or move
    end, Places.badges(game.save))
    EggTutor.apply(data, TutorSprite.NAME)
  end)
  -- The marts' TMs follow the badges (Places.stock): again on loading a
  -- save and on every map, so a badge won in a gym opens its town's mart.
  local function restock()
    local data = game and game.data
    local marts = data and data.gen2Marts
    if marts then Places.stock(marts.lists, Places.badges(game.save)) end
  end
  mod.events:on("save.loaded", function() pcall(restock) end)
  mod.events:on("save.created", function() pcall(restock) end)
  mod.events:on("map.entered", function() pcall(restock) end)

  -- The calls about the TMs on sale (src/MartCalls.lua): on a step outside,
  -- with nothing else going on, a due call rings once in a save (the told
  -- ones in the mod's save, "told").
  local sinceCall = MartCalls.GAP
  -- Any call (another mod's, Crystal's) restarts the count (src/CallGap.lua).
  local CallGap = require(src .. "CallGap")
  CallGap.install()
  local callGap = CallGap.new()
  local function told()
    local t = mod.save and mod.save:get("told")
    return type(t) == "table" and t or {}
  end
  -- Who says `call`: Cap or Kris (Gleaming Rivals', with their number),
  -- else Elm.
  local function martCaller(call, save)
    local rivals = mod.find and mod.find("gleaming_rivals")
    local rx = rivals and rivals.exports or {}
    local Phone = require("src.core.gen2.Phone")
    local holds = {
      elm = function() return Phone.hasContact(save, MartCalls.ELM) end,
      cap = function() return type(rx.hasNumberOf) == "function" and rx.hasNumberOf("cap") == true end,
      kris = function() return type(rx.hasNumber) == "function" and rx.hasNumber(save) == true end,
    }
    return MartCalls.who(call, function(key) return holds[key] ~= nil and holds[key]() end, {
      cap = rx.CapLaserPhone and rx.CapLaserPhone.INDEX.cap,
      kris = rx.Kris and rx.Kris.PHONE_INDEX,
    })
  end
  local function ringMartCall()
    local world = game and game.world
    local save = game and game.save
    if not (world and world.map and world.vm and save) then return nil, "no world" end
    if world:busy() or world:scriptRunning() or world.queuedScript then return nil, "busy" end
    if game.stack and game.overworld and game.stack:top() ~= game.overworld then return nil, "a screen is open" end
    local okM, Map = pcall(require, "src.world.gen2.Map")
    if not (okM and Map.isOutside(world.map.def or {})) then return nil, "inside" end
    local call = MartCalls.due(Places.badges(save), told())
    if not call then return nil, "no call due" end
    local who = martCaller(call, save)
    sinceCall = 0
    if not who then return nil, "nobody to call" end
    local rows, texts = MartCalls.script(call, who)
    local data = game.data
    data.gen2Text = data.gen2Text or {}
    data.gen2Scripts = data.gen2Scripts or {}
    for k, v in pairs(texts) do data.gen2Text[k] = v end
    local key = MartCalls.KEY .. ":" .. call.id
    data.gen2Scripts[key] = rows
    local t = told()
    t[call.id] = true
    if mod.save then mod.save:set("told", t) end
    return world:receivePhoneCall({ contact = who.contact, scriptKey = key }), who.key
  end
  mod.events:on("world.stepped", function()
    if callGap.rang(game and game.world) then sinceCall = 0 return end
    sinceCall = sinceCall + 1
    if sinceCall < MartCalls.GAP then return end
    local ok, err = pcall(ringMartCall)
    if not ok then print("[gleaming_moveset] a call failed: " .. tostring(err)) end
  end)
  -- The egg-move tutor (src/EggTutor.lua), in the Day-Care's house on
  -- Route 34; the price is Gleaming Comforts' when installed (half with
  -- CASUAL); its moves follow the power rule by the Johto badges.
  local function eggTutor(vm, opts)
    return EggTutor.run({
      game = game, S = require("src.script.gen2.Specials").shared,
      cap = function() return Places.powerCap(Places.johtoCount(Places.badges(game and game.save))) end,
      price = function(n)
        local comforts = mod.find and mod.find("gleaming_comforts")
        local x = comforts and comforts.exports
        return x and x.price and x.price(n) or n
      end,
    }, vm, opts)
  end
  mod.commands:register(EggTutor.TALK, function(ctx)
    eggTutor(ctx and ctx.vm)
    return nil
  end)
  mod.commands:register(Places.TEACH, function(ctx, move)
    local vm = ctx and ctx.vm
    local MoveTutor = require("src.ui.gen2.MoveTutor")
    local def = game and game.data and game.data.moves and game.data.moves[move]
    if not (vm and game and game.stack and def) then
      if vm then vm.scriptVar = 0 end
      return nil
    end
    local done, learned = false, false
    game.stack:push(MoveTutor.new(game, { move = move, moveName = def.name or move,
      onDone = function(ok) done, learned = true, ok and true or false end }))
    while not done do vm:waitFrames(1) end
    vm.scriptVar = learned and 1 or 0
    return nil
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.mode = mode
  exports.Moves = Moves
  exports.Rules = Rules
  exports.MechanicsI = MechanicsI
  exports.Machines = Machines
  exports.Anims = Anims
  exports.Places = Places
  exports.MartCalls = MartCalls
  exports.restock = function() return restock() end
  -- Rings the due call now when the map allows it (the driver's).
  exports.ringMartCall = function() return ringMartCall() end
  -- The full level-up list of `species` ({ level, move } rows): its own
  -- rows and its pre-evolutions' in the lists in use (src/LineMoves.lua).  Gleaming Comforts' RELEARN and
  -- Gleaming Dex's Moves tab read it.
  exports.lineMoves = function(species) return lineMoves.rows(species) end
  -- The egg-move tutor's talk, from another mod's script command
  -- (Gleaming House's Tutor Master: `eggTutor(vm, { price = 0 })`, free).
  exports.eggTutor = eggTutor
  exports.EggTutor = EggTutor
  -- Gleaming House's Tutor Master (docs/dev/polished-tutors-plan.md,
  -- PR 3): his moves in order, each { move, leader, open } for `save`
  -- (src/MasterList.lua: the leader's badge and the power rule).
  exports.MasterList = MasterList
  exports.masterMoves = function(save, data)
    local has = Places.badges(save)
    local record = type(save) == "table" and save.hallOfFame
    local hof = type(record) == "table" and ((tonumber(record.count) or 0) > 0 or record.entered == true)
    local cap = Places.powerCap(Places.johtoCount(has))
    return MasterList.rows(has, hof, function(move) return Places.power(data, move) end, cap)
  end

  -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
  -- development tool, is installed.  Asked when the game is ready, when
  -- every mod has run: no manifest entry names it, so a player's launcher
  -- never lists it.
  mod.events:on("game.ready", function()
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, { Moves = Moves, Machines = Machines,
        TmItems = TmItems, Bag = require("src.inventory.Bag"), EggTutor = EggTutor })
    end
  end)
end
