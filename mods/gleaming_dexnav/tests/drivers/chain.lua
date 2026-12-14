-- Gleaming DexNav PR 5 in the real game: the chain.  Crystal from the
-- player's own ROM, gleaming_ui and gleaming_dexnav (and gleaming_debug for
-- its tab).
--
--   DRIVER_MODS="gleaming_ui gleaming_dexnav gleaming_debug" \
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_dexnav/tests/drivers/chain.lua
--
-- Checks: a chain of Pidgey x20 on Route 29 marks Pidgey's cell on the area
-- and its card shows "Chain x20"; entering Route 30 ends it; a Pidgey
-- called with the chain at 20 has three DVs at 15 (or a shiny's Attack;
-- three IVs at 31 with Gleaming IVs)
-- and one of its egg moves; the battle won adds one (21); DEXNAV CHAIN OFF
-- hides it; the debug menu has the DexNav tab.  Shots in SHOT_DIR
-- (dexnav-chain-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[chain] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[chain] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/dexnav-chain-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  -- Gleaming Unlocks, installed beside it on the three games, keeps
  -- the chain (the NAV BOOSTER) back until its key: INFO ALL opens it.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_unlocks = loader.modOptions.gleaming_unlocks or {}
  loader.modOptions.gleaming_unlocks.info = "all"
  local ex = loader and loader.exports.gleaming_dexnav
  local world, data, save = game.world, game.data, game.save
  if not ok(ex and ex.setChain and world and data, "the Crystal world booted with the mod") then return finish() end
  local m = Mon.new(data, "QUILAVA", 30)
  Mon.stampOT(save, m)
  m.hp = m.maxHp
  save.party = { m }
  save.pokedex = { seen = { PIDGEY = true, SENTRET = true }, caught = { PIDGEY = true } }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(100)
  world.tod = "DAY"

  ex.setChain({ species = "PIDGEY", count = 20, map = "ROUTE_29" })
  ok(ex.chain() and ex.chain().count == 20, "the chain is set")
  local area = ex.open(game, "ROUTE_29")
  U.wait(10)
  local mark = false
  local Icons = ex.Icons
  for _, d in ipairs(area:view()) do if Icons and d.glyph == Icons.LINK.rows then mark = true end end
  ok(mark, "the area marks Pidgey's cell")
  shot("area")
  local card
  for li, line in ipairs(area.lines) do
    for ci, r in ipairs(line.cells) do
      if not card and r.species == "PIDGEY" and line.way.way == "land" then
        area.cursor = { line = li, cell = ci, scroll = 0 }
        card = area:openCard()
      end
    end
  end
  ok(card and card:state().chain == 20, "Pidgey's card: Chain x20")
  local unit = loader.exports and loader.exports.gleaming_ivs and "IV" or nil
  ok(card and card:state().chainUnit == unit, "the pills say %s", unit or "DV")
  shot("card")
  card:close()
  area:close()

  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_dexnav = loader.modOptions.gleaming_dexnav or {}
  loader.modOptions.gleaming_dexnav.chain = "off"
  ok(ex.chain() == nil, "DEXNAV CHAIN OFF: no chain shown")
  loader.modOptions.gleaming_dexnav.chain = "on"

  world:warpToMapId("ROUTE_30", 10, 10, "down")
  U.wait(100)
  ok(ex.chain() == nil, "Route 30: the chain ended")

  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(100)
  ex.setChain({ species = "PIDGEY", count = 20, map = "ROUTE_29" })
  local started = ex.Call.start(game, "PIDGEY", 3)
  ok(started, "a Pidgey called")
  local state
  for _ = 1, 40 do
    local top = game.stack:top()
    if top and type(top.battle) == "table" and top.battle.enemy then state = top break end
    U.wait(30)
  end
  if not ok(state ~= nil, "the battle is up") then return finish() end
  local foe = state.battle.enemy
  -- With Gleaming IVs installed (every mod is, by default) the chain raises
  -- IVs: three of the six at 31.
  local ivs = loader.exports and loader.exports.gleaming_ivs
  if ivs and ivs.isIvs(foe.dvs) then
    local got, top = ivs.get(foe), 0
    for _, k in ipairs(ivs.ORDER) do if got[k] == ivs.MAX then top = top + 1 end end
    ok(top >= 3, "with Gleaming IVs, three IVs at 31 (%d; shiny %s)", top, tostring(ivs.isShiny(foe)))
  else
    local fifteen = 0
    for _, k in ipairs({ "attack", "defense", "speed", "special" }) do
      if foe.dvs and foe.dvs[k] == 15 then fifteen = fifteen + 1 end
    end
    local shiny = ex.Chain.isShiny(foe.dvs)
    ok(fifteen >= 3 or (shiny and foe.dvs.attack == 15), "three DVs at 15 (%d; shiny %s)", fifteen, tostring(shiny))
  end
  local eggs, has = {}, false
  for _, id in ipairs(data.pokemon.PIDGEY.eggMoves or {}) do eggs[id] = true end
  for _, mv in ipairs(foe.moves or {}) do if eggs[type(mv) == "table" and mv.id or mv] then has = true end end
  ok(has, "an egg move (%s)", (function()
    local t = {}
    for _, mv in ipairs(foe.moves or {}) do t[#t + 1] = type(mv) == "table" and mv.id or tostring(mv) end
    return table.concat(t, " ")
  end)())
  U.wait(60)
  shot("battle")
  state.battle:endBattle("win")
  ok(ex.chain() and ex.chain().count == 21, "a knock-out adds one (%s)", tostring(ex.chain() and ex.chain().count))

  local debug = loader.exports.gleaming_debug
  if debug and debug.Debug then
    ok(debug.Debug.pages and debug.Debug.pages.gleaming_dexnav ~= nil, "the debug menu's DexNav tab")
  end
  finish()
end
