-- Gleaming Battle PR 4 in the real game: the debug menu's Battle HUD tab,
-- with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_ui gleaming_battle" \
--     tools/driver.sh mods/gleaming_battle/tests/drivers/debug.lua
--
-- The tab's rows run as the menu runs them: Wild battle (the cards at the
-- menu), Level-up (one hit, then the level-up card), Trainer battle
-- (Falkner).  Shots in SHOT_DIR (battle-debug-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  -- Gleaming Debug is for Crystal only: on Gold and Silver there is nothing to
  -- check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[battle-debug] SKIP Gleaming Debug is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[battle-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[battle-debug] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader.exports.gleaming_battle
  local api = loader.exports.gleaming_debug
  if not ok(exports and api, "both mods loaded") then return finish() end
  ok(exports.debugTab == true, "the Battle HUD tab is registered")
  -- The page again, through a stand-in for the debug menu's addPage.
  local page
  local Debug = require("mods.gleaming_battle.src.Debug")
  Debug.register(setmetatable({ addPage = function(p) page = p return true end }, { __index = api }))
  local rows = {}
  for _, r in ipairs(page and page.rows() or {}) do rows[r.label] = r end
  ok(rows["Wild battle"] and rows["Level-up"] and rows["Trainer battle"], "its three rows")
  -- The rows run from the open menu, whose game the API reads.
  api.Debug.game = game
  local said
  local ctx = { game = game, say = function(t) said = t end, touch = function() end }

  local lead = Mon.new(game.data, "CYNDAQUIL", 14)
  Mon.stampOT(game.save, lead)
  lead.moves = { { id = "TACKLE", pp = 35, maxPp = 35 } }
  game.save.party = { lead }
  game.world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local function battle()
    for _ = 1, 900 do
      local top = game.stack:top()
      if top and top.battle then return top end
      U.wait(1)
    end
  end
  local function toMenu(screen)
    for _ = 1, 1500 do
      if screen.phase == "menu" then return true end
      U.tap(game, "a")
      U.wait(2)
    end
  end
  local function leave(screen)
    if screen.battle and screen.battle.enemy then screen.battle.enemy.hp = 0 end
    for _ = 1, 3000 do
      if game.stack:top() ~= screen then break end
      U.tap(game, "a")
      U.wait(3)
    end
    U.wait(60)
  end

  for _, label in ipairs({ "Wild battle", "Trainer battle" }) do
    said = nil
    rows[label].action(ctx)
    local screen = battle()
    if ok(screen ~= nil, "%s: a battle (%s)", label, tostring(said)) then
      ok(toMenu(screen), "%s: its menu", label)
      U.wait(30)
      U.shot(game, ("%s/battle-debug-%s.png"):format(out, label:gsub(" ", "-"):lower()))
      leave(screen)
    end
  end

  game.save.party[1].hp = game.save.party[1].maxHp
  rows["Level-up"].action(ctx)
  local screen = battle()
  if ok(screen ~= nil, "Level-up: a battle (%s)", tostring(said)) then
    toMenu(screen)
    U.wait(30)
    screen:submit({ kind = "move", move = "TACKLE", index = 1 })
    local seen = false
    for frame = 1, 8000 do
      if game.stack:top() ~= screen then break end
      if screen.phase == "stats-box" then seen = true break end
      if frame % 8 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    ok(seen, "Level-up: one hit, then the stats box")
    U.wait(10)
    local box = exports.levelUpBox(screen)
    ok(box and box.page == "diff", "Level-up: the card with the gains")
    U.shot(game, out .. "/battle-debug-level-up.png")
    leave(screen)
  end
  finish()
end
