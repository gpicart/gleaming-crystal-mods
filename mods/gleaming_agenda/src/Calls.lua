-- The announcing calls (docs/dev/events-plan.md, gleaming_agenda PR 6):
-- the registry's `call` entries, rung by the caller another mod gives
-- (Gleaming Rivals' Kris, once their number is held).
--
--   Calls.wrap(text)          a line in Crystal's text box: 18 columns,
--                             "\n" to the second line, "\v" to scroll;
--                             a text already broken is kept
--   Calls.script(id, lines)   the call's body (run inside the phone's
--                             ring) and its texts: rows, { key = text }
--   Calls.pick(due, told)     the first due call not told yet
--   Calls.GAP                 steps between two calls
-- Pure.
local Calls = {}

Calls.KEY = "gleaming_agenda:call"
Calls.COLS = 18
Calls.GAP = 64

local function width(s)
  return #(s:gsub("{PLAYER}", "PLAYERX"):gsub("\195\169", "e"))
end

function Calls.wrap(text)
  text = tostring(text or "")
  if text:find("[\n\v\f]") then return text end
  local lines, line = {}, ""
  for word in text:gmatch("%S+") do
    local try = line == "" and word or (line .. " " .. word)
    if line ~= "" and width(try) > Calls.COLS then
      lines[#lines + 1] = line
      line = word
    else
      line = try
    end
  end
  if line ~= "" then lines[#lines + 1] = line end
  local out = lines[1] or ""
  for i = 2, #lines do out = out .. (i == 2 and "\n" or "\v") .. lines[i] end
  return out
end

-- The body: each line a box, a button between them; the ring's own rows
-- wait for the last button and hang up.
function Calls.script(id, lines)
  local rows, texts = {}, {}
  for i, l in ipairs(lines or {}) do
    local key = ("%s:%s:%d"):format(Calls.KEY, id, i)
    texts[key] = Calls.wrap(l)
    rows[#rows + 1] = { op = "writetext", text = key }
    if i < #lines then rows[#rows + 1] = { op = "promptbutton" } end
  end
  rows[#rows + 1] = { op = "end" }
  return rows, texts
end

function Calls.pick(due, told)
  for _, c in ipairs(due or {}) do
    if not (told or {})[c.id] then return c end
  end
  return nil
end

return Calls
