-- Gleaming Records PR 3 in the real game: the RECORDS 2 page (the marks)
-- and the achievements paid on the map.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_records" \
--     tools/driver.sh mods/gleaming_records/tests/drivers/achievements.lua
--
-- Checks: every item of every tier is one of Crystal's; the card has two
-- pages more than Crystal's and RECORDS 2 shows the marks (16 BADGES done
-- with the sixteen badges given, the rest not); with Caught at 25 on Route
-- 29, the two tiers due (10 and 25) show one after the other once the world
-- is idle, the balls land in the bag, and they are not paid again.  Shots in
-- SHOT_DIR (achievements-*.png).
local U = require("tests.drivers.util")
local TrainerCard = require("src.ui.gen2.TrainerCard")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[records-ach] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[records-ach] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local ex = loader and loader.exports and loader.exports.gleaming_records
  if not ok(ex ~= nil and game.save, "the mod loaded and a game is up") then return finish() end
  local data, save, world = game.data, game.save, game.world
  local A = ex.Achievements

  local missing = {}
  for key, tiers in pairs(A.TIERS) do
    for _, tier in ipairs(tiers) do
      for _, item in ipairs(tier.items) do
        if not (data.items and data.items[item[1]]) then missing[#missing + 1] = key .. ":" .. item[1] end
      end
    end
  end
  ok(#missing == 0, "every prize is one of Crystal's items (%s)", table.concat(missing, ","))

  -- The marks' event flags and species are Crystal's.
  local order = data.gen2Constants and data.gen2Constants.eventFlagOrder or {}
  local names = {}
  for _, n in ipairs(order) do names[n] = true end
  local unknown = {}
  for _, flag in pairs(ex.Marks.EVENTS) do if not names[flag] then unknown[#unknown + 1] = flag end end
  for _, list in ipairs({ ex.Marks.BEASTS, ex.Marks.EEVEE, { "LUGIA", "HO_OH" } }) do
    for _, id in ipairs(list) do if not data.pokemon[id] then unknown[#unknown + 1] = id end end
  end
  ok(#unknown == 0, "every mark's flag and species is Crystal's (%s)", table.concat(unknown, ","))

  -- The marks page, with the sixteen badges.
  save.player.badges = save.player.badges or {}
  save.player.kantoBadges = save.player.kantoBadges or {}
  for _, b in ipairs({ "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING" }) do
    save.player.badges[b] = true
  end
  for _, b in ipairs({ "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }) do
    save.player.kantoBadges[b] = true
  end
  local marks = {}
  for _, m in ipairs(ex.marks()) do marks[m.key] = m.done end
  ok(marks.badges == true and marks.champion == false and marks.red == false,
    "16 BADGES done, CHAMPION and RED not yet")

  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(120)
  local card = TrainerCard.new(game, { onClose = function() end })
  game.stack:push(card)
  U.wait(20)
  ok(card:pages() == 3 + 2, "Kanto's page, RECORDS and RECORDS 2 (%d pages)", card:pages())
  card.page = 5
  U.wait(60)
  ok(U.still(game, out .. "/achievements-marks.png"), "shot achievements-marks.png")
  for _ = 1, 9 do
    U.tap(game, "down")
    U.wait(6)
  end
  U.wait(40)
  ok(U.still(game, out .. "/achievements-marks-end.png"), "shot achievements-marks-end.png (scrolled to the end)")
  game.stack:pop()
  U.wait(30)

  -- Caught at 25: two tiers due.
  local store = { get = function(_, k) return loader.modSave.gleaming_records[k] end,
    set = function(_, k, v) loader.modSave.gleaming_records[k] = v end }
  loader.modSave.gleaming_records = loader.modSave.gleaming_records or {}
  ex.Counters.set(store, "caught", 25)
  local before = (save.inventory.FRIEND_BALL or 0)
  local texts, shots = {}, 0
  for _ = 1, 1500 do
    U.wait(1)
    local top = game.stack:top()
    local text = ""
    if top and type(top.pages) == "table" then
      local lines = {}
      for _, page in ipairs(top.pages) do
        for _, line in ipairs(page) do
          lines[#lines + 1] = type(line) == "table" and (line.text or "") or tostring(line)
        end
      end
      text = table.concat(lines, "\n")
    end
    if text ~= "" and texts[#texts] ~= text then
      texts[#texts + 1] = text
      U.wait(240)
      shots = shots + 1
      U.still(game, ("%s/achievements-box-%d.png"):format(out, shots))
    end
    if top then U.tap(game, "a") end
    if #texts >= 5 and not top then break end
  end
  for _, t in ipairs(texts) do print("[records-ach] box: " .. t:gsub("\n", " / ")) end
  ok(#texts >= 5, "five boxes: two titles and three items (%d)", #texts)
  ok((save.inventory.FRIEND_BALL or 0) == before + 2, "two Friend Balls in the bag")
  ok((save.inventory.LEVEL_BALL or 0) >= 2 and (save.inventory.LURE_BALL or 0) >= 2, "Level and Lure Balls")
  ok(A.paid(store, "caught") == 2, "two tiers paid (%d)", A.paid(store, "caught"))
  U.wait(200)
  ok(game.stack:top() == nil, "nothing paid twice: the map stays clear")
  finish()
end
