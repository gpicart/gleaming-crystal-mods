-- Gleaming Shiny PR 2 in the real game: Crystal from the player's own ROM,
-- with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_shiny" \
--     tools/driver.sh mods/gleaming_shiny/tests/drivers/gifts.lua
--
-- Checks, with ALWAYS: a gift through the world's own World:givePoke (as
-- Crystal's `givepoke`) is shiny with Crystal's shiny DVs; Kenya's Spearow
-- (another trainer's name) is not; the Togepi Egg through World:giveEgg is
-- shiny and hatches shiny; the Day-Care's Egg is shiny when Crystal builds
-- it, collected and hatched with the same DVs.  With CRYSTAL gifts stay
-- plain.  Then with the pad: the Mods page's Shiny tab and its rows, Gift a
-- Pokemon (Eevee comes out shiny and the page says so), Fight a wild (the
-- battle shows a shiny).  Screenshots in SHOT_DIR (shiny-gift-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Breeding = require("src.core.gen2.Breeding")
local Odds = require("mods.gleaming_shiny.src.Odds")

return function(game)
  -- Gleaming Debug is for Crystal only: on Gold and Silver there is nothing
  -- to check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[shiny-gifts] SKIP Gleaming Debug is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[shiny-gifts] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[shiny-gifts] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function top() return game.stack:top() end
  local function labels(page)
    local t = {}
    for i, r in ipairs(page and page.rows or {}) do t[i] = tostring(r.label) end
    return table.concat(t, ", ")
  end
  local function tapWait(btn, n)
    U.tap(game, btn)
    U.wait(n or 6)
  end
  -- The debug menu's Mods page is a card a mod: the pad to the card `name`,
  -- A, and the mod's page (nil when there is no such card).
  local function openCard(cards, name)
    if not (cards and cards.cards) then return nil end
    local want
    for i, c in ipairs(cards.cards) do if c.label == name then want = i end end
    if not want then return nil end
    for _ = 1, 60 do
      if cards.index == want then break end
      local row, wantRow = math.floor((cards.index - 1) / 2), math.floor((want - 1) / 2)
      tapWait(row < wantRow and "down" or row > wantRow and "up" or cards.index < want and "right" or "left", 2)
    end
    tapWait("a", 10)
    local page = game.stack:top()
    return page ~= cards and page.title == name and page or nil
  end
  -- START's cursor to DEBUG, its last row: up wraps there on the plain
  -- list; on Gleaming Menus' phone grid it steps right, else down.
  local function toDebugRow()
    local menu = game.stack:top()
    if not (menu and menu.items) then return end
    if not menu.list then return tapWait("up", 8) end
    for _ = 1, 20 do
      if menu.list.index == #menu.items then return end
      local was = menu.list.index
      tapWait("right", 4)
      if menu.list.index == was then tapWait("down", 4) end
    end
  end
  local function shot(name) ok(U.shot(game, out .. "/" .. name), "shot %s", name) end
  local function goTo(label)
    -- Back from a mod's page on the Mods page's cards: B to the root first.
    if top() and top().cards then tapWait("b", 10) end
    local page = top()
    local want
    for i, r in ipairs(page.rows or {}) do if r.label == label then want = i end end
    if not want then return false end
    for _ = 1, 400 do
      if page.index == want then return true end
      if page.index < want then tapWait("down", 1) else tapWait("up", 1) end
    end
    return page.index == want
  end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_debug", "gleaming_shiny" }) do
    local entry = loader and loader.mods and loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded (%s%s)", id, tostring(entry and entry.state),
      entry and entry.error and (": " .. tostring(entry.error)) or "")
  end
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.pokemon, "the Crystal world booted") then return finish() end
  local function setOdds(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_shiny = loader.modOptions.gleaming_shiny or {}
    loader.modOptions.gleaming_shiny.shinyOdds = value
  end
  local function isCrystalShiny(dvs)
    return dvs and dvs.defense == 10 and dvs.speed == 10 and dvs.special == 10 and Mon.vanillaShiny(dvs)
  end
  -- With Gleaming IVs installed (the driver runs with every mod), a
  -- Pokemon on IVs is shiny by its mark, its DVs keys being the top bits
  -- of its IVs.
  local ivsMod = loader.exports and loader.exports.gleaming_ivs
  local function shinyDvs(dvs)
    if ivsMod and ivsMod.isIvs(dvs) then return ivsMod.isShiny({ dvs = dvs }) end
    return isCrystalShiny(dvs)
  end
  local function index(id) return data.pokemon[id].index end
  local function dvsText(d) return ("Atk %d Def %d Spd %d Spc %d"):format(d.attack, d.defense, d.speed, d.special) end

  setOdds(Odds.ALWAYS)
  -- Gifts.
  save.party = {}
  local eevee = world:givePoke(index("EEVEE"), 20, 0)
  ok(eevee and eevee.shiny and shinyDvs(eevee.dvs), "ALWAYS: Bill's Eevee (givepoke) is shiny (%s)",
    eevee and dvsText(eevee.dvs) or "none")
  ok(eevee and eevee.hp == eevee.maxHp, "at full health")
  local spearow = world:givePoke(index("SPEAROW"), 10, 0, { nickname = "KENYA", otName = "RANDY" })
  ok(spearow and not spearow.shiny, "Kenya's Spearow (Randy's Pokemon) keeps Crystal's roll")
  -- The Togepi Egg.
  save.party = {}
  ok(world:giveEgg(index("TOGEPI"), 5), "giveegg: the Togepi Egg")
  local egg = save.party[1]
  ok(egg and egg.isEgg and egg.hp == 0 and shinyDvs(egg.dvs), "ALWAYS: the Egg is shiny (%s), HP 0",
    egg and dvsText(egg.dvs) or "none")
  if egg then
    egg.eggSteps = 0
    local hatched = Breeding.hatch(data, save, 1, nil, {})
    ok(hatched and hatched.shiny and shinyDvs(hatched.dvs), "and Togepi hatches shiny")
  end
  -- The Day-Care.
  save.party = {}
  save.dayCare = nil
  local dc = Breeding.dayCare(save)
  dc.man.mon = Mon.new(data, "PIKACHU", 30, { dvs = { attack = 9, defense = 4, speed = 5, special = 1 } })
  dc.lady.mon = Mon.new(data, "DITTO", 30, { dvs = { attack = 1, defense = 3, speed = 1, special = 2 } })
  for _, m in ipairs({ dc.man.mon, dc.lady.mon }) do Mon.stampOT(save, m) end
  ok(Breeding.initBreeding(data, save, {}) and dc.egg, "the Day-Care's pair (Pikachu, Ditto) made an Egg")
  if dc.egg then
    ok(shinyDvs(dc.egg.dvs), "ALWAYS: the Day-Care's Egg is shiny when built (%s)", dvsText(dc.egg.dvs))
    local dvs = dc.egg.dvs
    dc.hasEgg = true
    local got, collected = Breeding.collectEgg(data, save, { game = game })
    ok(got and collected and collected.dvs.attack == dvs.attack and shinyDvs(collected.dvs),
      "collected with the same DVs")
    if collected then
      collected.eggSteps = 0
      local hatched = Breeding.hatch(data, save, #save.party, nil, {})
      ok(hatched and hatched.shiny, "and it hatches shiny (%s)", tostring(hatched and hatched.species))
    end
  end
  setOdds(Odds.CRYSTAL)
  do
    save.party = {}
    local plain = 0
    for _ = 1, 6 do
      local m = world:givePoke(index("EEVEE"), 5, 0)
      if m and not m.shiny then plain = plain + 1 end
    end
    ok(plain >= 5, "CRYSTAL: gifts keep Crystal's own odds (%d of 6 plain)", plain)
  end

  -- The debug menu's Shiny tab, with the pad.
  setOdds(Odds.ALWAYS)
  save.party = { Mon.new(data, "TYPHLOSION", 50) }
  Mon.stampOT(save, save.party[1])
  local Debug = loader.exports.gleaming_debug.Debug
  ok(Debug.warp(game, "ROUTE_29"), "warped to Route 29")
  U.wait(60)
  local function openMenu()
    for _ = 1, 30 do
      if top() and top().items then break end
      tapWait("start", 10)
    end
    toDebugRow()
    tapWait("a", 10)
    return top() and top().screenId == "GleamingDebugList"
  end
  if not ok(openMenu(), "the debug menu is open") then return finish() end
  goTo("Mods")
  tapWait("a", 10)
  local page = top()
  page = openCard(page, "Shiny") or page
  ok(labels(page):find("Chance now, Fight a wild, Gift a Pokemon, Gift an Egg", 1, true) ~= nil,
    "the Shiny rows (%s)", labels(page))
  shot("shiny-gift-1-tab.png")

  goTo("Gift a Pokemon")
  tapWait("a", 10)
  ok(top().title == "Gift a Pokemon", "the gift list (%s)", tostring(top().title))
  ok(goTo("Eevee"), "Eevee in the list")
  tapWait("a", 10)
  local given = save.party[#save.party]
  ok(#save.party == 2 and given.species == "EEVEE" and shinyDvs(given.dvs), "Eevee given, shiny")
  U.wait(10)
  shot("shiny-gift-2-given.png")
  tapWait("b", 10)

  goTo("Fight a wild")
  tapWait("a", 10)
  ok(goTo("Sentret"), "Sentret in the list")
  tapWait("a", 10)
  local screen
  for _ = 1, 900 do
    U.wait(1)
    local t = top()
    if t and t.battle then screen = t break end
  end
  if ok(screen ~= nil, "the battle is up") then
    local enemy = screen.battle.enemy
    ok(enemy.species == "SENTRET" and enemy.level == 5 and enemy.shiny and shinyDvs(enemy.dvs),
      "a shiny level 5 Sentret (%s)", dvsText(enemy.dvs))
    for _ = 1, 400 do
      if screen.phase == "menu" then break end
      tapWait("a", 2)
    end
    U.wait(10)
    shot("shiny-gift-3-wild.png")
  end
  setOdds(Odds.DEFAULT)
  finish()
end
