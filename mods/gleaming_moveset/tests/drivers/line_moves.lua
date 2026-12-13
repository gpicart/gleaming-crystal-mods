-- The line's moves in the real game (docs/dev/helpers-plan.md, gleaming_moveset
-- PR 1): Crystal from the player's own ROM, the mods loaded by gen1recomp's
-- loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/line_moves.lua
--
-- Checks, on the game's own data: with MOVESETS GLEAMING `lineMoves` gives
-- every evolved species its pre-evolutions' moves and leaves the species'
-- list as it is; a party Pokemon of one of those lines is offered a line
-- move by a Rare Candy, a battle's experience and the Day-Care; a wild one
-- is built from its own list; Gleaming Comforts' RELEARN and Gleaming Dex's
-- Moves tab read the full list; with CRYSTAL the same rule runs on
-- Crystal's lists.
local Mon = require("src.battle.gen2.Mon")
local ItemEffects = require("src.core.gen2.ItemEffects")
local Breeding = require("src.core.gen2.Breeding")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[line] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[line] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_moveset
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s)", tostring(entry and entry.state))
  if not (entry and entry.state == "loaded") then return finish() end
  local x = (loader.exports and loader.exports.gleaming_moveset) or {}
  ok(type(x.lineMoves) == "function", "lineMoves is exported")
  if type(x.lineMoves) ~= "function" then return finish() end
  local data = game.data
  local pokemon = data.pokemon
  local function setMovesets(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_moveset = loader.modOptions.gleaming_moveset or {}
    loader.modOptions.gleaming_moveset.movesets = value
    loader.events:emit("mod.options_changed", { mod = "gleaming_moveset", key = "movesets", value = value })
  end
  local function moves(rows)
    local set = {}
    for _, r in ipairs(rows or {}) do set[r.move] = r.level end
    return set
  end
  setMovesets("GLEAMING")

  -- Every species: the full list holds every own row, at its own level.
  local evolved, extra, wrongOwn, names = 0, 0, 0, {}
  local best
  for species, def in pairs(pokemon) do
    if type(def) == "table" and def.levelMoves then
      local full = x.lineMoves(species)
      local rowsSeen = {}
      for _, r in ipairs(full) do rowsSeen[r.level .. ":" .. r.move] = true end
      for _, r in ipairs(def.levelMoves) do
        if not rowsSeen[r.level .. ":" .. r.move] then wrongOwn = wrongOwn + 1 end
      end
      if #full > #def.levelMoves then
        evolved = evolved + 1
        extra = extra + #full - #def.levelMoves
        names[#names + 1] = species
        local own = moves(def.levelMoves)
        for _, r in ipairs(full) do
          if not own[r.move] and r.level > 5 and (not best or species < best.species
              or (species == best.species and r.level > best.level)) then
            best = { species = species, move = r.move, level = r.level }
          end
        end
      end
    end
  end
  table.sort(names)
  ok(wrongOwn == 0, "own rows stay at their own level (%d missing)", wrongOwn)
  ok(evolved > 0, "%d species get %d moves from their line: %s", evolved, extra, table.concat(names, " "))

  -- One of them: a move of its line it does not learn itself.
  local pick = best
  ok(pick ~= nil, "a line move to check: %s's %s at %s", tostring(pick and pick.species),
    tostring(pick and pick.move), tostring(pick and pick.level))
  if not pick then return finish() end
  local SPECIES = pick.species
  local own = moves(pokemon[SPECIES].levelMoves)
  local function newMon(level)
    local mon = Mon.new(data, SPECIES, level)
    mon.moves = { { id = "SPLASH", pp = 40, maxPp = 40 } }
    return mon
  end

  local mon = newMon(pick.level - 1)
  local candy = ItemEffects.useOnMon("RARE_CANDY", mon, data, { game = game })
  local learned = table.concat((candy and candy.learned) or {}, " ")
  ok(learned:find(pick.move, 1, true) ~= nil, "a Rare Candy to %d offers %s (%s)", pick.level, pick.move, learned)

  mon = newMon(pick.level - 1)
  local growth = Mon.growthFor(data, pokemon[SPECIES].growthRate)
  local need = Mon.experienceForLevel(growth, pick.level) - (mon.experience or 0)
  local gained = Mon.gainExperience(mon, need, data)
  learned = table.concat((gained and gained.learned) or {}, " ")
  ok(gained and gained.to == pick.level and learned:find(pick.move, 1, true) ~= nil,
    "a battle's experience to %d offers %s (%s)", pick.level, pick.move, learned)

  mon = newMon(pick.level)
  Breeding.learnMovesFromDayCare(data, mon, pick.level - 1, pick.level)
  local known = {}
  for _, m in ipairs(mon.moves) do known[#known + 1] = m.id end
  ok(table.concat(known, " "):find(pick.move, 1, true) ~= nil, "the Day-Care's level teaches %s (%s)",
    pick.move, table.concat(known, " "))

  local wild = Mon.new(data, SPECIES, 60)
  local wildOwn = true
  for _, m in ipairs(wild.moves or {}) do if not own[m.id] then wildOwn = false end end
  ok(wildOwn, "a wild one knows only its own moves")

  -- RELEARN and the Dex, when installed.
  local comforts = loader.mods.gleaming_comforts
  if comforts and comforts.state == "loaded" then
    local Relearn = require("mods.gleaming_comforts.src.Relearn")
    local list = Relearn.movesFor(data, newMon(60), x.lineMoves)
    ok(table.concat(list, " "):find(pick.move, 1, true) ~= nil, "RELEARN offers %s", pick.move)
  end
  local dex = loader.mods.gleaming_dex
  if dex and dex.state == "loaded" then
    local Screen = require("mods.gleaming_dex.src.Screen")
    local rows = Screen.lineMoves and Screen.lineMoves(SPECIES)
    ok(rows and #rows == #x.lineMoves(SPECIES), "the Dex's Moves tab reads the full list")
  end

  -- CRYSTAL: the same rule on Crystal's lists (Victreebel gets Weepinbell's
  -- and Bellsprout's moves).
  setMovesets("CRYSTAL")
  local vOwn = moves(pokemon.VICTREEBEL.levelMoves)
  local vPick
  for _, r in ipairs(x.lineMoves("VICTREEBEL")) do
    if not vOwn[r.move] and r.level > 5 and (not vPick or r.level > vPick.level) then vPick = r end
  end
  ok(vPick ~= nil, "CRYSTAL: Victreebel has a line move (%s at %s)", tostring(vPick and vPick.move),
    tostring(vPick and vPick.level))
  local crystalSpecies = 0
  for species, def in pairs(pokemon) do
    if type(def) == "table" and def.levelMoves and #x.lineMoves(species) > #def.levelMoves then
      crystalSpecies = crystalSpecies + 1
    end
  end
  ok(crystalSpecies > evolved, "CRYSTAL: %d species get moves from their line", crystalSpecies)
  if vPick then
    mon = Mon.new(data, "VICTREEBEL", vPick.level - 1)
    mon.moves = { { id = "SPLASH", pp = 40, maxPp = 40 } }
    candy = ItemEffects.useOnMon("RARE_CANDY", mon, data, { game = game })
    learned = table.concat((candy and candy.learned) or {}, " ")
    ok(learned:find(vPick.move, 1, true) ~= nil, "CRYSTAL: a Rare Candy to %d offers %s (%s)", vPick.level,
      vPick.move, learned)
  end
  setMovesets("GLEAMING")
  finish()
end
