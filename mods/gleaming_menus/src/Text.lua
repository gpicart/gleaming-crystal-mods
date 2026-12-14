-- Names in mixed case, as Gleaming shows them in the game's 8x8 font
-- (gleaming_party's Party.mixedCase, the same rule).
local Text = {}

-- Words that stay in capitals in a mixed-case name.
Text.KEEP = { HP = true, PP = true, TM = true, HM = true, EXP = true, SS = true, BLK = true, PC = true, GS = true }

-- "SUPER POTION" -> "Super Potion", "KING'S ROCK" -> "King's Rock",
-- "DOUBLE-EDGE" -> "Double-Edge", "HP UP" -> "HP Up", "POK\195\169DEX" ->
-- "Pok\195\169dex".  A name that already has lower case (but for the accent)
-- is left as it is.  The ROM's "<PO><KE>" pair (Crystal's START menu
-- spells "<PO><KE>GEAR" with it) is read as "POK\195\169" first: its tokens
-- are not words, and "<Po><Ke>" drew each letter of them in the font.
function Text.mixedCase(text)
  text = tostring(text or ""):gsub("<PO><KE>", "POK\195\169")
  if text:gsub("\195\169", ""):find("%l") then return text end
  return (text:gsub("[%a\128-\255']+", function(word)
    if Text.KEEP[word] then return word end
    return word:sub(1, 1) .. word:sub(2):lower()
  end))
end

-- The game's name in a description: on Gold and Silver (gen1recomp's
-- GameVersion id), "Crystal" reads "Gold" or "Silver" ("Crystal's list" ->
-- "Gold's list"); "Gleaming Crystal" is a name and stays.
Text.GAMES = { gold = "Gold", silver = "Silver" }
function Text.forGame(text, version)
  if text == nil then return nil end
  if version == nil then
    local ok, GameVersion = pcall(require, "src.core.GameVersion")
    version = ok and GameVersion.get and GameVersion.get() or "crystal"
  end
  local name = Text.GAMES[version]
  if not name then return text end
  local out = tostring(text):gsub("Gleaming Crystal", "\1GC\1")
  out = out:gsub("%f[%a]Crystal%f[%A]", name)
  return (out:gsub("\1GC\1", "Gleaming Crystal"))
end

-- A name for `n` of an item: "Potion", "Potions", "Berries", "Carbos".
function Text.plural(name, n)
  name = Text.mixedCase(name)
  if n == 1 then return name end
  if name:find("[sS]$") then return name end
  if name:find("[^aeiouAEIOU]y$") then return name:sub(1, -2) .. "ies" end
  return name .. "s"
end

local function literal(s)
  return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

-- A clerk's line with the item named Gleaming's way: Crystal's
-- "3 POTION(S)" is "3 Potions", "POTION" is "Potion".  `name` is the
-- item's name as the line has it, `n` how many.
function Text.namedLine(line, name, n)
  if type(line) ~= "string" or type(name) ~= "string" or name == "" then return line end
  local pat = literal(name)
  line = line:gsub(pat .. "%(S%)", function() return Text.plural(name, n or 1) end)
  return (line:gsub(pat, function() return Text.mixedCase(name) end))
end

return Text
