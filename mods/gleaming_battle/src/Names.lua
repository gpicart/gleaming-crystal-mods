-- Move names in mixed case, as Gleaming Crystal writes them ("Quick
-- Attack", "Double-Edge"), with Crystal's own lower-case letters; the data
-- has them in capitals.  The same rule as gleaming_party's (a mod uses only
-- its own files).
local Names = {}

-- Words that stay in capitals.
local KEEP = { HP = true, PP = true, TM = true, HM = true, EXP = true, SS = true, BLK = true }

-- "THUNDERSHOCK" -> "Thundershock", "DOUBLE-EDGE" -> "Double-Edge",
-- "U-TURN" -> "U-Turn".  A name that already has lower case (but for the
-- accent) is left as it is.
function Names.mixedCase(text)
  text = tostring(text or "")
  if text:gsub("\195\169", ""):find("%l") then return text end
  return (text:gsub("[%a\128-\255']+", function(word)
    if KEEP[word] then return word end
    return word:sub(1, 1) .. word:sub(2):lower()
  end))
end

return Names
