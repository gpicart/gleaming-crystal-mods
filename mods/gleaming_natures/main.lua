-- Gleaming Natures: the modern games' natures for Pokemon Crystal
-- (docs/dev/natures-plan.md).  Installing the mod is the switch: no option.
--
-- This file only puts the pieces in place:
--   * the 25 natures and where they are kept, inside the `dvs` table
--     (src/Natures.lua);
--   * the stats formula applies them (src/Stats.lua);
--   * new Pokemon roll one, and an Egg whose species another mod changes
--     keeps its own (src/Roll.lua);
--   * the player's Pokemon from before the mod get one from their DVs and
--     trainer ID when a save is loaded or written (src/Saves.lua);
--   * the mint tea lady in Goldenrod's Flower Shop (src/Tea.lua);
--   * the exports other mods use: NAMES, STATS, get, set, effect, pick,
--     hasNature, tea.
--
-- The wraps on the engine are put on at `game.ready`, when every mod has
-- loaded, so that they sit outside Gleaming IVs' and Gleaming EVs' own
-- (src/Stats.lua says why).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Natures = require(src .. "Natures")
  local Patch = require(src .. "Patch")
  local Saves = require(src .. "Saves")
  local Roll = require(src .. "Roll")
  local Mon = require("src.battle.gen2.Mon")

  local game
  local function dataOf() return game and game.data end

  local installed = false
  local function install()
    if installed then return end
    installed = true
    require(src .. "Stats").install(Patch, Mon, Natures)
    Roll.install({ Natures = Natures, Mon = Mon, Patch = Patch, Gift = require("src.core.gen2.Gift") })
  end

  local Tea = require(src .. "Tea")

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    install()
    if game and game.data then Tea.apply(game.data) end
  end)
  mod.events:on("save.loaded", function(payload)
    install()
    Saves.stampAll(Natures, Mon, payload and payload.save, dataOf())
  end)
  mod.events:on("save.writing", function(payload)
    install()
    Saves.stampAll(Natures, Mon, payload and payload.save, dataOf())
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.NAMES = Natures.NAMES
  exports.STATS = Natures.STATS

  -- Whether a `dvs` table carries a nature.
  exports.hasNature = function(dvs) return Natures.has(dvs) end

  -- A Pokemon's nature, by name ("Adamant").  One of the player's without
  -- one (it has an original trainer) gets it first, from its DVs and
  -- trainer ID (src/Saves.lua).  Nil for a Pokemon that has none and is no
  -- one's (an enemy trainer's, the Battle Tower's): it is neutral.
  exports.get = function(mon, data)
    if type(mon) ~= "table" or type(mon.dvs) ~= "table" then return nil end
    if not Natures.has(mon.dvs) and mon.otId ~= nil then
      Saves.stamp(Natures, Mon, mon, data or dataOf())
    end
    return Natures.name(mon.dvs)
  end

  -- Writes a nature by name, any case, and works the stats out again.
  -- Whatever else the Pokemon's table holds is kept.  Answers the name
  -- written, or nil when `name` is not a nature.
  exports.set = function(mon, name, data)
    local up, down = Natures.indexes(name)
    if type(mon) ~= "table" or up == nil then return nil end
    if type(mon.dvs) ~= "table" then mon.dvs = {} end
    Natures.write(mon.dvs, up, down)
    data = data or dataOf()
    if data then
      local hp = mon.hp
      Mon.refreshStats(mon, data)
      if mon.isEgg then mon.hp = hp end
    end
    return Natures.name(mon.dvs)
  end

  -- The stat a nature raises and the stat it lowers (STATS keys); nil, nil
  -- for a neutral nature or a name that is not one.
  exports.effect = function(name) return Natures.effect(name) end

  -- The name that raises `up` and lowers `down` (STATS keys); the same stat
  -- twice gives the neutral nature of that row.
  exports.pick = function(up, down) return Natures.pick(up, down) end

  -- The mint tea's talk (src/Tea.lua), from a script's mod command inside an
  -- open text box; the price is Gleaming Comforts' when installed (half with
  -- CASUAL).  opts: lines (lines in place of the lady's, by Tea.TEXT key),
  -- price (another base).  Gleaming House's trainer runs it as MINT TEA.
  local function tea(vm, opts)
    return Tea.run({
      game = game, S = require("src.script.gen2.Specials").shared,
      price = function(n)
        local comforts = mod.find and mod.find("gleaming_comforts")
        local x = comforts and comforts.exports
        return x and x.price and x.price(n) or n
      end,
      get = function(mon) return exports.get(mon) end,
      set = function(mon, name) return exports.set(mon, name) end,
      sfx = function(name)
        local w = game and game.world
        if w and w.playSfxNamed then pcall(w.playSfxNamed, w, name) end
      end,
    }, vm, opts)
  end
  mod.commands:register(Tea.TALK, function(ctx)
    tea(ctx and ctx.vm)
    return nil
  end)
  exports.tea = tea
  exports.Tea = Tea
end
