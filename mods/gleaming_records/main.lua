-- Gleaming Records: Gleaming Crystal's records for Pokemon Crystal
-- (docs/dev/events-plan.md, gleaming_records).
--
-- This file only puts the pieces in place:
--   * the counters (src/Counters.lua): trainer battles won, wild Pokemon
--     knocked out, Pokemon caught, Eggs hatched, shiny wild Pokemon met and
--     steps walked, kept in the mod's own save data and counted from the
--     day the mod is installed; the play time is the save's own;
--   * the marks (src/Marks.lua): the Hall of Fame, the badges, Red, the
--     Pokedex, the Unown, a shiny caught, the Battle Tower;
--   * the achievements (src/Achievements.lua, src/Prizes.lua): the counters
--     pay Crystal's items at fixed tiers, shown on the map once the world
--     is idle;
--   * the RECORDS and RECORDS 2 pages of the trainer card, after the badge
--     pages (src/CardPage.lua); no hook reaches the card, so it wraps three
--     of the card's functions (src/Patch.lua, permission engine_internals);
--     the idle check for the prizes wraps the world's frame clock;
--   * the exports other mods read and add rows and marks to.
--
-- The counts are heard through public notices (`battle.started`,
-- `battle.ended`, `pokemon.caught`, `egg.hatched`, `world.stepped`).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Counters = require(src .. "Counters")
  local Marks = require(src .. "Marks")
  local Achievements = require(src .. "Achievements")
  local Prizes = require(src .. "Prizes")
  local Completion = require(src .. "Completion")
  local Patch = require(src .. "Patch")
  local World = require("src.world.gen2.World")
  local Bag = require("src.inventory.Bag")

  local game
  mod.events:on("game.ready", function(payload) game = payload and payload.game end)

  -- The store the counts live in: the mod's own save data, one per save
  -- file (nil until a game is up).
  local function store()
    if not (game and game.save) then return nil end
    return mod.save
  end

  Counters.listen(mod.events, store)

  -- Crystal's event flags by name (constants/event_flags.asm, in the
  -- game's data), read off the live world or the save.
  local eventIds = setmetatable({}, { __mode = "k" })
  local function eventFlag(g, name)
    local order = g and g.data and g.data.gen2Constants and g.data.gen2Constants.eventFlagOrder
    if type(order) ~= "table" then return false end
    local ids = eventIds[order]
    if not ids then
      ids = {}
      for i, n in ipairs(order) do ids[n] = i - 1 end
      eventIds[order] = ids
    end
    local id = ids[name]
    local events = g.world and g.world.events
    if id == nil or not (events and events.get) then return false end
    return events:get(id) == true
  end

  -- The marks' env, read when asked.
  local function markEnv(g)
    g = g or game
    local okH, HallOfFame = pcall(require, "src.core.gen2.HallOfFame")
    local s = store()
    return {
      event = function(name) return eventFlag(g, name) end,
      hofEntered = okH and g and g.save and HallOfFame.hasEntered(g.save) or false,
      red = s and s:get(Counters.RED_KEY) == true,
      shinyCaught = Counters.get(s, "shiniesCaught"),
      data = g and g.data,
    }
  end
  local function markRows(g)
    g = g or game
    return Marks.rows(g and g.save, markEnv(g))
  end

  -- The completion's rows, read when asked.
  local function completionRows(g)
    g = g or game
    local s = store()
    local paid, all = 0, 0
    for key, tiers in pairs(Achievements.TIERS) do
      all = all + #tiers
      paid = paid + math.min(#tiers, Achievements.paid(s, key))
    end
    local events = g and g.world and g.world.events
    return Completion.rows(g and g.save, {
      data = g and g.data,
      flag = function(id) return events and events.get and events:get(id) == true or false end,
      marks = markRows(g),
      prizes = { paid, all },
    })
  end

  local CardPage = require(src .. "CardPage")
  CardPage.install(require("src.ui.gen2.TrainerCard"), require("src.ui.gen2.Chrome"), Patch, {
    { caption = "RECORDS", rows = function() return CardPage.list(Counters.rows(store(), game and game.save)) end },
    { caption = "RECORDS 2", rows = function(card) return CardPage.marks(markRows(card and card.game)) end },
    {
      caption = "COMPLETION",
      rows = function(card) return CardPage.counts(completionRows(card and card.game)) end,
      percent = function(card) return Completion.total(completionRows(card and card.game)) end,
    },
  })

  -- The achievements: on every frame of the world, once idle, the tiers due.
  local showing = false
  local function itemName(id)
    local def = game and game.data and game.data.items and game.data.items[id]
    return def and def.name or id
  end
  local function give(id, n)
    local save, data = game.save, game.data
    if Bag.add(save, id, n, data) then return true end
    Bag.pcAdd(save, id, n, data)
    return false
  end
  Patch.wrap(World, "tickFrameClocks", "gleaming_records.prizes", function(original, self, ...)
    local r = original(self, ...)
    local s = store()
    if not showing and s and game.world == self and game.phase == "play" and Prizes.idle(game) then
      local tier = Achievements.due(s, function(key) return Counters.get(s, key) end)[1]
      if tier then
        showing = true
        Achievements.markPaid(s, tier.key, tier.index)
        local player = game.save.player and game.save.player.name or "PLAYER"
        Prizes.show(self, tier, Achievements, itemName, player, give, function() showing = false end)
      end
    end
    return r
  end)
  mod.events:on("save.loaded", function() showing = false end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Counters = Counters
  exports.Marks = Marks
  exports.Achievements = Achievements
  exports.Completion = Completion
  -- An own counter's value now (0 when nothing was counted yet).
  exports.get = function(key) return Counters.get(store(), key) end
  -- Every row, in the page's order: { key, label, value } (value as text).
  exports.rows = function() return Counters.rows(store(), game and game.save) end
  -- Another mod's row: { key, label, value = function(save) -> text,
  -- after = an own key or nil }.  True when added.
  exports.register = Counters.register
  -- Every mark, in the page's order: { key, label, met } (done = met too).
  exports.marks = function() return markRows() end
  -- Another mod's mark: { key, label, met = function(save) -> bool,
  -- after = a mark's key or nil }.  True when added.
  exports.addMark = Marks.register
  exports.registerMark = Marks.register
  -- The completion: { rows = { { key, label, have, all, done } }, total }
  -- (total 0 to 100).
  exports.completion = function()
    local rows = completionRows()
    for _, r in ipairs(rows) do r.done = r.all > 0 and r.have >= r.all end
    return { rows = rows, total = Completion.total(rows) }
  end
  -- Another mod's completion row: { key, label, count = function(save) ->
  -- have, all, after = a row's key or nil }.  True when added.
  exports.addCompletion = Completion.register
  -- A counter's next tier not paid yet: { at, items }, or nil when every
  -- tier is paid (or the counter has none).
  exports.tier = function(key)
    local tiers = Achievements.TIERS[key]
    if not tiers then return nil end
    local t = tiers[Achievements.paid(store(), key) + 1]
    return t and { at = t.at, items = t.items } or nil
  end
end
