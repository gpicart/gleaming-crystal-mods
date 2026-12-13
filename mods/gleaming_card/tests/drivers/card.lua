-- Gleaming Card PR 1 in the real game: Crystal from the player's own ROM,
-- the mods loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_card" \
--     tools/driver.sh mods/gleaming_card/tests/drivers/card.lua
--
-- Checks: the trainer card START opens ("Gen2TrainerCard") is this mod's
-- with TRAINER CARD GLEAMING; the licence (name, ID, money, Pokedex, play
-- time) read off the save; the stars and the band as the save earns them
-- (none, the Hall of Fame, sixteen badges, the Pokedex); only the Badges
-- button; A on Badges shows Crystal's badge page, right turns to Kanto's,
-- B comes back; B closes; TRAINER CARD CRYSTAL gives Crystal's card.
-- Shots in SHOT_DIR (card-<n>-<what>.png).
local U = require("tests.drivers.util")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[card] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[card] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_card
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local exports = loader.exports.gleaming_card
  if not ok(exports ~= nil, "its exports are there") then return finish() end
  ok(exports.installed() == true, "the screen is in place")
  ok(exports.on() == true, "TRAINER CARD is GLEAMING by default")
  local save = game.save
  if not ok(game.world and save, "the Crystal world booted") then return finish() end
  game.world:warpToMapId("NEW_BARK_TOWN", 6, 4, "down")
  U.wait(60)

  local player = save.player
  player.name = "GOLD"
  player.id = 31337
  player.money = 48350
  player.badges = {}
  player.kantoBadges = {}
  save.playTime = save.playTime or {}
  save.playTime.hours, save.playTime.minutes = 31, 7
  save.pokedex = save.pokedex or {}
  save.pokedex.caught = {}
  for i = 1, 187 do save.pokedex.caught[i] = true end
  save.hallOfFame = nil

  local function setCard(value)
    loader.modOptions.gleaming_card = loader.modOptions.gleaming_card or {}
    loader.modOptions.gleaming_card.card = value
  end
  local function open()
    local screen
    screen = Screens.push(game, "Gen2TrainerCard", {
      onClose = function() if game.stack:top() == screen then game.stack:pop() end end })
    screen = screen or game.stack:top()
    U.wait(20)
    return screen
  end
  local function band()
    local last = exports.last()
    for _, d in ipairs(last and last.list or {}) do
      if d.rect and d.x == 1 and d.y == 3 then return d.rect end
    end
  end
  local function same(a, b) return a and b and a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
  local CardView = exports.CardView

  -- 1. The licence, no star.
  local card = open()
  ok(card and card.screenId == "GleamingCard", "START's trainer card is this mod's (%s)",
    tostring(card and card.screenId))
  local drawn = exports.drawn()
  ok(drawn > 0, "it drew (%d times)", drawn)
  local view = exports.last() and exports.last().view or {}
  ok(view.name == "GOLD" and view.id == 31337 and view.money == 48350, "name, ID and money from the save")
  ok(view.dex == 187, "the Pokedex count (%s)", tostring(view.dex))
  ok(view.hours == 31 and view.minutes == 7, "the play time")
  ok(#(view.buttons or {}) == 1 and view.buttons[1] == "badges", "only the Badges button")
  ok(same(band(), CardView.COL.blue), "no star: the blue band")
  U.still(game, out .. "/card-1-licence.png")

  -- 2. Left and right with one button: stays on Badges.
  U.tap(game, "right")
  U.wait(4)
  ok(card.pick == "badges", "one button: right stays on Badges")

  -- 3. A: Crystal's badge page; right: Kanto's once there is a Kanto badge.
  for i = 1, 8 do player.badges[i] = true end
  local KANTO = { "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }
  for i = 1, 3 do player.kantoBadges[KANTO[i]] = true end
  U.tap(game, "a")
  U.wait(10)
  ok(card.crystalPage == 2, "A on Badges: Crystal's badge page")
  U.still(game, out .. "/card-2-crystal-badges.png")
  U.tap(game, "right")
  U.wait(4)
  ok(card.crystalPage == 3, "right: Kanto's page")
  U.tap(game, "b")
  U.wait(10)
  ok(card.crystalPage == nil and game.stack:top() == card, "B: back on the licence")
  view = exports.last().view
  ok(view.badges.won == 11 and view.badges.all == 16, "the button counts both regions (%d/%d)",
    view.badges.won, view.badges.all)

  -- 4. The stars as they are earned.
  save.hallOfFame = { count = 1, teams = {} }
  U.wait(20)
  ok(exports.last().view.rank.hof == true and same(band(), CardView.BANDS[1]), "the Hall of Fame: bronze")
  U.still(game, out .. "/card-3-bronze.png")
  for i = 4, 8 do player.kantoBadges[KANTO[i]] = true end
  U.wait(20)
  ok(exports.last().view.rank.badges == true and same(band(), CardView.BANDS[2]), "sixteen badges: silver (%d)",
    exports.last().view.badges.won)
  U.still(game, out .. "/card-4-silver.png")
  for i = 1, 250 do save.pokedex.caught[i] = true end
  U.wait(20)
  ok(exports.last().view.rank.dex == true and same(band(), CardView.BANDS[3]), "the Pokedex: gold")
  ok(exports.last().view.rank.completion == false, "no fourth star without Gleaming Records")
  U.still(game, out .. "/card-5-gold.png")

  -- 5. B closes.
  U.tap(game, "b")
  U.wait(10)
  ok(game.stack:top() ~= card, "B closes the card")

  -- 6. CRYSTAL: the engine's own card.
  setCard("crystal")
  local crystal = open()
  ok(crystal and crystal.screenId ~= "GleamingCard" and getmetatable(crystal) == require("src.ui.gen2.TrainerCard"),
    "TRAINER CARD CRYSTAL: Crystal's card (%s, on=%s)",
    tostring(crystal and crystal.screenId), tostring(exports.on()))
  U.still(game, out .. "/card-6-crystal.png")
  U.tap(game, "b")
  U.wait(10)
  setCard("gleaming")
  local again = open()
  ok(again and again.screenId == "GleamingCard", "back to GLEAMING at the next opening")
  U.tap(game, "b")
  U.wait(10)
  finish()
end
