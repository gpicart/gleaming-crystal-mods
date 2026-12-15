-- Gleaming Difficulty: Hard and Ultra for Pokemon Crystal
-- (docs/dev/ai-scaling-difficulty-plan.md, gleaming_difficulty).
--
-- This file only puts the pieces in place:
--   * the DIFFICULTY option (NORMAL / HARD / ULTRA), read when each team is
--     built and each battle asks, so a change counts from the next battle;
--   * the `trainer.party` hook: a boss's team is trained as src/Difficulty.lua
--     says, after any level scaling (it wraps further out than
--     gleaming_scaling, so it trains the team at its raised level);
--   * on Hard and Ultra every trainer plays with gleaming_ai's SHARP;
--   * on Ultra every boss brings six (src/teams/ultra.lua) and, with
--     gleaming_scaling installed, its bosses are always raised;
--   * on Hard and Ultra an ordinary trainer's team (src/Trainers.lua, PR 2)
--     evolves by level, a short one gets company, and its Pokemon get
--     better moves and held items, and with Gleaming EVs their EVs (a
--     third up to three badges, two thirds to five, all from the sixth;
--     all on Ultra).
--
--   * with gleaming_moveset installed (MOVESETS on GLEAMING) the written
--     boss teams take its moves (src/teams/moveset.lua, PR 6);
--   * with gleaming_natures installed, on HARD and ULTRA, every trainer's
--     Pokemon gets a nature that fits its spread (bosses from the first
--     battle, ordinary trainers from three badges)
--     (src/Difficulty.lua);
--   * on Hard and Ultra the marts sell battle items by badges
--     (src/Marts.lua; the newer ones with gleaming_items installed), and
--     at six badges Laser (Gleaming Rivals) or Elm phones about them
--     (src/MartCall.lua);
--   * on HARD and ULTRA every boss carries heals in its bag, by its team's
--     top level and the player's badges (src/Bag.lua,
--     docs/dev/boss-bags-plan.md);
--   * the debug menu's Difficulty tab when gleaming_debug is installed.
--
-- Needs gleaming_ai and gleaming_evs (their `exports`, looked up when they
-- are first used).  Optional: gleaming_split (a move's category, for the
-- side a spread follows), gleaming_moveset, gleaming_scaling, gleaming_debug.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Difficulty = require(src .. "Difficulty")
  local Trainers = require(src .. "Trainers")
  local Mon = require("src.battle.gen2.Mon")
  local Teams = require(src .. "Teams")
  local Bag = require(src .. "Bag")
  -- Classes that bring their own bag per battle (gleaming_rivals adds Cap
  -- and Laser in its `ready`): the same table as Bag's.
  Difficulty.OWN_BAG_CLASSES = Bag.OWN_BAG_CLASSES
  Teams.register(require(src .. "teams.johto"))
  Teams.register(require(src .. "teams.league"))
  Teams.registerExtras(require(src .. "teams.ultra"))
  Teams.registerMoveset(require(src .. "teams.moveset"))
  Teams.registerAbilities(require(src .. "teams.abilities"))

  mod.options:define({
    { key = "difficulty", type = "choice", label = "DIFFICULTY", default = Difficulty.DEFAULT,
      choices = { { "NORMAL", Difficulty.NORMAL }, { "HARD", Difficulty.HARD }, { "ULTRA", Difficulty.ULTRA } } },
  })
  local function difficulty() return Difficulty.normalize(mod.options:get("difficulty")) end

  local game
  local ordinary, movesetOn, natures
  mod.events:on("game.ready", function(payload) game = payload and payload.game end)

  local function exportsOf(id)
    local found = mod.find and mod.find(id)
    return found and found.exports or nil
  end

  -- SHARP on Hard and Ultra, asked once gleaming_ai is there (it is a
  -- dependency, so it ran first; asked again at game.ready in case).
  local asked = false
  local function askSharp()
    if asked then return end
    local ai = exportsOf("gleaming_ai")
    if not (ai and ai.request) then return end
    local sharp = ai.LEVELS and ai.LEVELS.SHARP or "sharp"
    ai.request(function()
      if Difficulty.raised(difficulty()) then return sharp end
      return nil
    end)
    asked = true
  end
  askSharp()
  mod.events:on("game.ready", askSharp)

  -- HARD and ULTRA: battle items on the marts' shelves by badges
  -- (src/Marts.lua), added each time a mart opens.
  local Marts = require(src .. "Marts")
  local Patch = require(src .. "Patch")
  local okMart, MartMenu = pcall(require, "src.ui.gen2.MartMenu")
  if okMart and type(MartMenu) == "table" then
    local function has(id) return mod.find ~= nil and mod.find(id) ~= nil end
    Patch.wrap(MartMenu, "buildEntries", "gleaming_difficulty.marts", function(original, self, ...)
      local a, b, c = original(self, ...)
      if Difficulty.raised(difficulty()) then
        Marts.extend(self, Difficulty.badges(self.save or (game and game.save)), has)
      end
      return a, b, c
    end)
    -- A booster bought at Marts.BOOSTER_PRICE sells for half of that, not
    -- half of Crystal's price (Charcoal would pay 4900 for 1000).
    Patch.wrap(MartMenu, "offerToSell", "gleaming_difficulty.sell", function(original, self, itemId, ...)
      local a, b, c = original(self, itemId, ...)
      local q = self.qtyItem
      if Difficulty.raised(difficulty()) and self.phase == "sellQuantity" and type(q) == "table" and q.id == itemId then
        q.price = Marts.sellPrice(itemId, self.items and self.items[itemId])
      end
      return a, b, c
    end)
  end

  -- The call about the strongest items (src/MartCall.lua): on a step
  -- outside, with nothing else going on, once in a save.
  local MartCall = require(src .. "MartCall")
  local sinceCall = MartCall.GAP
  -- Any call (another mod's, Crystal's) restarts the count (src/CallGap.lua).
  local CallGap = require(src .. "CallGap")
  CallGap.install()
  local callGap = CallGap.new()
  local function told()
    local t = mod.save and mod.save:get("told")
    return type(t) == "table" and t or {}
  end
  -- Laser (Gleaming Rivals, with his number), else Elm.
  local function caller(save)
    local rx = exportsOf("gleaming_rivals") or {}
    local Phone = require("src.core.gen2.Phone")
    local index = rx.CapLaserPhone and rx.CapLaserPhone.INDEX and rx.CapLaserPhone.INDEX.laser
    return MartCall.who(function(key)
      if key == "laser" then return type(rx.hasNumberOf) == "function" and rx.hasNumberOf("laser") == true end
      return Phone.hasContact(save, MartCall.ELM) == true
    end, index)
  end
  local function ringMartCall()
    local world = game and game.world
    local save = game and game.save
    if not (world and world.map and world.vm and save) then return nil, "no world" end
    if not MartCall.due(Difficulty.raised(difficulty()), Difficulty.badges(save),
        mod.find ~= nil and mod.find("gleaming_items") ~= nil, told()) then
      return nil, "no call due"
    end
    if world:busy() or world:scriptRunning() or world.queuedScript then return nil, "busy" end
    if game.stack and game.overworld and game.stack:top() ~= game.overworld then return nil, "a screen is open" end
    local okM, Map = pcall(require, "src.world.gen2.Map")
    if not (okM and Map.isOutside(world.map.def or {})) then return nil, "inside" end
    local who = caller(save)
    sinceCall = 0
    if not who then return nil, "nobody to call" end
    local rows, texts = MartCall.script(who)
    local data = game.data
    data.gen2Text = data.gen2Text or {}
    data.gen2Scripts = data.gen2Scripts or {}
    for k, v in pairs(texts) do data.gen2Text[k] = v end
    local key = MartCall.KEY .. ":" .. MartCall.ID
    data.gen2Scripts[key] = rows
    local t = told()
    t[MartCall.ID] = true
    if mod.save then mod.save:set("told", t) end
    return world:receivePhoneCall({ contact = who.contact, scriptKey = key }), who.key
  end
  mod.events:on("world.stepped", function()
    if callGap.rang(game and game.world) then sinceCall = 0 return end
    sinceCall = sinceCall + 1
    if sinceCall < MartCall.GAP then return end
    local ok, err = pcall(ringMartCall)
    if not ok then print("[gleaming_difficulty] a call failed: " .. tostring(err)) end
  end)

  -- ULTRA with gleaming_scaling installed: the bosses always at its
  -- reference + 2, whatever LEVEL SCALING says (PR 5).  Asked once, from
  -- game.ready: scaling is optional, so it may load after this mod.
  local askedScaling = false
  local function askScaling()
    if askedScaling then return end
    local scaling = exportsOf("gleaming_scaling")
    if not (scaling and scaling.request) then return end
    scaling.request(function()
      if difficulty() == Difficulty.ULTRA then return Difficulty.ULTRA_SCALING end
      return nil
    end)
    askedScaling = true
  end
  askScaling()
  mod.events:on("game.ready", askScaling)

  -- A move's category: gleaming_split's when it is installed and on, else
  -- Crystal's, by the move's type.
  local function categoryOf(id, def)
    local split = exportsOf("gleaming_split")
    if split and split.categoryOf and (not split.enabled or split.enabled()) then
      local cat = split.categoryOf(id, def.type, game and game.data and game.data.type_chart
        and game.data.type_chart.types)
      if cat then return cat end
    end
    local types = game and game.data and game.data.type_chart and game.data.type_chart.types
    local record = types and types[def.type]
    return record and record.category or nil
  end

  -- A Pokemon at a new species (same level): its experience, the level's
  -- moves unless the trainer was given its own, its stats.
  local function rebuild(data, mon, species, level, keepMoves)
    local def = data.pokemon and data.pokemon[species]
    if not def then return end
    mon.species = species
    mon.level = level
    mon.experience = Mon.experienceForLevel(Mon.growthFor(data, def.growthRate), level)
    if not keepMoves then mon.moves = Mon.movesAtLevel(def, level, data.moves) end
    mon.hp = nil
    Mon.refreshStats(mon, data)
  end

  -- An ordinary trainer's team on Hard and Ultra (src/Trainers.lua).
  function ordinary(data, classId, memberId, party)
    local world = game and game.world
    local evs = exportsOf("gleaming_evs")
    Trainers.team(classId, memberId, party, {
      difficulty = difficulty(),
      badges = Difficulty.badges(game.save),
      data = data,
      mapId = world and world.map and world.map.id,
      categoryOf = categoryOf,
      statsAt = function(mon, species, level)
        local def = data.pokemon[species]
        return def and def.baseStats and Mon.stats(def.baseStats, mon.dvs, level, mon.statExp)
      end,
      newMon = function(species, level)
        -- Crystal's DVs for a trainer's Pokemon (Trainers.party).
        return Mon.new(data, species, level, { dvs = { attack = 9, defense = 8, speed = 8, special = 8 } })
      end,
      rebuild = function(mon, species, level, keepMoves) rebuild(data, mon, species, level, keepMoves) end,
      restat = function(mon) mon.hp = nil Mon.refreshStats(mon, data) end,
      setEvs = evs and evs.set and function(mon, spread, first) evs.set(mon, spread, first, data) end,
    })
  end

  -- With Gleaming Natures installed, on HARD and ULTRA (a boss's team from
  -- the first battle, an ordinary trainer's from three badges): a nature
  -- for every Pokemon of the team that has none, by its side and spread
  -- (Difficulty.natureFor).  Last, once moves and EVs are final.
  function natures(data, classId, memberId, party)
    local x = exportsOf("gleaming_natures")
    if not x then return end
    local boss = Difficulty.isBoss(classId)
    if not Difficulty.naturesOn(difficulty(), Difficulty.badges(game and game.save), memberId, boss) then return end
    Difficulty.giveNatures(party, {
      natures = x, data = data, categoryOf = categoryOf, moves = data.moves,
      base = function(species)
        local def = data.pokemon and data.pokemon[species]
        return def and def.baseStats
      end,
    })
  end

  -- gleaming_moveset installed with MOVESETS on GLEAMING: the bosses'
  -- written teams take src/teams/moveset.lua's moves (PR 6).
  function movesetOn()
    local moveset = exportsOf("gleaming_moveset")
    if not (moveset and moveset.mode) then return false end
    return moveset.mode() ~= "CRYSTAL"
  end

  -- Further out than gleaming_scaling (default priority 0): its raise and
  -- evolutions come first.
  Difficulty.PRIORITY = 10
  mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
    party = nextFn(classId, memberId, party)
    local data = game and game.data
    if not (data and type(party) == "table") then return party end
    if not Difficulty.isBoss(classId) then
      ordinary(data, classId, memberId, party)
      natures(data, classId, memberId, party)
      return party
    end
    local evs = exportsOf("gleaming_evs")
    if not (evs and evs.set) then return party end
    -- A boss's own team (src/Teams.lua, PRs 3 and 4) on Hard and Ultra.
    if Difficulty.raised(difficulty()) and not Difficulty.untouched(memberId) then
      local env = {
        pokemon = data.pokemon,
        moveset = movesetOn(),
        seen = {},
        build = function(species, level, moves, item)
          local list = {}
          for _, id in ipairs(moves or {}) do
            local def = data.moves and data.moves[id]
            list[#list + 1] = { id = id, pp = def and def.pp or 0, maxPp = def and def.pp or 0 }
          end
          return Mon.new(data, species, level, { moves = list, item = item,
            dvs = { attack = 9, defense = 8, speed = 8, special = 8 } })
        end,
      }
      Teams.apply(memberId, party, env)
      -- ULTRA: six Pokemon (src/teams/ultra.lua, PR 5); HARD: Polished's
      -- team size, the extra rows marked `hard`.
      if difficulty() == Difficulty.ULTRA then
        Teams.fill(memberId, party, env)
      else
        Teams.fill(memberId, party, env, true)
      end
      -- Their abilities (src/teams/abilities.lua), with Gleaming Abilities.
      Teams.giveAbilities(party, exportsOf("gleaming_abilities"))
    end
    Difficulty.trainTeam(classId, memberId, party, {
      difficulty = difficulty(),
      badges = Difficulty.badges(game.save),
      base = function(species)
        local def = data.pokemon and data.pokemon[species]
        return def and def.baseStats
      end,
      categoryOf = categoryOf,
      moves = data.moves,
      setEvs = function(mon, spread, first) evs.set(mon, spread, first, data) end,
    })
    natures(data, classId, memberId, party)
    return party
  end, Difficulty.PRIORITY)

  -- The bosses' bags (src/Bag.lua): when the battle opens, once the team
  -- is final, the battle's own `trainer.items` gets its heals.
  local bagDeps = {
    difficulty = difficulty,
    badges = function() return Difficulty.badges(game and game.save) end,
    isBoss = Difficulty.isBoss,
    untouched = Difficulty.untouched,
  }
  mod.events:on("battle.started", function(payload) Bag.onBattle(payload, bagDeps) end)

  -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
  -- development tool, is installed.  Asked when the game is ready, when
  -- every mod has run: no manifest entry names it, so a player's launcher
  -- never lists it.
  mod.events:on("game.ready", function()
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, {
        Trainers = require("src.world.gen2.Trainers"),
        Runtime = require("src.mods.Runtime"),
        isBoss = Difficulty.isBoss,
        badges = function() return Difficulty.badges(game and game.save) end,
        share = function() return Difficulty.share(difficulty(), Difficulty.badges(game and game.save)) end,
        movesetOn = movesetOn,
        -- The bag the battle would bring with a built team.
        bag = function(classId, memberId, party)
          local classes = game and game.data and game.data.trainers and game.data.trainers.classes
          local rec = classes and classes[classId]
          local items = {}
          for i, id in ipairs(rec and rec.items or {}) do items[i] = id end
          Bag.onBattle({ kind = "trainer", battle = { enemyParty = party },
            trainer = { classId = classId, memberId = memberId, items = items } }, bagDeps)
          return items
        end,
      })
    end
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Difficulty = Difficulty
  -- Rings the battle items call now when the map allows it (the driver's).
  exports.ringMartCall = function() return ringMartCall() end
  exports.LEVELS = { NORMAL = Difficulty.NORMAL, HARD = Difficulty.HARD, ULTRA = Difficulty.ULTRA }
  -- The option as it stands now.
  exports.difficulty = difficulty
  exports.isBoss = Difficulty.isBoss
  -- The bosses' bag rules (src/Bag.lua); Bag.OWN_BAG_CLASSES is
  -- Difficulty.OWN_BAG_CLASSES.
  exports.Bag = Bag
  exports.OWN_BAG_CLASSES = Bag.OWN_BAG_CLASSES
  exports.Trainers = Trainers
  -- Is a move legal for a species at a level (src/Legal.lua)?
  exports.Legal = require(src .. "Legal")
  -- The hand-written boss teams and the early bosses' stages (src/Teams.lua).
  exports.Teams = Teams
  -- Are the bosses on gleaming_moveset's moves now (src/teams/moveset.lua)?
  exports.movesetOn = function() return movesetOn() end
  -- The share of the full spread (thirds) a boss gets now.
  exports.share = function()
    return Difficulty.share(difficulty(), Difficulty.badges(game and game.save))
  end
end
