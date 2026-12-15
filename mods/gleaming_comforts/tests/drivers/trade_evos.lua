-- Gleaming Comforts' TRADE EVOS in the real game, from the player's own ROM
-- (Crystal, Gold or Silver).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/trade_evos.lua
--   VERSION=gold GOLD_ROM=<Gold ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/trade_evos.lua
--
-- With the row ON (the default):
--   * the four trade items have USE in the bag;
--   * a METAL COAT used from the bag on an ONIX holding LEFTOVERS: the
--     party screen, the evolution, a STEELIX still holding its LEFTOVERS,
--     the METAL COAT spent (trade-evos-1-pick.png, trade-evos-2-evolving.png);
--   * a RARE CANDY on a KADABRA at 36: level 37, ALAKAZAM;
--   * a DRAGON SCALE on a SEADRA holding an EVERSTONE: refused, not spent;
-- With it OFF: the items have no USE, a KADABRA at 50 does not evolve, the
-- METAL COAT does nothing; a trade still would (Crystal's check).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Evolution = require("src.core.gen2.Evolution")
local ItemEffects = require("src.core.gen2.ItemEffects")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[trade] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[trade] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.items, "the world booted") then return finish() end
  local exports = loader.exports.gleaming_comforts
  ok(exports.tradeEvos() == true, "TRADE EVOS is on")
  for _, id in ipairs({ "KINGS_ROCK", "METAL_COAT", "DRAGON_SCALE", "UP_GRADE" }) do
    ok(data.items[id] and data.items[id].fieldMenu == "ITEMMENU_PARTY", "%s has USE in the bag", id)
  end

  local function member(species, level, item)
    local m = Mon.new(data, species, level)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    m.item = item
    return m
  end
  save.party = { member("ONIX", 20, "LEFTOVERS"), member("KADABRA", 36), member("SEADRA", 40, "EVERSTONE") }
  save.inventory = save.inventory or {}
  save.inventory.METAL_COAT, save.inventory.RARE_CANDY, save.inventory.DRAGON_SCALE = 1, 1, 1

  local function idle()
    return game.stack:top() == game.overworld and not (world.vm and world.vm:running())
  end
  -- Use `id` on party slot `slot` through the real party screen, then
  -- press A through the evolution and its texts.
  local function use(id, slot, pickShot, animShot)
    game:usePartyItem(id)
    U.wait(30)
    for _ = 2, slot do
      U.tap(game, "down")
      U.wait(8)
    end
    if pickShot then U.shot(game, out .. "/" .. pickShot) end
    U.tap(game, "a")
    local shot = false
    for _ = 1, 200 do
      U.wait(20)
      local top = game.stack:top()
      if animShot and not shot and top and top.mon and top.entry then
        U.wait(60)
        U.shot(game, out .. "/" .. animShot)
        shot = true
      end
      if idle() then break end
      U.tap(game, "a")
    end
  end

  use("METAL_COAT", 1, "trade-evos-1-pick.png", "trade-evos-2-evolving.png")
  local onix = save.party[1]
  ok(onix.species == "STEELIX", "the METAL COAT evolved ONIX into %s", tostring(onix.species))
  ok(onix.item == "LEFTOVERS", "it still holds %s", tostring(onix.item))
  ok((save.inventory.METAL_COAT or 0) == 0, "the METAL COAT was spent")

  use("RARE_CANDY", 2)
  local kadabra = save.party[2]
  ok(kadabra.level == 37 and kadabra.species == "ALAKAZAM", "a RARE CANDY at 36: Lv%s %s",
    tostring(kadabra.level), tostring(kadabra.species))

  local seadra = save.party[3]
  local r = ItemEffects.useOnMon("DRAGON_SCALE", seadra, data, { game = game })
  ok(not r.used and seadra.species == "SEADRA", "a SEADRA holding an EVERSTONE refuses the DRAGON SCALE")
  ok((save.inventory.DRAGON_SCALE or 0) == 1, "and the DRAGON SCALE stays in the bag")
  seadra.item = nil
  r = ItemEffects.useOnMon("DRAGON_SCALE", seadra, data, { game = game })
  ok(r.used and r.evolution and r.evolution.into == "KINGDRA", "without it: KINGDRA (%s)",
    tostring(r.evolution and r.evolution.into))
  ok(Evolution.checkMon(data, member("HAUNTER", 37), {}) ~= nil, "HAUNTER 37 evolves on its level up")
  ok(Evolution.checkMon(data, member("MACHOKE", 36), {}) == nil, "MACHOKE 36 does not")

  -- OFF: Crystal's own.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
  loader.modOptions.gleaming_comforts.tradeEvos = false
  loader.events:emit("mod.options_changed", { mod = "gleaming_comforts", key = "tradeEvos", value = false })
  ok(data.items.METAL_COAT.fieldMenu == "ITEMMENU_NOUSE", "OFF: no USE for the METAL COAT")
  ok(Evolution.checkMon(data, member("KADABRA", 50), {}) == nil, "OFF: KADABRA 50 waits for a trade")
  ok(Evolution.checkMon(data, member("SCYTHER", 30), { force = true, item = "METAL_COAT" }) == nil,
    "OFF: the METAL COAT does nothing")
  ok(Evolution.checkMon(data, member("SCYTHER", 30, "METAL_COAT"), { link = true }) ~= nil,
    "OFF: a trade holding it still evolves SCYTHER")
  finish()
end
