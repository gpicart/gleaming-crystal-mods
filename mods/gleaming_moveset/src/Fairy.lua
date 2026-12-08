-- The Fairy type in Pokemon Crystal (docs/dev/moveset-plan.md, "The Fairy
-- type").  Its own module: nothing of the lists reaches in here, so it can
-- become a mod of its own one day.
--
-- Written by hand: the chart rows and the species' types are facts about
-- the later games.  The type is there whatever MOVESETS says, the same as
-- the moves.
--
-- What the player sees (gpicart picked it from real screenshots): the word
-- FAIRY, with no colour, as every one of Crystal's types; the summary, its
-- move screen and the battle's TYPE/ box print it through the engine's own
-- type names, and the Pokedex SEARCH wheel gets it as its last type, after
-- STEEL.
local Fairy = {}

Fairy.ID = "FAIRY"

-- The `type_chart` registry's type record.  `category` is the Gen 2 split
-- by type, which Gleaming Split overrides move by move; `index` is the type
-- byte, one past Crystal's last (DARK, 27), so Conversion 2 can pick it.
Fairy.TYPE = { name = "FAIRY", category = "special", index = 28 }

-- Matchup rows, x10 as Crystal's own.  Crystal applies each row on its own
-- and floors after it, so these sit with its rows and change none of them.
Fairy.MATCHUPS = {
  -- Fairy attacking.
  { "FAIRY", "FIGHTING", 20 }, { "FAIRY", "DRAGON", 20 }, { "FAIRY", "DARK", 20 },
  { "FAIRY", "FIRE", 5 }, { "FAIRY", "POISON", 5 }, { "FAIRY", "STEEL", 5 },
  -- Fairy defending.
  { "POISON", "FAIRY", 20 }, { "STEEL", "FAIRY", 20 },
  { "FIGHTING", "FAIRY", 5 }, { "BUG", "FAIRY", 5 }, { "DARK", "FAIRY", 5 },
  { "DRAGON", "FAIRY", 0 },
}

-- Crystal's species that are Fairy in the later games.  Crystal writes a
-- single type twice.
Fairy.SPECIES = {
  CLEFAIRY = { "FAIRY", "FAIRY" }, CLEFABLE = { "FAIRY", "FAIRY" },
  CLEFFA = { "FAIRY", "FAIRY" }, TOGEPI = { "FAIRY", "FAIRY" },
  SNUBBULL = { "FAIRY", "FAIRY" }, GRANBULL = { "FAIRY", "FAIRY" },
  JIGGLYPUFF = { "NORMAL", "FAIRY" }, WIGGLYTUFF = { "NORMAL", "FAIRY" },
  IGGLYBUFF = { "NORMAL", "FAIRY" },
  TOGETIC = { "FAIRY", "FLYING" },
  MARILL = { "WATER", "FAIRY" }, AZUMARILL = { "WATER", "FAIRY" },
  MR__MIME = { "PSYCHIC_TYPE", "FAIRY" },
}

-- Crystal's moves that are Fairy in the later games.
Fairy.MOVES = { "CHARM", "SWEET_KISS", "MOONLIGHT" }

-- The Pokedex SEARCH wheel's name for it, padded to eight columns the way
-- Crystal's own are (" WATER  ").
Fairy.SEARCH_NAME = " FAIRY  "

-- Registers the type, its rows, the species and the moves.  A species or a
-- move the game's data lacks is passed over (no Crystal import lacks one;
-- a test's small dataset does).
function Fairy.register(content)
  content.type_chart:register(Fairy.ID, Fairy.TYPE)
  for _, row in ipairs(Fairy.MATCHUPS) do
    content.type_chart:register(row[1] .. ">" .. row[2], { multiplier = row[3] })
  end
  for species, types in pairs(Fairy.SPECIES) do
    if content.pokemon:get(species) ~= nil then
      content.pokemon:patch(species, { types = { types[1], types[2] } })
    end
  end
  for _, move in ipairs(Fairy.MOVES) do
    if content.moves:get(move) ~= nil then
      content.moves:patch(move, { type = Fairy.ID })
    end
  end
end

-- The Pokedex SEARCH wheel (engine/pokedex/pokedex.asm, ported in
-- src/ui/gen2/PokedexMenu.lua) is a fixed list of Crystal's 17 types whose
-- names come from the ROM's strings, and no hook reaches it: FAIRY joins
-- the list once, and its name is answered here.
function Fairy.installSearch(Patch, PokedexMenu)
  local list = PokedexMenu.SEARCH_TYPES
  local present = false
  for _, id in ipairs(list) do present = present or id == Fairy.ID end
  if not present then list[#list + 1] = Fairy.ID end
  Patch.wrap(PokedexMenu, "searchTypeName", "gleaming_moveset.fairy_search", function(original, self, slot)
    if PokedexMenu.SEARCH_TYPES[(self.searchType and self.searchType[slot]) or 0] == Fairy.ID then
      return Fairy.SEARCH_NAME
    end
    return original(self, slot)
  end)
end

return Fairy
