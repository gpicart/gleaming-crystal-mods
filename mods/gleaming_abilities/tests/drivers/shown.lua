-- Gleaming Abilities PR 2 in the real game: the summary's ABILITY page and
-- the battle's line.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_abilities/tests/drivers/shown.lua
--
-- Checks: Crystal's summary has a fourth page (right goes round four
-- pages, left from the first lands on it, A on the third turns to it, A on
-- it closes); it is drawn on a Gyarados, a Typhlosion and a hidden-slot
-- Scyther; ABILITIES OFF gives the three pages back; with gleaming_party's
-- GLEAMING summary there is no fourth page.  A wild battle against
-- a Snubbull with Gyarados in front: both Intimidates, after "Go!", both
-- Attacks at -1.  Shots in SHOT_DIR (shown-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[shown] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[shown] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader.mods.gleaming_abilities
  if not ok(entry and entry.state == "loaded", "the mod loaded") then return finish() end
  local ab = loader.exports.gleaming_abilities
  local data, save, world = game.data, game.save, game.world
  local function setOn(v)
    loader.modOptions.gleaming_abilities = loader.modOptions.gleaming_abilities or {}
    loader.modOptions.gleaming_abilities.abilities = v
  end
  local function mk(sp, lv, slot)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    m.abilitySlot = slot
    return m
  end
  save.party = { mk("GYARADOS", 30, 1), mk("TYPHLOSION", 36, 1), mk("SCYTHER", 25, 3) }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  -- With gleaming_party's GLEAMING summary: its three tabs, no fourth page.
  local party = loader.exports.gleaming_party
  if party and party.summaryOn and party.summaryOn() then
    local g = Screens.push(game, "Gen2SummaryMenu", { party = save.party, index = 1,
      onClose = function() game.stack:pop() end })
    U.wait(30)
    local seen = {}
    for _ = 1, 4 do U.tap(game, "right"); U.wait(6); seen[#seen + 1] = g.page end
    ok(table.concat(seen, ",") == "3,2,1,3", "GLEAMING summary: its own three tabs (%s)", table.concat(seen, ","))
    -- Its Stats tab (page 3) shows the ability.
    U.wait(20)
    U.shot(game, out .. "/shown-gleaming-stats.png")
    local last = party.summaryLast and party.summaryLast()
    ok(last and last.ability and last.ability.name == "Intimidate", "GLEAMING Stats: Gyarados's Intimidate (%s)",
      tostring(last and last.ability and last.ability.name))
    U.tap(game, "down"); U.wait(30); U.shot(game, out .. "/shown-gleaming-stats-typhlosion.png")
    U.tap(game, "down"); U.wait(30); U.shot(game, out .. "/shown-gleaming-stats-hidden.png")
    last = party.summaryLast()
    ok(last and last.ability and last.ability.hidden and not last.ability.works,
      "GLEAMING Stats: Scyther's hidden one, not in effect yet")
    setOn(false); U.wait(20)
    last = party.summaryLast()
    ok(last and last.ability == nil, "GLEAMING Stats, ABILITIES OFF: no ability, the item block as before")
    setOn(true)
    U.tap(game, "up"); U.tap(game, "up"); U.wait(20)
    U.tap(game, "b"); U.wait(30)
    loader.modOptions.gleaming_party = loader.modOptions.gleaming_party or {}
    loader.modOptions.gleaming_party.summary = "crystal"
    ok(not party.summaryOn(), "(gleaming_party's summary set to CRYSTAL for the rest)")
  end

  local function drawnAfter(name)
    local before = ab.summaryDrawn()
    U.wait(20)
    if name then U.shot(game, ("%s/shown-%s.png"):format(out, name)) end
    return ab.summaryDrawn() - before
  end

  local closed = false
  local menu
  menu = Screens.push(game, "Gen2SummaryMenu", { party = save.party, index = 1,
    onClose = function() closed = true; game.stack:pop() end })
  U.wait(60)
  ok(menu and menu.page == 1, "the summary opens on the first page")
  ok(drawnAfter() == 0, "the first page is Crystal's")
  for _ = 1, 3 do U.tap(game, "right"); U.wait(6) end
  ok(menu.page == 4, "right three times: the fourth page (%s)", tostring(menu.page))
  ok(drawnAfter("gyarados") > 0, "the ABILITY page is drawn")
  U.tap(game, "right"); U.wait(6)
  ok(menu.page == 1, "right again goes round to the first")
  U.tap(game, "left"); U.wait(6)
  ok(menu.page == 4, "left from the first: the fourth")
  U.tap(game, "down"); U.wait(30)
  ok(menu.page == 4 and drawnAfter("typhlosion") > 0, "down keeps the page: Typhlosion's")
  U.tap(game, "down"); U.wait(30)
  ok(drawnAfter("scyther-hidden") > 0, "Scyther's hidden one")
  U.tap(game, "left"); U.wait(6)
  ok(menu.page == 3, "left: the third")
  U.tap(game, "a"); U.wait(6)
  ok(menu.page == 4, "A on the third turns to the fourth")
  setOn(false)
  U.wait(10)
  ok(menu.page == 3, "ABILITIES OFF: back to Crystal's third page (%s)", tostring(menu.page))
  U.tap(game, "right"); U.wait(6)
  ok(menu.page == 1, "OFF: right from the third goes round to the first")
  setOn(true)
  for _ = 1, 3 do U.tap(game, "right"); U.wait(6) end
  ok(menu.page == 4, "ON again: the fourth page")
  U.tap(game, "a"); U.wait(30)
  ok(closed, "A on the fourth page closes the summary")
  U.wait(30)

  -- A wild battle: both Intimidates, after the send-outs.
  local wild = Mon.new(data, "SNUBBULL", 20, { wild = true })
  wild.abilitySlot = 1
  local shown = ab.shown()
  ok(world:startBattle({ wild = wild }), "a wild battle starts")
  local screen
  for _ = 1, 900 do
    local top = game.stack:top()
    if top and top.battle then screen = top break end
    U.wait(1)
  end
  if not ok(screen ~= nil, "the battle screen is up") then return finish() end
  local seenGo, seenLine, order = false, false, true
  for f = 1, 2000 do
    if screen.phase == "menu" then break end
    local text = screen.message
    if type(text) == "string" then
      if text:find("Go!", 1, true) then seenGo = true end
      if text:find("Intimidate!", 1, true) then
        seenLine = true
        if not seenGo then order = false end
        if text:find("GYARADOS's", 1, true) and not text:find("Enemy", 1, true) then
          U.shot(game, out .. "/shown-battle-own.png")
        end
      end
    end
    if f % 40 == 0 then U.tap(game, "a") end
    U.wait(1)
  end
  ok(screen.phase == "menu", "reached the battle menu")
  ok(ab.shown() - shown == 2, "two ability lines (%d)", ab.shown() - shown)
  ok(screen.battle.stages.enemy.attack == -1 and screen.battle.stages.player.attack == -1,
    "both Attacks at -1 (%s/%s)",
    tostring(screen.battle.stages.player.attack), tostring(screen.battle.stages.enemy.attack))
  if seenLine then ok(order, "the lines come after Go!") end
  U.shot(game, out .. "/shown-battle-menu.png")
  finish()
end
