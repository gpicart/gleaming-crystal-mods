-- Gleaming Difficulty: Hard and Ultra for Pokemon Crystal
-- (docs/dev/ai-scaling-difficulty-plan.md, gleaming_difficulty).
--
-- This file only puts the pieces in place:
--   * the DIFFICULTY option (NORMAL / HARD / ULTRA), read when each team is
--     built and each battle asks, so a change counts from the next battle;
--   * the `trainer.party` hook: a boss's team is trained as src/Difficulty.lua
--     says, after any level scaling (it wraps further out than
--     gleaming_scaling, so it trains the team at its raised level);
--   * on Hard and Ultra every trainer plays with gleaming_ai's SHARP.
--
-- Needs gleaming_ai and gleaming_evs (their `exports`, looked up when they
-- are first used).  Optional: gleaming_split (a move's category, for the
-- side a spread follows).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Difficulty = require(src .. "Difficulty")
  local Teams = require(src .. "Teams")
  Teams.init(src)
  local Legal = require(src .. "Legal")

  mod.options:define({
    { key = "difficulty", type = "choice", label = "DIFFICULTY", default = Difficulty.DEFAULT,
      choices = { { "NORMAL", Difficulty.NORMAL }, { "HARD", Difficulty.HARD }, { "ULTRA", Difficulty.ULTRA } } },
  })
  local function difficulty() return Difficulty.normalize(mod.options:get("difficulty")) end

  local game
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

  -- Further out than gleaming_scaling (default priority 0): its raise and
  -- evolutions come first.
  Difficulty.PRIORITY = 10
  mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
    party = nextFn(classId, memberId, party)
    local data = game and game.data
    local evs = exportsOf("gleaming_evs")
    if not (data and evs and evs.set and type(party) == "table") then return party end
    if Difficulty.isBoss(classId) and not Difficulty.untouched(memberId)
      and Difficulty.share(difficulty(), Difficulty.badges(game.save)) > 0 then
      Teams.apply(memberId, party, {
        data = data,
        Mon = require("src.battle.gen2.Mon"),
        line = function(species) return Legal.line(data.pokemon, species) end,
      })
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
    return party
  end, Difficulty.PRIORITY)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Difficulty = Difficulty
  exports.LEVELS = { NORMAL = Difficulty.NORMAL, HARD = Difficulty.HARD, ULTRA = Difficulty.ULTRA }
  -- The option as it stands now.
  exports.difficulty = difficulty
  exports.isBoss = Difficulty.isBoss
  -- Is a move legal for a species at a level (src/Legal.lua)?
  exports.Legal = require(src .. "Legal")
  -- The share of the full spread (thirds) a boss gets now.
  exports.share = function()
    return Difficulty.share(difficulty(), Difficulty.badges(game and game.save))
  end
end
