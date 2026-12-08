-- Gleaming Moveset in the real game, PRs 9 and 10 (plan, "The lists"): the
-- level-up lists of Crystal's 251 and the evolution moves, Crystal from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/lists.lua
--
-- Checks: every list of the mod is the game's list with MOVESETS
-- GLEAMING, every row names a move of the game, Ditto, Unown, Wobbuffet
-- and Smeargle keep Crystal's; the review's Electabuzz; a Pokemon the game makes knows Gleaming's
-- moves; CRYSTAL gives Crystal's lists back with no restart; an Ekans
-- evolving into Arbok on the evolution screen learns Crunch, Fire Fang and
-- Thunder Fang.  Screenshots in SHOT_DIR.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")
local Lists = require("mods.gleaming_moveset.src.Lists")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[lists] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[lists] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_moveset
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.failure and (": " .. tostring(entry.failure)) or "")
  if not (entry and entry.state == "loaded") then return finish() end
  if not (game.save and game.world) then U.newGame(game) end
  local data = game.data
  local exports = loader.exports.gleaming_moveset
  ok(exports.mode() == "GLEAMING", "MOVESETS is GLEAMING")

  -- The lists in the game's data.
  local crystalDitto = #data.pokemon.DITTO.levelMoves
  local same, total, unknown = 0, 0, {}
  for species, rows in pairs(Lists.LEVEL) do
    total = total + 1
    local have = data.pokemon[species] and data.pokemon[species].levelMoves or {}
    local match = #have == #rows
    for i, row in ipairs(rows) do
      if not data.moves[row[2]] then unknown[#unknown + 1] = species .. ":" .. row[2] end
      local h = have[i]
      match = match and h ~= nil and h.level == row[1] and h.move == row[2]
    end
    if match then same = same + 1 end
  end
  ok(total == 247 and same == total, "%d of %d lists are the game's", same, total)
  ok(#unknown == 0, "every row names a move of the game (%s)", table.concat(unknown, " "))
  local keep = true
  for _, species in ipairs({ "DITTO", "UNOWN", "WOBBUFFET", "SMEARGLE" }) do
    keep = keep and Lists.LEVEL[species] == nil and #data.pokemon[species].levelMoves >= 1
  end
  ok(keep and crystalDitto >= 1, "Ditto, Unown, Wobbuffet and Smeargle keep Crystal's lists")

  local function knows(mon, id)
    for _, m in ipairs(mon.moves) do if m.id == id then return true end end
    return false
  end
  local pika = Mon.new(data, "PIKACHU", 50)
  ok(knows(pika, "THUNDER") and knows(pika, "WILD_CHARGE"),
    "a level 50 Pikachu the game makes knows Thunder and Wild Charge")
  local buzz = Mon.new(data, "ELECTABUZZ", 55)
  ok(knows(buzz, "THUNDER") and knows(buzz, "FIRE_PUNCH"), "a level 55 Electabuzz knows Thunder (the review)")
  local gator = Mon.new(data, "FERALIGATR", 60)
  ok(knows(gator, "CLOSE_COMBAT") and knows(gator, "WAVE_CRASH"),
    "a level 60 Feraligatr knows Close Combat and Wave Crash")
  local clef = Mon.new(data, "CLEFABLE", 44)
  ok(knows(clef, "MOONBLAST") and knows(clef, "HEAL_BELL"), "a level 44 Clefable knows Moonblast and Heal Bell")

  local function setMovesets(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_moveset = loader.modOptions.gleaming_moveset or {}
    loader.modOptions.gleaming_moveset.movesets = value
    loader.events:emit("mod.options_changed", { mod = "gleaming_moveset", key = "movesets", value = value })
  end
  setMovesets("CRYSTAL")
  local crystalPika = Mon.new(data, "PIKACHU", 50)
  ok(not knows(crystalPika, "WILD_CHARGE"), "CRYSTAL: Pikachu's list is Crystal's again, no restart")
  setMovesets("GLEAMING")
  ok(knows(Mon.new(data, "PIKACHU", 50), "WILD_CHARGE"), "GLEAMING again")

  -- An evolution on the game's own screen.
  local ekans = Mon.new(data, "EKANS", 23, { moves = { { id = "WRAP", pp = 20, maxPp = 20 } } })
  ekans.moves = { { id = "WRAP", pp = 20, maxPp = 20 } }
  game.save.party = { ekans }
  local row
  for _, r in ipairs(data.pokemon.EKANS.evolutions or {}) do if r.into == "ARBOK" then row = r end end
  ok(row ~= nil, "Ekans evolves into Arbok in the game's data")
  if not row then return finish() end
  local base = game.stack:top()
  local anim = Screens.push(game, "Gen2EvolutionAnim", { mon = ekans, entry = row, index = 1,
    party = game.save.party, save = game.save, onDone = function() game.stack:pop() end })
  local shots, frame = 0, 0
  while game.stack:top() ~= base and frame < 6000 do
    frame = frame + 1
    if anim.phase == "learn" and anim.lines and shots < #anim.learned and shots < 3 then
      shots = shots + 1
      U.wait(20)
      ok(U.shot(game, out .. ("/evolucion-%d.png"):format(shots)), "shot evolucion-%d.png", shots)
    end
    if frame % 30 == 0 then U.tap(game, "a") end
    U.wait(1)
  end
  local arbok = game.save.party[1]
  ok(arbok.species == "ARBOK", "Ekans became Arbok (%s)", tostring(arbok.species))
  ok(knows(arbok, "CRUNCH") and knows(arbok, "FIRE_FANG") and knows(arbok, "THUNDER_FANG") and knows(arbok, "WRAP"),
    "Arbok learned Crunch, Fire Fang and Thunder Fang on evolving and kept Wrap")
  finish()
end
