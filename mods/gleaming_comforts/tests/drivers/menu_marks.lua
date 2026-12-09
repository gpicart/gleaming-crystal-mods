-- Gleaming Comforts PR 7 in the real game: CATCH RATE in a wild battle's
-- BALL pocket and CAN EVOLVE in the party list, from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/menu_marks.lua
--
-- Checks, from what the screens actually print (Chrome's printThrough,
-- watched for one frame):
--   * CAN EVOLVE on (the default): ▲ under PIKACHU (a THUNDERSTONE in the
--     bag), EEVEE (a WATER STONE) and BAYLEEF 33 (past its level), none
--     under TYPHLOSION, SLOWPOKE or KADABRA (a trade); off, none;
--   * CATCH RATE off (the default): Crystal's pocket; on, against a wild
--     Dratini 20, each ball's chance (the engine's own preview) left of its
--     "×", and the same numbers the unit tests work out.
-- Screenshots in SHOT_DIR (menus-1-party.png, menus-2-balls.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Chrome = require("src.ui.gen2.Chrome")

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

  local printed
  local print0 = Chrome.printThrough
  Chrome.printThrough = function(text, tx, ty, ...)
    if printed then printed[tostring(text) .. "@" .. tostring(tx) .. "," .. tostring(ty)] = true end
    return print0(text, tx, ty, ...)
  end
  local function frame()
    printed = nil
    U.wait(2)
    printed = {}
    local shown = printed
    U.wait(12)
    printed = nil
    return shown
  end
  local DOWN = "\u{25BC}"

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_comforts
  local function setOption(key, value)
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end
  -- Crystal's own party list (Gleaming Party's draws the mark its own way:
  -- its driver, mods/gleaming_party/tests/drivers/party.lua).
  loader.modOptions.gleaming_party = loader.modOptions.gleaming_party or {}
  loader.modOptions.gleaming_party.party = "crystal"
  -- And Crystal's pack (Gleaming Menus shows CATCH RATE as a tag: checked
  -- at the end through its exports).
  loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
  loader.modOptions.gleaming_menus.bag = "crystal"

  local dvs = { attack = 15, defense = 15, speed = 15, special = 15 }
  local function mk(species, level)
    local m = Mon.new(data, species, level, { dvs = dvs })
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  -- Row:          1 no        2 stone   3 level    4 no (trade) 5 stone  6 no
  save.party = { mk("TYPHLOSION", 40), mk("PIKACHU", 22), mk("BAYLEEF", 33), mk("KADABRA", 30),
    mk("EEVEE", 20), mk("SLOWPOKE", 25) }
  local want = { false, true, true, false, true, false }
  save.inventory = save.inventory or {}
  for _, id in ipairs({ "POKE_BALL", "GREAT_BALL", "ULTRA_BALL", "LEVEL_BALL", "FAST_BALL", "THUNDERSTONE",
      "WATER_STONE" }) do
    save.inventory[id] = 5
  end
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  -- ------------------------------------------------------------- CAN EVOLVE
  U.tap(game, "start")
  U.wait(30)
  U.tap(game, "a")
  U.wait(60)
  local party = game.stack:top()
  if ok(party and party.party ~= nil, "START > POKEMON opens the party list") then
    local shown = frame()
    for i, mark in ipairs(want) do
      local has = shown[DOWN .. "@4," .. (2 + (i - 1) * 2)] == true
      ok(has == mark, "row %d (%s): %s", i, save.party[i].species, mark and "the mark" or "no mark")
    end
    U.still(game, out .. "/menus-1-party.png")
    setOption("canEvolve", false)
    shown = frame()
    local any = false
    for key in pairs(shown) do if key:find(DOWN .. "@4,", 1, true) then any = true end end
    ok(not any, "CAN EVOLVE off: no mark")
    setOption("canEvolve", true)
  end
  for _ = 1, 4 do
    if game.stack:top() == game.overworld then break end
    U.tap(game, "b")
    U.wait(30)
  end

  -- ------------------------------------------------------------- CATCH RATE
  ok(world:startBattle({ wild = Mon.new(data, "DRATINI", 20, { wild = true }) }), "a wild Dratini battle starts")
  local screen
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then screen = top break end
  end
  if not ok(screen ~= nil, "the battle opened") then return finish() end
  for _ = 1, 900 do
    if screen.phase == "menu" and (screen.messageTimer or 0) <= 0 then break end
    U.tap(game, "a")
    U.wait(3)
  end
  U.wait(40)
  U.tap(game, "down") U.wait(5) U.tap(game, "a") U.wait(60)
  local pack = game.stack:top()
  for _ = 1, 4 do
    if pack.pocket and pack:pocket().id == "BALL" then break end
    U.tap(game, "right")
    U.wait(20)
  end
  if not ok(pack.pocket and pack:pocket().id == "BALL", "the PACK is on the BALL pocket") then return finish() end
  local function ballRows()
    local rows = {}
    for row = 1, 5 do
      local e = pack.rows[row + (pack.scroll or 0)]
      if e and e.id and e.showCount then rows[#rows + 1] = { row = row, id = e.id } end
    end
    return rows
  end
  local shown = frame()
  local any = false
  for key in pairs(shown) do if key:find("@11,", 1, true) then any = true end end
  ok(not any, "CATCH RATE off: Crystal's pocket")
  setOption("catchRate", true)
  shown = frame()
  local seen = {}
  for _, r in ipairs(ballRows()) do
    local text = exports.CatchRate.text(screen:catchChance(r.id))
    local at = "@11," .. (3 + (r.row - 1) * 2)
    ok(text ~= nil and shown[text .. at] == true, "%s: %s%% left of its count", r.id, tostring(text))
    seen[r.id] = text
  end
  ok(seen.POKE_BALL == "  6" and seen.GREAT_BALL == "  9" and seen.ULTRA_BALL == " 12"
    and seen.LEVEL_BALL == " 12" and seen.FAST_BALL == "  6",
    "the numbers: POKE 6, GREAT 9, ULTRA 12, LEVEL 12 (Dratini is not below half), FAST 6")
  U.still(game, out .. "/menus-2-balls.png")
  local mexp = loader.exports.gleaming_menus
  if mexp and mexp.tagFor then
    loader.modOptions.gleaming_menus.bag = "gleaming"
    U.wait(10)
    ok(mexp.tagFor("ULTRA_BALL", pack) == "12%", "Gleaming Menus' bag: ULTRA_BALL's tag is 12%% (%s)",
      tostring(mexp.tagFor("ULTRA_BALL", pack)))
    U.still(game, out .. "/menus-3-bag-tags.png")
    if mexp.toggleBagView then
      mexp.toggleBagView() pack:ensureVisible() U.wait(10)
      U.still(game, out .. "/menus-4-bag-grid-tags.png")
      mexp.toggleBagView() pack:ensureVisible()
    end
    setOption("catchRate", false)
    ok(mexp.tagFor("ULTRA_BALL", pack) == nil, "CATCH RATE off: no tag")
    loader.modOptions.gleaming_menus.bag = "crystal"
  end
  return finish()
end
