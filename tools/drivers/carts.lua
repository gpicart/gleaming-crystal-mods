-- A cartridge played as the launcher plays it (docs/dev/packs-plan.md,
-- PR 2): tools/driver.sh installs the .g1rcart tools/release.sh built in
-- the identity's carts/ and boots Crystal with it (POKEPORT_CART), every
-- mod of this repository installed beside it.
--
--   tools/release.sh dist
--   CART=dist/gleaming_hard-<version>.g1rcart DRIVER_MODS="<the pinned ids>" \
--     CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh tools/drivers/carts.lua
--
-- DRIVER_MODS may be left out: the other mods then run beside the
-- cartridge, as they would for a player who has them installed.
--
-- Checks: the loader plays the cartridge and refuses nothing; every pin is
-- installed at the pinned version, switched on and loaded, in the
-- cartridge's order; the cartridge is open (carts/README.md), so nothing
-- is enforced and a mod it does not pin may still run; on Gleaming Hard,
-- DIFFICULTY reads HARD.  Writes cart-<id>.png in SHOT_DIR.
local U = require("tests.drivers.util")
local Loader = require("src.mods.Loader")
local CartStore = require("src.carts.CartStore")

local fails = 0
local function ok(cond, fmt, ...)
  if not cond then fails = fails + 1 end
  print("[carts] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
  return cond
end

-- The loader's report on the cartridge it plays.
local function checkReport(report, asked)
  ok(report ~= nil and report.id == asked, "the loader plays %s", tostring(report and report.id))
  if not report then return end
  ok(report.seal == "open", "it is open (%s)", tostring(report.seal))
  ok(not report.refused, "and refuses nothing: %s", tostring(report.message or "no message"))
  ok(#report.missing == 0, "no pin is missing")
  ok(#report.mismatched == 0, "no pin is at another version")
  -- On an open cartridge the loader layers the player's options.modOptions
  -- over the pins' (Loader:_applyCart; gen1recomp's own cart_seal test):
  -- an option changed in OPTIONS is kept from one boot to the next.
  ok(report.enforced == false, "the cartridge enforces nothing, so the player's options are kept")
end

-- Every pin installed at its version, on and loaded.
local function checkPins(loader, report, cart)
  local pinned = {}
  for _, pin in ipairs(cart.mods) do
    pinned[pin.id] = true
    local mod = loader.mods[pin.id]
    ok(mod ~= nil and mod.manifest.version == pin.version, "%s %s is installed", pin.id, pin.version)
    ok(mod and mod.enabled and not mod.failed, "%s is on and loaded (%s)", pin.id,
      tostring(mod and (mod.failure or mod.skipReason or mod.state)))
    ok(Loader.pinTogglable(report, pin) == (pin.enabled == false),
      "%s can be switched off in the cartridge only if it ships off", pin.id)
  end
  return pinned
end

-- The loader orders by dependencies first, optional ones too, then the
-- cartridge's rank: a mod installed beside it can move a pin later, so the
-- order is checked only when nothing else of this repository runs
-- (DRIVER_MODS set to the pins, as in the header).
local function checkOrder(loader, cart, pinned)
  local extra = {}
  for id, mod in pairs(loader.mods) do
    if not pinned[id] and id:match("^gleaming_") and mod.enabled and not mod.failed then
      extra[#extra + 1] = id
    end
  end
  table.sort(extra)
  if #extra > 0 then
    print("[carts] running beside the cartridge (not pinned), order not checked: " .. table.concat(extra, " "))
    return
  end
  local order = {}
  for _, id in ipairs(loader.order or {}) do
    if pinned[id] then order[#order + 1] = id end
  end
  ok(table.concat(order, ",") == table.concat(cart.load_order, ","),
    "the pins load in the cartridge's order (%s)", table.concat(order, ","))
end

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local asked = os.getenv("GLEAMING_DRIVER_CART")
  U.wait(30)
  local loader = game.mods
  local cart = asked and CartStore.get(asked)
  ok(cart ~= nil, "the cartridge %s is installed", tostring(asked))
  if not cart then love.event.quit(1) return end
  local report = loader:cartStatus()
  checkReport(report, asked)
  checkOrder(loader, cart, checkPins(loader, report, cart))
  if asked == "gleaming_hard" then
    local difficulty = loader.mods.gleaming_difficulty and loader.exports.gleaming_difficulty
    local level = difficulty and difficulty.difficulty()
    ok(level == "hard", "DIFFICULTY is HARD (%s)", tostring(level))
  end
  U.still(game, ("%s/cart-%s.png"):format(out, asked))
  print("[carts] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
  love.event.quit(fails == 0 and 0 or 1)
end
