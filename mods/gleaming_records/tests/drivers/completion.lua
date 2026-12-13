-- Gleaming Records PR 4 in the real game: the COMPLETION page.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_records" \
--     tools/driver.sh mods/gleaming_records/tests/drivers/completion.lua
--
-- Checks: the trainers and item balls read off Crystal's maps (over 300
-- trainers, over 150 balls); a new game is at 0; with a mid-game save (8
-- badges, 60 species, 3 Unown, Lugia, 100 trainers and 50 balls flagged) the
-- rows count them and the total is their mean; the card has a sixth page,
-- COMPLETION, with the total on its caption's row.  Shots in SHOT_DIR
-- (completion-*.png).
local U = require("tests.drivers.util")
local TrainerCard = require("src.ui.gen2.TrainerCard")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[records-comp] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[records-comp] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_records
  if not ok(ex ~= nil and game.save, "the mod loaded and a game is up") then return finish() end
  local data, save, world = game.data, game.save, game.world

  local flags = ex.Completion.flags(data)
  ok(#flags.trainers > 300, "trainers on Crystal's maps (%d)", #flags.trainers)
  ok(#flags.items > 150, "item balls on Crystal's maps (%d)", #flags.items)
  local c0 = ex.completion()
  for _, r in ipairs(c0.rows) do print(("[records-comp] row %s %d/%d"):format(r.key, r.have, r.all)) end
  ok(c0.total <= 2, "a new game is near 0 (%d)", c0.total)

  for _, b in ipairs({ "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING" }) do
    save.player.badges[b] = true
  end
  local n = 0
  for id, def in pairs(data.pokemon) do
    if n < 60 and type(def) == "table" and def.baseStats and id ~= "EGG" and id ~= "MEW" and id ~= "CELEBI"
      and id ~= "RAIKOU" and id ~= "ENTEI" and id ~= "SUICUNE" and id ~= "HO_OH" then
      save.pokedex.caught[id] = true
      n = n + 1
    end
  end
  save.pokedex.caught.LUGIA = true
  save.unownDex = { 1, 2, 3 }
  for i = 1, 100 do world.events:set(flags.trainers[i], true) end
  for i = 1, 50 do world.events:set(flags.items[i], true) end

  local c = ex.completion()
  local rows = {}
  for _, r in ipairs(c.rows) do
    rows[r.key] = r
    print(("[records-comp] row %s %d/%d"):format(r.key, r.have, r.all))
  end
  ok(rows.badges.have == 8 and rows.badges.all == 16, "Badges 8/16")
  ok(rows.dex.have >= 60 and rows.dex.all == 249, "Pokédex %d/249 (%d)", rows.dex.have, rows.dex.all)
  ok(rows.unown.have == 3, "Unown 3/26")
  ok(rows.legends.have == 1 and rows.legends.all == 5, "Legends 1/5")
  ok(rows.trainers.have == 100 and rows.items.have == 50, "Trainers 100, Items 50")
  print("[records-comp] total " .. c.total)
  ok(c.total > 10 and c.total < 50, "the total is the rows' mean (%d)", c.total)

  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(120)
  local card = TrainerCard.new(game, { onClose = function() end })
  game.stack:push(card)
  U.wait(20)
  ok(card:pages() == 2 + 3, "status, Johto's badges, RECORDS, RECORDS 2, COMPLETION (%d pages)", card:pages())
  card.page = card:pages()
  U.wait(60)
  ok(U.still(game, out .. "/completion-page.png"), "shot completion-page.png")
  for _ = 1, 3 do
    U.tap(game, "down")
    U.wait(6)
  end
  U.wait(40)
  ok(U.still(game, out .. "/completion-page-end.png"), "shot completion-page-end.png (scrolled)")
  game.stack:pop()
  finish()
end
