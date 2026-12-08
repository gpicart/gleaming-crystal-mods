-- Writes the mod's level-up lists from Gleaming Crystal's own (gpicart's
-- work, cart/runtime/learnsets/ in gpicart/gleaming-crystal), for the
-- species Crystal has, in a range of Crystal's dex.
--
--   luajit mods/gleaming_moveset/tests/tools/lists_from_gleaming.lua \
--     <gleaming-crystal checkout> <first> <last> <NAME> > src/lists/<Name>.lua
--
-- Run from the repository's root with .upstream/ in place (tools/upstream.sh):
-- Crystal's species and move names come from gen1recomp's manifest.  The
-- few moves Gleaming renamed or merged get Crystal's name (RENAME, and
-- MERGED where the merged move was two or three of Crystal's).  Ditto,
-- Unown, Wobbuffet and Smeargle keep Crystal's lists (KEEP).  The lines
-- Gleaming wrote for a last stage Crystal lacks get the changes of their
-- review (src/lists/Review.lua, plan PR 10).
local GLEAMING, FIRST, LAST, NAME = arg[1], tonumber(arg[2]), tonumber(arg[3]), arg[4]
assert(GLEAMING and FIRST and LAST and NAME, "usage: lists_from_gleaming.lua <gleaming-crystal> <first> <last> <NAME>")
package.path = GLEAMING .. "/?.lua;.upstream/?.lua;./?.lua;" .. package.path

local Learnsets = require("cart.runtime.Learnsets")
local Json = require("src.link.Json")
local Moves = require("mods.gleaming_moveset.src.Moves")
local Review = require("mods.gleaming_moveset.src.lists.Review")

local f = assert(io.open(".upstream/tools/rom_manifest_crystal.json", "r"))
local manifest = Json.decode(f:read("*a"))
f:close()
local crystalMoves = {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end
local known = {}
for _, id in ipairs(Moves.ORDER) do known[id] = true end

-- Gleaming's id -> Crystal's, the same move under another name.
local RENAME = {
  FEINT_ATTACK = "FAINT_ATTACK", BUBBLE_BEAM = "BUBBLEBEAM", SOLAR_BEAM = "SOLARBEAM",
  SONIC_BOOM = "SONICBOOM", DOUBLE_SLAP = "DOUBLESLAP",
}
-- Crystal's lists stay (the plan: their moves are their gimmick).
local KEEP = { DITTO = true, UNOWN = true, WOBBUFFET = true, SMEARGLE = true }
-- Gleaming's merged moves -> the one of Crystal's that fits the species.
local MERGED = {
  FURY_STRIKES = { default = "FURY_ATTACK",
    MANKEY = "FURY_SWIPES", PRIMEAPE = "FURY_SWIPES", MEOWTH = "FURY_SWIPES", PERSIAN = "FURY_SWIPES",
    SENTRET = "FURY_SWIPES", FURRET = "FURY_SWIPES", AIPOM = "FURY_SWIPES", SNEASEL = "FURY_SWIPES",
    TEDDIURSA = "FURY_SWIPES", URSARING = "FURY_SWIPES" },
  HEALINGLIGHT = { default = "SYNTHESIS",
    CLEFAIRY = "MOONLIGHT", CLEFABLE = "MOONLIGHT", JIGGLYPUFF = "MOONLIGHT", WIGGLYTUFF = "MOONLIGHT",
    BUTTERFREE = "MORNING_SUN", CLEFFA = "MOONLIGHT", IGGLYBUFF = "MOONLIGHT", UMBREON = "MOONLIGHT",
    ESPEON = "MORNING_SUN" },
  FRESH_SNACK = { default = "SOFTBOILED", MILTANK = "MILK_DRINK" },
}

local function crystalName(species, move)
  if RENAME[move] then return RENAME[move] end
  if MERGED[move] then return MERGED[move][species] or MERGED[move].default end
  return move
end

-- The level-1 rows a stage gains on evolving: written at 1 for it and not
-- at all for the stage before it (Gleaming's evolution moves).
local function evolutionMoves()
  local out = {}
  for _, name in ipairs(Learnsets.SOURCES) do
    local data = require("cart.runtime.learnsets." .. name)
    for _, line in ipairs(data.LINES or {}) do
      for stage = 2, #line.species do
        for _, row in ipairs(line.rows) do
          if row[stage + 1] == 1 and row[stage] == nil then
            local species = line.species[stage]
            out[species] = out[species] or {}
            table.insert(out[species], row[1])
          end
        end
      end
    end
  end
  return out
end

local evolve = evolutionMoves()
local lines = {
  "-- " .. NAME .. "'s level-up lists with MOVESETS GLEAMING: Gleaming Crystal's own",
  "-- (gpicart/gleaming-crystal, cart/runtime/learnsets/), Crystal's dex " .. FIRST .. " to " .. LAST .. ",",
  "-- written by tests/tools/lists_from_gleaming.lua.  Rows are { level, move }; a",
  "-- species' EVOLVE moves are taught when it evolves (plan, \"The lists\").",
  "return {",
  "  LEVEL = {",
}
local evolveOut = {}
for i = FIRST, LAST do
  local species = manifest.constants.speciesOrder[i]
  local list = not KEEP[species] and Learnsets.listFor(species, nil)
  local review = list and Review.LEVEL[species]
  if review then
    for _, row in ipairs(list) do row.level = review.move and review.move[row.move] or row.level end
    for _, add in ipairs(review.add or {}) do list[#list + 1] = { level = add[1], move = add[2], first = true } end
    -- Level order; an added level-1 row goes first, as an evolution move.
    for k, row in ipairs(list) do row.i = row.first and 0 or k end
    table.sort(list, function(a, b)
      if a.level ~= b.level then return a.level < b.level end
      return a.i < b.i
    end)
  end
  if list then
    local rows = {}
    for _, row in ipairs(list) do
      local move = crystalName(species, row.move)
      assert(crystalMoves[move] or known[move], species .. ": no move " .. move)
      assert(row.level <= 65, species .. ": a row above 65")
      rows[#rows + 1] = ("{ %d, %q }"):format(row.level, move)
    end
    lines[#lines + 1] = "    " .. species .. " = {"
    for k = 1, #rows, 4 do
      lines[#lines + 1] = "      " .. table.concat(rows, ", ", k, math.min(k + 3, #rows)) .. ","
    end
    lines[#lines + 1] = "    },"
    local evolves = evolve[species] or Review.EVOLVE[species]
    if evolve[species] and Review.EVOLVE[species] then
      evolves = {}
      for _, move in ipairs(evolve[species]) do evolves[#evolves + 1] = move end
      for _, move in ipairs(Review.EVOLVE[species]) do evolves[#evolves + 1] = move end
    end
    if evolves then
      local moves = {}
      for _, move in ipairs(evolves) do moves[#moves + 1] = ("%q"):format(crystalName(species, move)) end
      evolveOut[#evolveOut + 1] = "    " .. species .. " = { " .. table.concat(moves, ", ") .. " },"
    end
  end
end
lines[#lines + 1] = "  },"
lines[#lines + 1] = "  EVOLVE = {"
for _, l in ipairs(evolveOut) do lines[#lines + 1] = l end
lines[#lines + 1] = "  },"
lines[#lines + 1] = "}"
print(table.concat(lines, "\n"))
