-- The driver harness itself, on the version it is asked for: the game boots,
-- the version a driver reads is the one tools/driver.sh was given, and every
-- mod of this repository is either loaded or left out by its manifest's
-- "games" (never failed).
--
--   VERSION=gold GOLD_ROM=<Gold ROM> tools/driver.sh tools/drivers/boot.lua
--
-- VERSION defaults to crystal (CRYSTAL_ROM). Prints one line per mod and
-- writes boot-<version>.png in SHOT_DIR.
local U = require("tests.drivers.util")
local GameVersion = require("src.core.GameVersion")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local asked = os.getenv("GLEAMING_DRIVER_VERSION") or "crystal"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[boot] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end

  U.wait(30)
  local version = GameVersion.get()
  ok(version == asked, "the game is %s (asked %s)", tostring(version), asked)
  ok(GameVersion.generation() == 2, "a Gen 2 game")
  ok(game.world ~= nil and game.save ~= nil, "the world and the save are up")

  local loader = game.mods
  local ids = {}
  for id in pairs(loader and loader.mods or {}) do
    if id:match("^gleaming_") then ids[#ids + 1] = id end
  end
  table.sort(ids)
  ok(#ids > 0, "%d of this repository's mods are installed", #ids)
  for _, id in ipairs(ids) do
    local mod = loader.mods[id]
    if not mod.enabled then
      print(("[boot] %-22s disabled"):format(id))
    elseif not mod.failed then
      print(("[boot] %-22s loaded"):format(id))
    elseif mod.state == "wrong_generation" then
      print(("[boot] %-22s left out: %s"):format(id, tostring(mod.skipReason)))
    else
      ok(false, "%s failed: %s", id, tostring(mod.failure))
    end
  end

  U.still(game, ("%s/boot-%s.png"):format(out, version))
  print("[boot] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
  love.event.quit(fails == 0 and 0 or 1)
end
