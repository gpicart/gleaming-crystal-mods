-- Gleaming Exp's Candy Jar in Gleaming's look (docs/dev/candy-plan.md,
-- pull request 2), on Crystal from the player's own ROM, with Gleaming UI.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_exp gleaming_ui" \
--     tools/driver.sh mods/gleaming_exp/tests/drivers/jarscreen.lua
--
-- Checks: with FRAME GLEAMING, picking a Pokemon opens the jar's screen
-- (not PR 1's boxes), the cursor on the first size there is; an empty size
-- says so in the footer and goes back to the list; the count on the card
-- (up one, right ten, never past what fits); the footer's level preview;
-- YES/NO in the dialogue box; five S take a Cyndaquil 12 to 19, it learns
-- and evolves; FRAME CRYSTAL gives PR 1's boxes back.  Screenshots in
-- SHOT_DIR (jar-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Runtime = require("src.mods.Runtime")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[jar] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[jar] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end
  local function tapWait(btn, n)
    U.tap(game, btn)
    U.wait(n or 8)
  end

  U.wait(60)
  local loader = game.mods
  local x = loader.exports and loader.exports.gleaming_exp
  local ui = loader.mods.gleaming_ui
  if not ok(x and ui and ui.state == "loaded", "gleaming_exp and gleaming_ui loaded") then return finish() end
  local data, save = game.data, game.save
  game.world:warpToMapId("NEW_BARK_TOWN", 6, 4, "down")
  U.wait(90)
  local fieldTop = top()
  local mon = Mon.new(data, "CYNDAQUIL", 12)
  Mon.stampOT(save, mon)
  save.party = { mon }
  local growth = Mon.growthFor(data, data.pokemon.CYNDAQUIL.growthRate)
  local exp0 = mon.experience
  x.giveCandy("EXP_CANDY_S", 5)
  x.giveCandy("EXP_CANDY_XL", 3)

  local function useJar()
    Runtime.call("item.use", function() error("the engine's dispatch ran for the jar") end,
      game, nil, "CANDY_JAR", nil, nil)
    U.wait(30)
  end

  useJar()
  tapWait("a", 20)
  local screen = top()
  ok(screen and screen.phase == "menu" and screen.counts ~= nil, "the jar's screen, not the boxes")
  ok(screen and screen.index == 2, "the cursor on S")
  U.wait(10)
  U.still(game, out .. "/jar-1-list.png")
  tapWait("up")
  tapWait("a")
  ok(screen.phase == "none", "XS: none")
  U.still(game, out .. "/jar-2-none.png")
  tapWait("a")
  ok(screen.phase == "menu", "back to the list")
  tapWait("down")
  tapWait("a")
  ok(screen.phase == "qty" and screen.max == 5, "S: the count, at most 5 (%s)", tostring(screen.max))
  tapWait("right")
  ok(screen.n == 5, "right: ten more, never past 5")
  local want = Mon.levelForExperience(growth, exp0 + 4000)
  local view = screen:view()
  ok(view.preview == ("×5 Candy S: reaches Lv%d"):format(want), "the footer: %s", tostring(view.preview))
  U.still(game, out .. "/jar-3-count.png")
  tapWait("a", 20)
  local question = top()
  for _ = 1, 60 do
    if question and question.choicePushed then break end
    U.wait(5)
  end
  ok(question and question.choicePushed, "YES/NO in the dialogue box")
  U.wait(20)
  U.still(game, out .. "/jar-4-confirm.png")
  tapWait("a", 40)
  ok(mon.level == want and x.count("EXP_CANDY_S") == 0, "five S: Lv%d, the S spent", want)
  U.still(game, out .. "/jar-5-grew.png")
  for _ = 1, 200 do
    if top() == fieldTop then break end
    tapWait("a", 30)
  end
  ok(top() == fieldTop, "back to the field")
  ok(save.party[1].species == "QUILAVA", "and it evolved (%s)", tostring(save.party[1].species))

  -- FRAME CRYSTAL: PR 1's boxes.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_ui = loader.modOptions.gleaming_ui or {}
  local before = loader.modOptions.gleaming_ui.frame
  loader.modOptions.gleaming_ui.frame = "crystal"
  local kit = (loader.exports and loader.exports.gleaming_ui) or {}
  if kit.frameOn and not kit.frameOn() then
    useJar()
    tapWait("a", 20)
    ok(top() and top().labels ~= nil, "FRAME CRYSTAL: Crystal's boxes")
    while top() ~= fieldTop do game.stack:pop() end
  else
    print("[jar] note: could not switch FRAME here, the Crystal boxes are the candy driver's")
  end
  loader.modOptions.gleaming_ui.frame = before
  finish()
end
