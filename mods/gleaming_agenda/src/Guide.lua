-- The GUIDE page of the AGENDA card (docs/dev/events-plan.md,
-- gleaming_agenda PR 6): the registry's GUIDE entries as rows, and an
-- entry's pages as screens of lines in the small font.
--
--   Guide.wrap(text, max, width)     the text's lines, each at most `max`
--                                    pixels (`width(s)` measures)
--   Guide.screens(pages, max, width, n)
--                                    the entry's screens: each page
--                                    wrapped, cut every `n` lines
--   Guide.rows(entries, own)         the entries as the card's rows, the
--                                    AGENDA's own first
-- Pure.
local Guide = {}

Guide.ICON = "book"

function Guide.wrap(text, max, width)
  local lines = {}
  for para in (tostring(text or "") .. "\n"):gmatch("(.-)\n") do
    local line = ""
    for word in para:gmatch("%S+") do
      local try = line == "" and word or (line .. " " .. word)
      if line ~= "" and width(try) > max then
        lines[#lines + 1] = line
        line = word
      else
        line = try
      end
    end
    lines[#lines + 1] = line
  end
  while #lines > 1 and lines[#lines] == "" do lines[#lines] = nil end
  return lines
end

function Guide.screens(pages, max, width, n)
  local out = {}
  for _, page in ipairs(pages or {}) do
    local lines = Guide.wrap(page, max, width)
    for i = 1, #lines, n do
      local screen = {}
      for j = i, math.min(#lines, i + n - 1) do screen[#screen + 1] = lines[j] end
      out[#out + 1] = screen
    end
  end
  if #out == 0 then out[1] = {} end
  return out
end

-- `entries` from the registry's guide(ctx): { id, title, pages }.  The
-- detail is the first page's first words.
function Guide.rows(entries)
  local out = {}
  for _, e in ipairs(entries or {}) do
    local first = type(e.pages) == "table" and e.pages[1] or ""
    out[#out + 1] = { icon = Guide.ICON, title = e.title, detail = tostring(first):gsub("%s+", " "), entry = e }
  end
  return out
end

-- The AGENDA's own entry.
Guide.OWN = {
  title = "The Agenda",
  pages = {
    "Today lists what is on today in Johto and Kanto; You, what is left for you to do. "
      .. "Week shows each day's fixed events: pick a day with left and right.",
    "A on a row with a place opens the map on it. SELECT on Today or You hides what is done. "
      .. "The day's events are marked on the map too.",
    "Once you have Kris's number, Kris calls you when something new opens. Each call comes once; "
      .. "this GUIDE keeps what they told you.",
  },
}

return Guide
