-- Names in mixed case, as Gleaming shows them in the game's 8x8 font
-- (gleaming_party's Party.mixedCase, the same rule).
local Text = {}

-- Words that stay in capitals in a mixed-case name.
Text.KEEP = { HP = true, PP = true, TM = true, HM = true, EXP = true, SS = true, BLK = true, PC = true }

-- "SUPER POTION" -> "Super Potion", "KING'S ROCK" -> "King's Rock",
-- "DOUBLE-EDGE" -> "Double-Edge", "HP UP" -> "HP Up", "POK\195\169DEX" ->
-- "Pok\195\169dex".  A name that already has lower case (but for the accent)
-- is left as it is.
function Text.mixedCase(text)
  text = tostring(text or "")
  if text:gsub("\195\169", ""):find("%l") then return text end
  return (text:gsub("[%a\128-\255']+", function(word)
    if Text.KEEP[word] then return word end
    return word:sub(1, 1) .. word:sub(2):lower()
  end))
end

return Text
