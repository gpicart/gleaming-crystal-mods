-- QUICK HEAL: a Pokemon Center's nurse heals in one press.
--
-- On, talking to the nurse runs: the turn to the machine, the heal, the
-- machine's jingle, the turn back, Crystal's Pokerus check, and one line,
-- the last page of Crystal's own "Thank you for waiting." text ("Your
-- POKéMON are fully healed."), closed by A.  No greeting, no YES/NO, no
-- "We hope to see you again!".  Off, the nurse is Crystal's, untouched.
--
-- Every Center's nurse reaches Crystal's PokecenterNurseScript through
-- `jumpstd`, whose row carries that std script's key in the cart's script
-- pool.  The mod moves Crystal's list to a key of its own and puts a
-- three-row dispatcher under the std key:
--
--   modcommand gleaming_comforts:quick_heal   wScriptVar = QUICK HEAL on
--   iftrue     gleaming_comforts:nurse:quick  the short list
--   sjump      gleaming_comforts:nurse:crystal  Crystal's list, as it was
--
-- The short list is built from Crystal's own rows (the specials, the music,
-- the turns are the cart's), found by walking Crystal's list from the key:
-- nothing of the game's is written into this file.  A list not shaped as
-- expected (another mod's nurse) leaves everything as it is.
local QuickHeal = {}

QuickHeal.VERB = "gleaming_comforts:quick_heal"
QuickHeal.QUICK = "gleaming_comforts:nurse:quick"
QuickHeal.CRYSTAL = "gleaming_comforts:nurse:crystal"
QuickHeal.TAIL = "gleaming_comforts:nurse:tail"
QuickHeal.TEXT = "gleaming_comforts:nurse:healed"
QuickHeal.STD = "PokecenterNurseScript"
-- Only when Crystal's text is missing.
QuickHeal.FALLBACK_LINE = "Your team is\nfully healed!{DONE}"

local CONDITIONAL = { iftrue = true, iffalse = true }

local function copy(cmd)
  local out = {}
  for k, v in pairs(cmd) do out[k] = v end
  return out
end

-- `special` rows carry the special's index; `nameOf(id)` gives its name
-- (constants.specialOrder).
local function isSpecial(cmd, name, nameOf)
  if type(cmd) ~= "table" or cmd.op ~= "special" then return false end
  if cmd.special == name or cmd.name == name then return true end
  return nameOf ~= nil and cmd.id ~= nil and nameOf(cmd.id) == name
end

-- The list that heals: the first list reachable from `key` (following the
-- rows' `script` keys) with a HealParty row.  Returns the list and the row.
function QuickHeal.findHeal(scripts, key, nameOf)
  local seen, queue = {}, { key }
  while #queue > 0 do
    local k = table.remove(queue, 1)
    local list = scripts[k]
    if type(list) == "table" and not seen[k] then
      seen[k] = true
      for i, cmd in ipairs(list) do
        if isSpecial(cmd, "HealParty", nameOf) then return list, i end
        if type(cmd) == "table" and type(cmd.script) == "string" then queue[#queue + 1] = cmd.script end
      end
    end
  end
  return nil
end

-- The last page of a text: what follows its last page break (\012).
function QuickHeal.lastPage(body)
  if type(body) ~= "string" or body == "" then return nil end
  local page = body:match("\012([^\012]*)$") or body
  if not page:find("{DONE}", 1, true) then page = page .. "{DONE}" end
  return page
end

-- The rows from the turn to the machine (the `turnobject` before HealParty)
-- through the turn back after the map's music returns, and its pause.
local function machineRows(list, at, nameOf)
  local first
  for i = at - 1, 1, -1 do
    if list[i].op == "turnobject" then first = i break end
  end
  if not first then return nil end
  local restarted = false
  for i = at + 1, #list do
    if isSpecial(list[i], "RestartMapMusic", nameOf) then restarted = true end
    if restarted and list[i].op == "turnobject" then
      if list[i + 1] and list[i + 1].op == "pause" then return first, i + 1 end
      return first, i
    end
  end
  return nil
end

-- Crystal's Pokerus check after the turn back: every row up to the branch
-- after CheckPokerus, and the text the list goes on to (the "Thank you"
-- one).  That branch is Crystal's Pokerus talk; the other jumps (an Elm
-- call already due, Pokerus already found) went to the "Thank you" text and
-- go to the short tail now.
local function pokerusRows(list, from, nameOf)
  local healedText, pokerusAt
  for i = from, #list do
    local cmd = list[i]
    if isSpecial(cmd, "CheckPokerus", nameOf) then pokerusAt = i end
    if cmd.op == "farwritetext" or cmd.op == "writetext" then healedText = cmd.text break end
    if cmd.op == "end" or cmd.op == "closetext" or cmd.op == "sjump" then break end
  end
  local rows = {}
  for i = from, pokerusAt and pokerusAt + 1 or 0 do
    local row = copy(list[i])
    if CONDITIONAL[row.op] and i ~= pokerusAt + 1 then row.script = QuickHeal.TAIL end
    rows[#rows + 1] = row
  end
  return rows, healedText
end

-- The short list, the tail it jumps to and the healed line, from Crystal's
-- list.  nil when the list is not shaped as expected.
function QuickHeal.build(scripts, key, nameOf, text)
  local list, at = QuickHeal.findHeal(scripts, key, nameOf)
  if not list then return nil end
  local first, last = machineRows(list, at, nameOf)
  if not first then return nil end
  local out = { { op = "opentext" } }
  for i = first, last do out[#out + 1] = copy(list[i]) end
  local rows, healedText = pokerusRows(list, last + 1, nameOf)
  for _, row in ipairs(rows) do out[#out + 1] = row end
  local line = QuickHeal.lastPage(type(text) == "table" and healedText and text[healedText]) or
    QuickHeal.FALLBACK_LINE
  local tail = {
    { op = "farwritetext", text = QuickHeal.TEXT },
    { op = "waitbutton" },
    { op = "closetext" },
    { op = "end" },
  }
  for _, row in ipairs(tail) do out[#out + 1] = copy(row) end
  return out, tail, line
end

-- Puts the dispatcher under the std key.  Returns true when it is in place.
function QuickHeal.install(scripts, key, nameOf, text)
  if type(scripts) ~= "table" or not key or type(scripts[key]) ~= "table" then return false end
  if scripts[QuickHeal.CRYSTAL] then return true end
  local quick, tail, line = QuickHeal.build(scripts, key, nameOf, text)
  if not quick then return false end
  if type(text) == "table" then text[QuickHeal.TEXT] = line end
  scripts[QuickHeal.CRYSTAL] = scripts[key]
  scripts[QuickHeal.QUICK] = quick
  scripts[QuickHeal.TAIL] = tail
  scripts[key] = {
    { op = "modcommand", verb = QuickHeal.VERB },
    { op = "iftrue", script = QuickHeal.QUICK },
    { op = "sjump", script = QuickHeal.CRYSTAL },
  }
  return true
end

return QuickHeal
