-- The 132 abilities Crystal's 251 Pokemon have in the later games: the id,
-- the name in mixed case, the generation it came in, and the summary's line.
-- The names are the games'; the lines are this mod's own words, at most two
-- rows of 18 letters each (Abilities.rows), for Crystal's 20-tile screen.
--
-- Which rules are coded is `works` (filled by the waves, docs/dev/
-- abilities-plan.md): an ability not there is shown and does nothing.
local Abilities = {}

Abilities.ROW = 18   -- letters in a row of the summary's line
Abilities.ROWS = 2   -- rows

-- { id, name, generation, line }, in the order the games numbered them.
Abilities.LIST = {
  { "STENCH", "Stench", 3, "May make the foe flinch on a hit." },
  { "DRIZZLE", "Drizzle", 3, "Summons rain on entering battle." },
  { "SPEED_BOOST", "Speed Boost", 3, "Speed rises at each turn's end." },
  { "BATTLE_ARMOR", "Battle Armor", 3, "Blocks critical hits." },
  { "STURDY", "Sturdy", 3, "Survives a full-HP hit with 1 HP." },
  { "DAMP", "Damp", 3, "Stops moves that explode." },
  { "LIMBER", "Limber", 3, "Can't be paralyzed." },
  { "SAND_VEIL", "Sand Veil", 3, "Evasion rises in a sandstorm." },
  { "STATIC", "Static", 3, "Contact may paralyze foes." },
  { "VOLT_ABSORB", "Volt Absorb", 3, "Electric moves heal it instead." },
  { "WATER_ABSORB", "Water Absorb", 3, "Water moves heal it instead." },
  { "OBLIVIOUS", "Oblivious", 3, "Immune to Attract and Taunt." },
  { "CLOUD_NINE", "Cloud Nine", 3, "Cancels the weather's effects." },
  { "COMPOUND_EYES", "Compound Eyes", 3, "Raises the accuracy of moves." },
  { "INSOMNIA", "Insomnia", 3, "Can't fall asleep." },
  { "IMMUNITY", "Immunity", 3, "Can't be poisoned." },
  { "FLASH_FIRE", "Flash Fire", 3, "Fire moves power up its own Fire." },
  { "SHIELD_DUST", "Shield Dust", 3, "Blocks moves' added effects." },
  { "OWN_TEMPO", "Own Tempo", 3, "Can't be confused." },
  { "SUCTION_CUPS", "Suction Cups", 3, "Can't be forced out of battle." },
  { "INTIMIDATE", "Intimidate", 3, "Lowers the foe's Attack on entry." },
  { "SHADOW_TAG", "Shadow Tag", 3, "Stops the foe from fleeing." },
  { "LEVITATE", "Levitate", 3, "Floats: Ground moves miss." },
  { "EFFECT_SPORE", "Effect Spore", 3, "Touch may poison, paralyze or sleep." },
  { "SYNCHRONIZE", "Synchronize", 3, "Passes burn, poison, paralysis." },
  { "CLEAR_BODY", "Clear Body", 3, "Foes can't lower its stats." },
  { "NATURAL_CURE", "Natural Cure", 3, "Status heals when it switches out." },
  { "LIGHTNING_ROD", "Lightning Rod", 3, "Draws Electric moves; Sp. Atk up." },
  { "SERENE_GRACE", "Serene Grace", 3, "Added effects come more often." },
  { "SWIFT_SWIM", "Swift Swim", 3, "Speed doubles in the rain." },
  { "CHLOROPHYLL", "Chlorophyll", 3, "Speed doubles in harsh sunlight." },
  { "ILLUMINATE", "Illuminate", 3, "Its accuracy can't be lowered." },
  { "TRACE", "Trace", 3, "Copies the foe's ability on entry." },
  { "HUGE_POWER", "Huge Power", 3, "Doubles its Attack stat." },
  { "POISON_POINT", "Poison Point", 3, "Contact may poison the attacker." },
  { "INNER_FOCUS", "Inner Focus", 3, "Never flinches; no Intimidate." },
  { "MAGMA_ARMOR", "Magma Armor", 3, "Can't be frozen." },
  { "WATER_VEIL", "Water Veil", 3, "Can't be burned." },
  { "MAGNET_PULL", "Magnet Pull", 3, "Stops Steel foes from fleeing." },
  { "SOUNDPROOF", "Soundproof", 3, "Immune to sound-based moves." },
  { "RAIN_DISH", "Rain Dish", 3, "Recovers HP in the rain." },
  { "SAND_STREAM", "Sand Stream", 3, "Starts a sandstorm on entry." },
  { "PRESSURE", "Pressure", 3, "Foes' moves use more PP." },
  { "THICK_FAT", "Thick Fat", 3, "Halves Fire and Ice damage." },
  { "EARLY_BIRD", "Early Bird", 3, "Wakes up twice as fast." },
  { "FLAME_BODY", "Flame Body", 3, "Contact may burn the attacker." },
  { "RUN_AWAY", "Run Away", 3, "Always escapes from wild Pokemon." },
  { "KEEN_EYE", "Keen Eye", 3, "Its accuracy can't be lowered." },
  { "HYPER_CUTTER", "Hyper Cutter", 3, "Its Attack can't be lowered." },
  { "PICKUP", "Pickup", 3, "May pick up an item." },
  { "HUSTLE", "Hustle", 3, "More Attack, less accuracy." },
  { "CUTE_CHARM", "Cute Charm", 3, "Contact may infatuate foes." },
  { "PLUS", "Plus", 3, "Sp. Atk up beside a Plus or Minus." },
  { "STICKY_HOLD", "Sticky Hold", 3, "Its held item can't be taken." },
  { "SHED_SKIN", "Shed Skin", 3, "May heal its status each turn." },
  { "GUTS", "Guts", 3, "Attack rises when it has a status." },
  { "MARVEL_SCALE", "Marvel Scale", 3, "Defense rises when it has a status." },
  { "LIQUID_OOZE", "Liquid Ooze", 3, "Draining moves hurt the drainer." },
  { "OVERGROW", "Overgrow", 3, "Grass moves up when HP is low." },
  { "BLAZE", "Blaze", 3, "Fire moves up when HP is low." },
  { "TORRENT", "Torrent", 3, "Water moves up when HP is low." },
  { "SWARM", "Swarm", 3, "Bug moves up when HP is low." },
  { "ROCK_HEAD", "Rock Head", 3, "Takes no recoil damage." },
  { "DROUGHT", "Drought", 3, "Turns the sunlight harsh on entry." },
  { "ARENA_TRAP", "Arena Trap", 3, "Grounded foes can't flee." },
  { "VITAL_SPIRIT", "Vital Spirit", 3, "Can't fall asleep." },
  { "SHELL_ARMOR", "Shell Armor", 3, "Blocks critical hits." },
  { "TANGLED_FEET", "Tangled Feet", 4, "Evasion rises when confused." },
  { "RIVALRY", "Rivalry", 4, "Stronger against the same gender." },
  { "STEADFAST", "Steadfast", 4, "Speed rises when it flinches." },
  { "SNOW_CLOAK", "Snow Cloak", 4, "Evasion rises in a hailstorm." },
  { "GLUTTONY", "Gluttony", 4, "Eats its pinch Berry sooner." },
  { "ANGER_POINT", "Anger Point", 4, "A critical hit maxes its Attack." },
  { "UNBURDEN", "Unburden", 4, "Speed doubles if its item is used." },
  { "DRY_SKIN", "Dry Skin", 4, "Water heals it; Fire and sun hurt." },
  { "DOWNLOAD", "Download", 4, "Raises an attack stat on entry." },
  { "IRON_FIST", "Iron Fist", 4, "Powers up punching moves." },
  { "ADAPTABILITY", "Adaptability", 4, "Same-type moves get stronger." },
  { "SKILL_LINK", "Skill Link", 4, "Multi-hit moves hit five times." },
  { "HYDRATION", "Hydration", 4, "Heals its status in the rain." },
  { "SOLAR_POWER", "Solar Power", 4, "Sp. Atk up in sun, but HP drops." },
  { "QUICK_FEET", "Quick Feet", 4, "Speed rises when it has a status." },
  { "SNIPER", "Sniper", 4, "Critical hits do even more damage." },
  { "MAGIC_GUARD", "Magic Guard", 4, "Only attacks can damage it." },
  { "NO_GUARD", "No Guard", 4, "Every move used by or on it hits." },
  { "TECHNICIAN", "Technician", 4, "Powers up its weaker moves." },
  { "LEAF_GUARD", "Leaf Guard", 4, "No status in harsh sunlight." },
  { "MOLD_BREAKER", "Mold Breaker", 4, "Moves ignore the foe's ability." },
  { "SUPER_LUCK", "Super Luck", 4, "Lands critical hits more often." },
  { "AFTERMATH", "Aftermath", 4, "Hurts the attacker when knocked out." },
  { "ANTICIPATION", "Anticipation", 4, "Senses the foe's dangerous moves." },
  { "FOREWARN", "Forewarn", 4, "Reveals the foe's strongest move." },
  { "UNAWARE", "Unaware", 4, "Ignores the foe's stat changes." },
  { "TINTED_LENS", "Tinted Lens", 4, "Not-very-effective moves hit harder." },
  { "FILTER", "Filter", 4, "Super-effective hits do less." },
  { "SCRAPPY", "Scrappy", 4, "Normal/Fighting moves hit Ghosts." },
  { "ICE_BODY", "Ice Body", 4, "Recovers HP in a hailstorm." },
  { "HONEY_GATHER", "Honey Gather", 4, "May gather Honey after battle." },
  { "FRISK", "Frisk", 4, "Checks the foe's held item." },
  { "RECKLESS", "Reckless", 4, "Powers up moves with recoil." },
  { "PICKPOCKET", "Pickpocket", 5, "Steals the item of a foe that hits." },
  { "SHEER_FORCE", "Sheer Force", 5, "No added effects, more power." },
  { "CONTRARY", "Contrary", 5, "Stat changes work the other way." },
  { "UNNERVE", "Unnerve", 5, "Foes can't eat their Berries." },
  { "DEFIANT", "Defiant", 5, "Attack up sharply if a stat drops." },
  { "CURSED_BODY", "Cursed Body", 5, "May disable a move that hits it." },
  { "HEALER", "Healer", 5, "May heal an ally's status." },
  { "FRIEND_GUARD", "Friend Guard", 5, "Lessens damage taken by allies." },
  { "WEAK_ARMOR", "Weak Armor", 5, "Hit: Defense down and Speed up." },
  { "LIGHT_METAL", "Light Metal", 5, "Halves its own weight." },
  { "MULTISCALE", "Multiscale", 5, "Takes less damage at full HP." },
  { "HARVEST", "Harvest", 5, "May grow its used Berry again." },
  { "TELEPATHY", "Telepathy", 5, "Dodges its allies' attacks." },
  { "MOODY", "Moody", 5, "Each turn one stat up, one down." },
  { "OVERCOAT", "Overcoat", 5, "Immune to weather and powder." },
  { "POISON_TOUCH", "Poison Touch", 5, "Its contact may poison the foe." },
  { "REGENERATOR", "Regenerator", 5, "Heals a third of HP on switch out." },
  { "BIG_PECKS", "Big Pecks", 5, "Its Defense can't be lowered." },
  { "SAND_RUSH", "Sand Rush", 5, "Speed doubles in a sandstorm." },
  { "WONDER_SKIN", "Wonder Skin", 5, "Status moves often miss it." },
  { "ANALYTIC", "Analytic", 5, "Stronger when it moves last." },
  { "IMPOSTER", "Imposter", 5, "Transforms into the foe on entry." },
  { "INFILTRATOR", "Infiltrator", 5, "Ignores screens and Substitute." },
  { "MOXIE", "Moxie", 5, "Attack rises when it KOs a foe." },
  { "JUSTIFIED", "Justified", 5, "Attack rises if hit by Dark moves." },
  { "RATTLED", "Rattled", 5, "Speed up if hit by Bug, Ghost, Dark." },
  { "MAGIC_BOUNCE", "Magic Bounce", 5, "Reflects status moves back." },
  { "SAP_SIPPER", "Sap Sipper", 5, "Grass moves raise its Attack." },
  { "PRANKSTER", "Prankster", 5, "Status moves go first." },
  { "SAND_FORCE", "Sand Force", 5, "Rock, Ground, Steel up in sand." },
  { "COMPETITIVE", "Competitive", 6, "Sp. Atk up sharply if a stat drops." },
  { "NEUTRALIZING_GAS", "Neutralizing Gas", 8, "Stops every other ability." },
}

Abilities.BY_ID = {}
Abilities.ORDER = {}
for i, row in ipairs(Abilities.LIST) do
  local id = row[1]
  Abilities.ORDER[i] = id
  Abilities.BY_ID[id] = { id = id, name = row[2], gen = row[3], text = row[4], index = i }
end

-- The rules coded so far, by id.  Each wave adds its own.
Abilities.WORKS = {}

function Abilities.exists(id) return Abilities.BY_ID[id] ~= nil end

function Abilities.name(id)
  local a = Abilities.BY_ID[id]
  return a and a.name or nil
end

function Abilities.text(id)
  local a = Abilities.BY_ID[id]
  return a and a.text or nil
end

function Abilities.works(id) return Abilities.WORKS[id] == true end

-- A line cut into rows of at most `width` letters, by words.  Returns the
-- list of rows.
function Abilities.rows(text, width)
  width = width or Abilities.ROW
  local rows = {}
  for word in tostring(text or ""):gmatch("%S+") do
    local last = rows[#rows]
    if last and #last + 1 + #word <= width then
      rows[#rows] = last .. " " .. word
    else
      rows[#rows + 1] = word
    end
  end
  return rows
end

return Abilities
