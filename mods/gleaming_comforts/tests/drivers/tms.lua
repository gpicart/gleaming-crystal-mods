-- Gleaming Comforts' UNLIMITED TMS in the real game: Crystal from the
-- player's own ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/tms.lua
--
-- With the stand-in for Infinite TMs installed beside it (only its id):
--
--   COMFORTS_LOCKS=1 tools/driver.sh mods/gleaming_comforts/tests/drivers/tms.lua \
--     mods/gleaming_comforts/tests/fixtures/infinite_tms
--
-- Checks, with the buttons: the PACK's TM teaches a Chikorita its move
-- through Crystal's own party list and "learned" line; OFF the TM is gone, as
-- in Crystal; ON it stays in the bag; locked, it is gone.  Screenshot
-- tms-1-learned.png in SHOT_DIR.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local locks = os.getenv("COMFORTS_LOCKS") == "1"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[tms] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[tms] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s)", tostring(entry and entry.state))
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_comforts
  local function setOption(key, value)
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end
  if locks then
    ok(exports.locked().unlimitedTms == "infinite_tms", "UNLIMITED TMS locked by Infinite TMs (%s)",
      tostring(exports.locked().unlimitedTms))
  end

  local mon = Mon.new(data, "CHIKORITA", 30)
  Mon.stampOT(save, mon)
  mon.moves = { { id = "TACKLE", pp = 35 }, { id = "GROWL", pp = 40 } }
  save.party = { mon }
  save.inventory = save.inventory or {}

  -- A TM Chikorita can learn, from Crystal's own lists.
  local species = data.pokemon and data.pokemon.CHIKORITA
  local can = {}
  for _, id in ipairs((species and species.tmhm) or {}) do can[id] = true end
  local tm, move
  for id, def in pairs(data.items or {}) do
    if id:sub(1, 3) == "TM_" and def.teaches and can[def.teaches] and not tm then tm, move = id, def.teaches end
  end
  if not ok(tm ~= nil, "a TM Chikorita learns: %s (%s)", tostring(tm), tostring(move)) then return finish() end

  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  -- The PACK's teach: Crystal's party list, A on Chikorita, the "learned" line.
  local function teach(shot)
    mon.moves = { { id = "TACKLE", pp = 35 }, { id = "GROWL", pp = 40 } }
    save.inventory[tm] = 1
    local pack = Screens.push(game, "Gen2PackMenu", { onClose = function() game.stack:pop() end })
    pack = pack or game.stack:top()
    U.wait(20)
    pack:openTeachParty({ id = tm })
    U.wait(40)
    U.tap(game, "a")   -- Chikorita
    U.wait(90)
    if shot then U.shot(game, out .. "/tms-1-learned.png") end
    for _ = 1, 6 do
      if game.stack:top() == pack then break end
      U.tap(game, "a")
      U.wait(30)
    end
    local learned = false
    for _, m in ipairs(mon.moves) do
      if m.id == move then learned = true end
    end
    while game.stack:top() ~= game.overworld and #game.stack.states > 1 do
      game.stack:pop()
      U.wait(5)
    end
    U.wait(20)
    return learned, save.inventory[tm]
  end

  if locks then
    setOption("unlimitedTms", true)
    local learned, left = teach(false)
    ok(learned and left == nil, "locked: learned (%s), the TM is used up (%s)", tostring(learned), tostring(left))
  else
    local learned, left = teach(false)
    ok(learned and left == nil, "UNLIMITED TMS OFF: learned (%s), the TM is used up as in Crystal (%s)",
      tostring(learned), tostring(left))
    setOption("unlimitedTms", true)
    learned, left = teach(true)
    ok(learned and left == 1, "ON: learned (%s), the TM stays in the bag (%s)", tostring(learned), tostring(left))
  end
  finish()
end
