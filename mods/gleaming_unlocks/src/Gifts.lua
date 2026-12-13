-- The gifts (docs/dev/helpers-plan.md, section 5, gleaming_unlocks PR 1):
-- right after the leader's TM (the S.S.TICKET for Elm), one line, the item
-- with Crystal's "received" box and jingle, one line on what it does.
--
-- Found by what the scripts do rather than by address: every script list
-- that sets the giver's event gets one `scall` row, before the first
-- `closetext` after the `setevent` (following an `sjump` there, as Clair's
-- second script in her gym does).  The called script checks the bag first,
-- so a player who already has the item hears nothing more.
--
--   Gifts.rows(row, index)           the called script's rows
--   Gifts.patch(scripts, texts, flags, index)
--                                    puts the rows and the texts in the
--                                    game's pools; answers { id = count }
--
-- `flags` answers an event's number by its Crystal name, `index` an item's
-- number by its id.  Pure but for the two tables `patch` writes.
local Unlocks = require((...):gsub("Gifts$", "Unlocks"))

local Gifts = {}

Gifts.KEY = "gleaming_unlocks:gift:"

local function key(id, part) return Gifts.KEY .. id .. (part and (":" .. part) or "") end
Gifts.key = key

-- The called script: nothing when the bag has the item, else the two lines
-- around Crystal's verbosegiveitem.
function Gifts.rows(row, index)
  return {
    { op = "checkitem", item = index },
    { op = "iftrue", script = key(row.id, "had") },
    { op = "writetext", text = key(row.id, "intro") },
    { op = "promptbutton" },
    { op = "verbosegiveitem", item = index, quantity = 1 },
    { op = "writetext", text = key(row.id, "after") },
    { op = "waitbutton" },
    { op = "end" },
  }
end

-- Whether `list` already calls the gift of `id`.
local function calls(list, id)
  for _, cmd in ipairs(list) do
    if type(cmd) == "table" and cmd.op == "scall" and cmd.script == key(id) then return true end
  end
  return false
end

-- Puts the call into `list` after row `from`: before the first closetext,
-- or into the script an sjump goes to.  `seen` keeps a loop of jumps from
-- running for ever.  Answers true when a call was placed.
local function place(scripts, list, from, id, seen)
  for j = from, #list do
    local cmd = list[j]
    if type(cmd) == "table" then
      if cmd.op == "closetext" then
        if calls(list, id) then return false end
        table.insert(list, j, { op = "scall", script = key(id) })
        return true
      end
      if cmd.op == "sjump" or cmd.op == "farsjump" then
        local target = scripts[cmd.script]
        if type(target) ~= "table" or seen[cmd.script] then return false end
        seen[cmd.script] = true
        return place(scripts, target, 1, id, seen)
      end
      if cmd.op == "end" then return false end
    end
  end
  return false
end

function Gifts.patch(scripts, texts, flags, index)
  local placed = {}
  if type(scripts) ~= "table" or type(texts) ~= "table" then return placed end
  -- The keys first, so the lists added below are not walked again.
  local keys = {}
  for k, list in pairs(scripts) do
    if type(list) == "table" then keys[#keys + 1] = k end
  end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  for _, row in ipairs(Unlocks.ITEMS) do
    local event, item = flags(row.event), index(row.id)
    placed[row.id] = 0
    if event and item then
      for _, k in ipairs(keys) do
        local list = scripts[k]
        for i, cmd in ipairs(list) do
          if type(cmd) == "table" and cmd.op == "setevent" and cmd.event == event then
            if place(scripts, list, i + 1, row.id, {}) then placed[row.id] = placed[row.id] + 1 end
            break
          end
        end
      end
      scripts[key(row.id)] = Gifts.rows(row, item)
      scripts[key(row.id, "had")] = { { op = "end" } }
      texts[key(row.id, "intro")] = row.intro
      texts[key(row.id, "after")] = row.after
    end
  end
  return placed
end

return Gifts
