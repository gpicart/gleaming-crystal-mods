-- Gleaming UI MENUS (docs/dev/screens-rest-plan.md, PR 1) in the real game:
-- the box menus pushed one by one over the overworld, shot with MENUS
-- CRYSTAL and GLEAMING, and the highlight counted.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui" \
--     tools/driver.sh mods/gleaming_ui/tests/drivers/menus.lua
--
-- On Gold (VERSION=gold) Buena's and the Battle Tower's are left out: Gold
-- has neither.
--
-- Shots in SHOT_DIR (menus-<screen>-<crystal|gleaming>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[menus] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[menus] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local ui = game.mods and game.mods.exports and game.mods.exports.gleaming_ui
  if not ok(ui and ui.KIT == 2 and ui.ListBox and ui.Menus, "the kit is exported, version 2") then return finish() end
  if not game.save then U.newGame(game) U.wait(60) end
  local world = game.world
  world:warpToMapId("GOLDENROD_DEPT_STORE_6F", 3, 4, "up")
  U.wait(60)
  local save = game.save
  save.party = save.party or {}
  if #save.party == 0 then world:givePoke(game.data.pokemon.CYNDAQUIL.index, 12, 0) end
  game.mods.modOptions = game.mods.modOptions or {}
  game.mods.modOptions.gleaming_ui = game.mods.modOptions.gleaming_ui or {}
  local opts = game.mods.modOptions.gleaming_ui
  local Menus = ui.Menus
  local okV, GameVersion = pcall(require, "src.core.GameVersion")
  local crystal = not (okV and GameVersion.get and GameVersion.get() ~= "crystal")

  -- `make()` answers a list of screens to push (bottom first); shot in both
  -- looks, then popped.
  local function screen(name, make, before)
    for _, look in ipairs({ "crystal", "gleaming" }) do
      opts.menus = look
      local base = game.stack:top()
      local pushed = make()
      for _, s in ipairs(pushed) do game.stack:push(s) end
      U.wait(4)
      if before then before(pushed[#pushed]) end
      U.wait(2)
      local n = Menus.highlights or 0
      U.still(game, ("%s/menus-%s-%s.png"):format(out, name, look))
      local lit = (Menus.highlights or 0) > n
      if name == "battle-tower" then
        -- A one-row picker with no arrow: drawn as it came.
        ok(not lit, "%s: no arrow, no highlight", name)
      elseif look == "gleaming" then ok(lit, "%s: the highlight is drawn", name)
      else ok(not lit, "%s: CRYSTAL draws no highlight", name) end
      for _ = 1, 10 do
        if game.stack:top() == base then break end
        game.stack:pop()
      end
      U.wait(2)
    end
  end
  local TextBox = require("src.render.TextBox")
  local function say(text) return TextBox.new(game, text, nil, { instant = true, stay = {} }) end

  local ScriptMenu = require("src.ui.gen2.ScriptMenu")
  screen("script", function()
    return { say("A vending machine!\nHere's the menu."), ScriptMenu.new(game, {
      header = { left = 0, top = 2, right = 19, bottom = 11, dataFlags = 0x80, cursor = 1,
        items = { "FRESH WATER  ¥200", "SODA POP     ¥300", "LEMONADE     ¥350", "CANCEL" } },
      onChoose = function() end }) }
  end, function(m) m.row = 2 end)

  local CenterPcMenu = require("src.ui.gen2.CenterPcMenu")
  screen("center-pc", function()
    local m = CenterPcMenu.new(game, {})
    m.message, m.booted = nil, true
    return { m }
  end)

  local PcMenu = require("src.ui.gen2.PcMenu")
  screen("bills-pc", function() return { PcMenu.new(game, { bills = true }) } end, function(m) m.index = 2 end)

  local ItemPcMenu = require("src.ui.gen2.ItemPcMenu")
  screen("item-pc", function() return { ItemPcMenu.new(game, {}) } end)

  local HeldItemMenu = require("src.ui.gen2.HeldItemMenu")
  screen("give-take", function() return { HeldItemMenu.new(game, { slot = 1 }) } end)

  local BuenaPassword = require("src.ui.gen2.BuenaPassword")
  if crystal then screen("buena", function()
    return { BuenaPassword.new(game, { words = { "CYNDAQUIL", "TOTODILE", "CHIKORITA" }, width = 10 }) }
  end)

  local BattleTowerMenu = require("src.ui.gen2.BattleTowerMenu")
  screen("battle-tower", function() return { BattleTowerMenu.new(game, {}) } end)
  end

  local ListBox = ui.ListBox
  screen("listbox", function()
    return { say("Which upgrade would\nyou like?"), ListBox.new(game, {
      labels = { "RECORD PLAYER", "BIG GARDEN", "BASEMENT", "PKMN PEN", "CANCEL" },
      money = function() return 12000 end, onDone = function() end }) }
  end, function(m) m.list:move(1) end)


  opts.menus = "gleaming"
  -- The labels.
  local label = Menus.label("WITHDRAW PKMN", 20)
  ok(label == "Withdraw Pokémon", "PKMN is Pokémon where it fits (%s)", label)
  finish()
end
