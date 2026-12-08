-- Gleaming Moveset in the real game, plan PR 11: the egg lists on Crystal
-- from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/eggs.lua
--
-- Checks, on the game's own data: with MOVESETS GLEAMING every row's first
-- stage has all the row's moves and none of its drops, and no later stage
-- gets a list; CRYSTAL gives back exactly the list the game had; the
-- engine's breeding (Breeding.makeEgg, Crystal's Day-Care rules) hatches a
-- Cyndaquil egg knowing its father's Flare Blitz.
local Breeding = require("src.core.gen2.Breeding")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[eggs] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[eggs] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_moveset
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s)", tostring(entry and entry.state))
  if not (entry and entry.state == "loaded") then return finish() end
  local EggLists = require("mods.gleaming_moveset.src.EggLists")
  local data = game.data
  local pokemon = data.pokemon

  local function has(list, move)
    for _, m in ipairs(list or {}) do if m == move then return true end end
    return false
  end
  local function setMovesets(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_moveset = loader.modOptions.gleaming_moveset or {}
    loader.modOptions.gleaming_moveset.movesets = value
    loader.events:emit("mod.options_changed", { mod = "gleaming_moveset", key = "movesets", value = value })
  end

  -- CRYSTAL first, to see the game's own lists.
  setMovesets("CRYSTAL")
  local crystal = {}
  for id, def in pairs(pokemon) do
    if type(def) == "table" then
      crystal[id] = {}
      for i, m in ipairs(def.eggMoves or {}) do crystal[id][i] = m end
    end
  end
  setMovesets("GLEAMING")

  local rows = EggLists.byFirstStage(pokemon)
  local firsts, missing, kept, later = 0, 0, 0, 0
  for species, row in pairs(rows) do
    firsts = firsts + 1
    local list = pokemon[species].eggMoves
    for _, m in ipairs(row.add) do
      if not has(list, m) then missing = missing + 1; print("[eggs]   " .. species .. " lacks " .. m) end
    end
    for m in pairs(row.drop) do
      if has(list, m) then kept = kept + 1; print("[eggs]   " .. species .. " still has " .. m) end
    end
    for _, m in ipairs(crystal[species]) do
      if not row.drop[m] and not has(list, m) then
        missing = missing + 1; print("[eggs]   " .. species .. " lost Crystal's " .. m)
      end
    end
  end
  for _, line in ipairs(EggLists.LINES) do
    for _, s in ipairs(EggLists.words(line[1])) do
      if not rows[s] and #(pokemon[s].eggMoves or {}) ~= #crystal[s] then
        later = later + 1; print("[eggs]   later stage changed: " .. s)
      end
    end
  end
  ok(firsts >= 100, "%d first stages have a row", firsts)
  ok(missing == 0, "GLEAMING: every row's moves are there and Crystal's kept moves stay (%d missing)", missing)
  ok(kept == 0, "GLEAMING: no dropped move is left (%d left)", kept)
  ok(later == 0, "no later stage gets a list (%d did)", later)
  ok(rows.PICHU ~= nil and rows.PIKACHU == nil, "the Pikachu row goes to Pichu, the egg")
  local cynd = table.concat(pokemon.CYNDAQUIL.eggMoves, " ")
  ok(cynd == "CALM_MIND EXTRASENSORY FLARE_BLITZ", "Cyndaquil: %s", cynd)
  print("[eggs]   Magby: " .. table.concat(pokemon.MAGBY.eggMoves, " "))
  print("[eggs]   Natu: " .. table.concat(pokemon.NATU.eggMoves, " "))
  print("[eggs]   Yanma: " .. table.concat(pokemon.YANMA.eggMoves, " "))

  -- The engine's Day-Care rules: a Typhlosion father with Flare Blitz.
  local father = Mon.new(data, "TYPHLOSION", 50)
  father.moves = { { id = "FLARE_BLITZ", pp = 15, maxPp = 15 }, { id = "EMBER", pp = 25, maxPp = 25 } }
  local mother = Mon.new(data, "TYPHLOSION", 50)
  -- Pick DVs that make each one the gender it needs.
  local function sexed(mon, want)
    for attack = 0, 15 do
      mon.dvs = mon.dvs or {}
      mon.dvs.attack = attack
      if Breeding.genderOf(data, mon) == want then return true end
    end
  end
  ok(sexed(father, "male") and sexed(mother, "female"), "a male and a female Typhlosion")
  local egg = Breeding.makeEgg(data, father, mother, { rng = function() return 0 end })
  local knows = false
  for _, m in ipairs(egg and egg.moves or {}) do knows = knows or m.id == "FLARE_BLITZ" end
  ok(egg and egg.species == "CYNDAQUIL", "the egg is a Cyndaquil (%s)", tostring(egg and egg.species))
  ok(knows, "it knows its father's Flare Blitz")
  father.moves[1] = { id = "THRASH", pp = 20, maxPp = 20 }
  egg = Breeding.makeEgg(data, father, mother, { rng = function() return 0 end })
  knows = false
  for _, m in ipairs(egg and egg.moves or {}) do knows = knows or m.id == "THRASH" end
  ok(not knows, "and not Thrash, which the line dropped")

  setMovesets("CRYSTAL")
  local same = true
  for id, list in pairs(crystal) do
    local now = pokemon[id].eggMoves or {}
    if #now ~= #list then same = false end
    for i = 1, #list do if now[i] ~= list[i] then same = false end end
  end
  ok(same, "CRYSTAL: every egg list exactly as the game had it")
  setMovesets("GLEAMING")
  finish()
end
