-- Gleaming Exp: how fast the team grows in Pokemon Crystal
-- (docs/dev/options-plan.md).
--
-- This file only puts the pieces in place:
--   * the options (the mod's own page under START > MODS, as every mod of
--     this repository has it): EXP RATE 100% / 75% / 50% / 25%, read on
--     every payment, so a change counts from the next Pokemon defeated;
--   * the `exp.gain` hook: the amount Crystal pays each Pokemon goes
--     through src/Rate.lua after Crystal (and any mod further in) worked it
--     out.  The line "<MON> gained N EXP. Points!" prints the new amount,
--     since Crystal prints what the hook hands back.  With EXP SHARE PARTY
--     or REDUCED the Pokemon that did not fight get their half or quarter
--     here first (src/Share.lua), then EXP RATE takes its share;
--   * EXP SHARE HELD / PARTY / REDUCED, read on every defeated Pokemon:
--     the `battle.exp_award` hook.  HELD leaves Crystal's award alone; PARTY
--     and REDUCED pay every live Pokemon of the party (src/Share.lua);
--   * LEVEL CAP OFF / ON (src/LevelCap.lua): the cap is worked out once per
--     defeated Pokemon, on the same two hooks: `exp.gain` stops the amount
--     at the cap, `battle.exp_award` pays a Pokemon at the cap silently and
--     says "<MON> is at the level cap!" once a battle.  The Rare Candy's
--     item effect is wrapped to refuse it at the cap.  Red's defeat, which
--     Crystal writes nowhere, is kept in the mod's save data;
--   * the Exp. Candies (docs/dev/candy-plan.md): the CANDY JAR key item and
--     the five sizes it holds (src/Candy.lua), counted in the mod's save
--     data, used from the bag with Crystal's boxes (src/Jar.lua) through
--     the `item.use` hook; LEVEL CAP stops them at the cap;
--   * the debug menu's Exp tab, with gleaming_debug installed (src/Debug.lua).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Rate = require(src .. "Rate")
  local Share = require(src .. "Share")
  local LevelCap = require(src .. "LevelCap")
  local Mon = require("src.battle.gen2.Mon")
  local ItemEffects = require("src.core.gen2.ItemEffects")
  local Patch = require(src .. "Patch")
  local Candy = require(src .. "Candy")
  local Jar = require(src .. "Jar")
  local ListBox = require(src .. "ListBox")
  local JarScreen = require(src .. "JarScreen")

  local game
  mod.events:on("game.ready", function(payload) game = payload and payload.game end)

  local function capOn() return mod.options:get("levelCap") == true end

  -- The leader that sets the cap now for a save ({ class, level }), with
  -- the row ON or not; `data` is the game's data (the trainer table).
  local function leader(save, data)
    return LevelCap.next(save, {
      ace = function(classId) return LevelCap.crystalAce(data, classId) end,
      hallOfFame = LevelCap.hallOfFame(save),
      redBeaten = mod.save:get("redBeaten") == true,
    })
  end
  -- The cap in play: nil with the row OFF or with no leader left.
  local function capFor(save, data)
    if not capOn() then return nil end
    local next = leader(save, data)
    return next and next.level or nil
  end
  local function capNow()
    return game and capFor(game.save, game.data) or nil
  end

  mod.options:define({
    { key = "expRate", type = "choice", label = "EXP RATE", default = Rate.DEFAULT,
      choices = Rate.choices() },
    { key = "expShare", type = "choice", label = "EXP SHARE", default = Share.DEFAULT,
      choices = Share.choices() },
    { key = "levelCap", type = "choice", label = "LEVEL CAP", default = false,
      choices = LevelCap.choices(capNow) },
  })
  for label, line in pairs(Share.TEXT) do mod.content.rom_text:register(label, line) end
  for label, line in pairs(LevelCap.TEXT) do mod.content.rom_text:register(label, line) end

  local function rate() return Rate.normalize(mod.options:get("expRate")) end
  local function share() return Share.normalize(mod.options:get("expShare")) end

  -- The Pokemon being paid as "the rest" right now, and their fraction.
  local bench = setmetatable({}, { __mode = "k" })

  -- The experience a Pokemon's cap level starts at, or nil.
  local function toCap(mon, cap, data)
    local def = data and data.pokemon and data.pokemon[Mon.partySpecies(mon)]
    if not def then return nil end
    return Mon.experienceForLevel(Mon.growthFor(data, def.growthRate), cap)
  end

  -- The cap of the award being paid now (worked out once per defeated
  -- Pokemon), false for none, nil outside an award.
  local awarding

  mod.hooks:wrap("exp.gain", function(nextFn, ctx)
    local amount = nextFn(ctx)
    local mon = ctx and ctx.mon
    local fraction = mon and bench[mon]
    if fraction then amount = Share.cut(amount, fraction) end
    amount = Rate.apply(amount, rate())
    local battle = ctx and ctx.battle
    local cap = awarding
    if cap == nil then cap = battle and capFor(battle.save, battle.data) or false end
    if cap and mon then amount = LevelCap.clamp(amount, mon, cap, toCap(mon, cap, battle and battle.data)) end
    return amount
  end)

  -- "<MON> is at the level cap!", once a battle for each Pokemon.
  local said = setmetatable({}, { __mode = "k" })
  local function sayCapped(battle, mons, cap)
    said[battle] = said[battle] or setmetatable({}, { __mode = "k" })
    for _, mon in ipairs(mons) do
      if LevelCap.at(mon, cap) and (mon.level or 1) < LevelCap.MAX_LEVEL and not said[battle][mon] then
        said[battle][mon] = true
        battle:emit({ kind = "message", text = battle:romText(LevelCap.LABEL, nil, nil, battle:monName(mon)) })
      end
    end
  end

  mod.hooks:wrap("battle.exp_award", function(nextFn, ctx)
    if type(ctx) ~= "table" or not ctx.battle or not ctx.battle.giveExperiencePass then
      return nextFn(ctx)
    end
    local battle = ctx.battle
    local mode = share()
    local cap = capFor(battle.save, battle.data)
    local paid = Share.paid(ctx, mode)
    local anyCapped = false
    for _, mon in ipairs(paid) do
      if LevelCap.at(mon, cap) then anyCapped = true end
    end
    local function capped(mon) return LevelCap.at(mon, cap) end
    awarding = cap or false
    local ok, err = pcall(function()
      if mode == "held" then
        if anyCapped then Share.held(ctx, capped) else nextFn(ctx) end
      else
        Share.award(ctx, mode, bench, cap and capped or nil)
      end
    end)
    awarding = nil
    if not ok then error(err, 0) end
    if anyCapped then sayCapped(battle, paid, cap) end
  end)

  -- The Rare Candy at the cap: refused with the cap's line, and kept.
  -- Its record is found through ItemEffects.recordFor (the engine's own
  -- table, or the item_effects registry merged into the game's data), so
  -- that lookup is wrapped (permission engine_internals; no hook reaches
  -- an item's use on a Pokemon).
  local wrappedCandy = setmetatable({}, { __mode = "k" })
  local function capCandy(record)
    if type(record) ~= "table" or type(record.use) ~= "function" then return record end
    if wrappedCandy[record] then return wrappedCandy[record] end
    local use = record.use
    local wrapped = setmetatable({}, { __index = record })
    wrapped.use = function(ctx)
      local data = ctx and ctx.data
      local g = (ctx and ctx.game) or game
      local cap = g and capFor(g.save, data or g.data)
      if cap and ctx.mon and LevelCap.at(ctx.mon, cap) then
        local def = data and data.pokemon and data.pokemon[Mon.partySpecies(ctx.mon)]
        local name = ctx.mon.nickname or (def and def.name) or "?"
        return { used = false, text = ItemEffects.text(data, LevelCap.LABEL, name) }
      end
      return use(ctx)
    end
    wrappedCandy[record] = wrapped
    return wrapped
  end
  Patch.wrap(ItemEffects, "recordFor", "gleaming_exp.levelCap", function(original, itemId, ...)
    local record = original(itemId, ...)
    if itemId == "RARE_CANDY" then return capCandy(record) end
    return record
  end)

  -- ------------------------------------------------------- the candies

  local function candyItem(template)
    local out = {}
    for k, v in pairs(template or {}) do
      if k ~= "index" and k ~= "source" then out[k] = v end
    end
    out.id, out.name, out.description, out.price = Candy.JAR, Candy.JAR_NAME, Candy.JAR_DESCRIPTION, 0
    out.pocket = "KEY_ITEM"
    out.fieldMenu = "ITEMMENU_PARTY"
    out.battleMenu = "ITEMMENU_NOUSE"
    out.keyItem = true
    out.canToss = false
    out.canSelect = false
    return out
  end
  mod.content.items:register(Candy.JAR, candyItem(mod.content.items:get(Candy.TEMPLATE)))

  local function counts() return Candy.counts(mod.save:get(Candy.KEY)) end
  local function setCounts(list) mod.save:set(Candy.KEY, Candy.counts(list)) end
  local function hasJar(save)
    save = save or (game and game.save)
    local inv = save and save.inventory
    return type(inv) == "table" and (tonumber(inv[Candy.JAR]) or 0) > 0
  end
  local function giveJar(save)
    save = save or (game and game.save)
    if not save or hasJar(save) then return false end
    local Bag = require("src.inventory.Bag")
    return Bag.add(save, Candy.JAR, 1, game and game.data) and true or false
  end

  local function openJar(g)
    g = g or game
    if not (g and g.stack) then return false end
    Jar.open(g, {
      Candy = Candy, ListBox = ListBox, Mon = Mon, ItemEffects = ItemEffects,
      Happiness = require("src.core.gen2.Happiness"),
      counts = counts, setCounts = setCounts,
      cap = function() return capFor(g.save, g.data) end,
      capText = function(name) return ItemEffects.text(g.data, LevelCap.LABEL, name) end,
      JarScreen = JarScreen,
      kit = function()
        local ui = mod.find and mod.find("gleaming_ui")
        local kit = ui and ui.exports
        return kit and kit.Draw and kit or nil
      end,
    })
    return true
  end

  -- The jar from the bag (and from SELECT, were it registered): its own
  -- boxes instead of the engine's dispatch, which has no record for it.
  mod.hooks:wrap("item.use", function(nextFn, g, battle, id, ...)
    if id == Candy.JAR and not battle then
      openJar(g)
      return
    end
    return nextFn(g, battle, id, ...)
  end)

  -- Red beaten: Crystal writes no flag for it, so the mod keeps one.
  mod.events:on("battle.ended", function(payload)
    local b = type(payload) == "table" and payload.battle
    if type(b) == "table" and b.battle then b = b.battle end
    local trainer = type(b) == "table" and b.trainer
    if not trainer or payload.result ~= "win" then return end
    if (trainer.classId or trainer.class) == LevelCap.RED then mod.save:set("redBeaten", true) end
  end)

  -- The debug menu's rows (src/Debug.lua), only when gleaming_debug, a
  -- development tool, is installed.  Asked when the game is ready, when
  -- every mod has run.
  mod.events:on("game.ready", function()
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, {
        Mon = Mon, Rate = Rate, Share = Share, LevelCap = LevelCap,
        rate = rate, share = share, toCap = toCap,
        cap = capNow, on = capOn,
        leader = function() return game and leader(game.save, game.data) end,
        redBeaten = function() return mod.save:get("redBeaten") == true end,
        Candy = Candy, counts = counts, setCounts = setCounts, giveJar = giveJar,
        setRedBeaten = function(v) mod.save:set("redBeaten", v and true or nil) end,
      })
    end
  end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Rate = Rate
  -- EXP RATE as it counts now, a percent (100, 75, 50 or 25).
  exports.rate = rate
  exports.Share = Share
  -- EXP SHARE as it counts now: "held", "party" or "reduced".
  exports.share = share
  exports.LevelCap = LevelCap
  -- LEVEL CAP as it counts now: the level, or nil (the row OFF, or no
  -- leader left).
  exports.cap = capNow
  exports.Candy = Candy
  -- The five sizes in order: { id, short, name, points, price }.
  exports.candies = function() return Candy.SIZES end
  -- Whether the bag holds the CANDY JAR.
  exports.hasJar = hasJar
  -- How many of a size (its id, "EXP_CANDY_S") the jar holds.
  exports.count = function(id)
    local i = Candy.INDEX[id]
    return i and counts()[i] or 0
  end
  -- Gives `n` candies of a size, with the jar first when the bag has none.
  -- Answers how many went in (a size never passes 99) and the lines for a
  -- text box ("<PLAYER> received CANDY JAR.", "... received 3 EXP.CANDY S.").
  exports.giveCandy = function(id, n, save)
    save = save or (game and game.save)
    local i = Candy.INDEX[id]
    if not (i and save) then return 0, {} end
    local lines = {}
    local player = save.player and save.player.name or "PLAYER"
    if giveJar(save) then lines[#lines + 1] = Candy.TEXT.gotJar:format(player) end
    local list = counts()
    local put = Candy.add(list, i, n)
    setCounts(list)
    local size = Candy.SIZES[i]
    if put > 0 then
      lines[#lines + 1] = Candy.TEXT.got:format(player, put > 1 and (put .. " " .. size.name) or size.name)
    else
      lines[#lines + 1] = Candy.TEXT.full
    end
    return put, lines
  end
  -- Opens the jar's party menu (the debug tab, the tests).
  exports.openJar = openJar
end
