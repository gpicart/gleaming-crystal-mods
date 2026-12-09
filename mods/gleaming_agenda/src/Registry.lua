-- The AGENDA's registry (docs/dev/events-plan.md, decision 6): what other
-- mods add to the AGENDA, the GUIDE, the Pokegear's map, the news and the
-- announcing calls (the caller is the AGENDA's, never named here).
-- Gleaming Agenda's own entries (Crystal's weekly life, src/Crystal.lua) go
-- through it the same way.
--
-- Pure Lua: an entry's functions get the context the caller builds
-- (src/Context.lua) and nothing else.
--
--   Registry.new(log)            a registry; `log(msg)` hears a broken entry
--   reg:add(spec)                adds or replaces (same id) an entry; returns
--                                true, or nil and why
--   reg:remove(id)               takes an entry out
--   reg:get(id) / reg:list(kind) one entry / a kind's entries in order
--   reg:rows(page, ctx)          the page's rows ("today" or "you")
--   reg:week(weekday, ctx)       that weekday's lines (0 Sunday .. 6 Saturday)
--   reg:guide(ctx)               the GUIDE's entries the player may read
--   reg:marks(ctx)               the map's marks, { map, icon, id }
--   reg:news(ctx)                the news station's lines
--   reg:calls(ctx, told)         the calls due now, not told yet
--
-- The kinds, and what each spec carries besides `id`, `kind` and `order`
-- (a number, smaller first; 100 by default; then the order of adding):
--
--   row    page = "today" | "you"; rows = function(ctx) returning a row,
--          a list of rows or nil.  A row: { icon, title, detail, names,
--          map, done, count, progress = { n, of } } (Registry.ROW_FIELDS)
--   week   icon, title, days = { weekday, ... }, map, where, period
--          ("morn" | "day" | "nite"), note; shown = function(ctx)
--   guide  title, pages = { text, ... } or function(ctx); shown(ctx)
--   mark   marks = function(ctx) returning { { map, icon }, ... }
--   news   lines = function(ctx) returning { text, ... } or a text
--   call   when = function(ctx) (true once the thing it tells is open);
--          lines = { text, ... } or function(ctx)
--
-- An entry whose function fails is left out for the rest of the session and
-- logged once; the others go on.  Ids are "<mod id>.<name>" by convention,
-- so two mods never take each other's.
local Registry = {}
Registry.__index = Registry

Registry.API = 1
Registry.KINDS = { row = true, week = true, guide = true, mark = true, news = true, call = true }
Registry.PAGES = { today = true, you = true }
Registry.PERIODS = { morn = true, day = true, nite = true }
Registry.ROW_FIELDS = { "icon", "title", "detail", "names", "map", "done", "count", "progress" }
Registry.DEFAULT_ORDER = 100

-- What a kind needs: field -> type (a "function|table" field takes either).
local NEEDS = {
  row = { page = "string", rows = "function" },
  week = { title = "string", days = "table" },
  guide = { title = "string", pages = "function|table" },
  mark = { marks = "function" },
  news = { lines = "function" },
  call = { when = "function", lines = "function|table" },
}

function Registry.new(log)
  return setmetatable({ entries = {}, byId = {}, serial = 0, broken = {}, log = log or function() end }, Registry)
end

local function typeOk(value, want)
  for t in want:gmatch("[^|]+") do if type(value) == t then return true end end
  return false
end

-- Why a spec cannot be added, or nil.
function Registry.invalid(spec)
  if type(spec) ~= "table" then return "a spec is a table" end
  if type(spec.id) ~= "string" or spec.id == "" then return "an entry needs an id" end
  if not Registry.KINDS[spec.kind] then return spec.id .. ": unknown kind " .. tostring(spec.kind) end
  for field, want in pairs(NEEDS[spec.kind]) do
    if not typeOk(spec[field], want) then return ("%s: %s needs %s"):format(spec.id, field, want) end
  end
  if spec.kind == "row" and not Registry.PAGES[spec.page] then return spec.id .. ": page is today or you" end
  if spec.kind == "week" then
    for _, d in ipairs(spec.days) do
      if type(d) ~= "number" or d < 0 or d > 6 or d % 1 ~= 0 then return spec.id .. ": a day is 0 to 6" end
    end
    if spec.period ~= nil and not Registry.PERIODS[spec.period] then
      return spec.id .. ": period is morn, day or nite"
    end
  end
  if spec.order ~= nil and type(spec.order) ~= "number" then return spec.id .. ": order is a number" end
  if spec.shown ~= nil and type(spec.shown) ~= "function" then return spec.id .. ": shown is a function" end
  return nil
end

function Registry:add(spec)
  local why = Registry.invalid(spec)
  if why then return nil, why end
  local old = self.byId[spec.id]
  local entry = {}
  for k, v in pairs(spec) do entry[k] = v end
  entry.order = entry.order or Registry.DEFAULT_ORDER
  if old then
    entry.serial = old.serial
    for i, e in ipairs(self.entries) do if e == old then self.entries[i] = entry end end
  else
    self.serial = self.serial + 1
    entry.serial = self.serial
    self.entries[#self.entries + 1] = entry
  end
  self.byId[entry.id] = entry
  self.broken[entry.id] = nil
  return true
end

function Registry:remove(id)
  local old = self.byId[id]
  if not old then return false end
  self.byId[id] = nil
  for i, e in ipairs(self.entries) do
    if e == old then table.remove(self.entries, i) break end
  end
  return true
end

function Registry:get(id) return self.byId[id] end

function Registry:list(kind)
  local out = {}
  for _, e in ipairs(self.entries) do
    if (kind == nil or e.kind == kind) and not self.broken[e.id] then out[#out + 1] = e end
  end
  table.sort(out, function(a, b)
    if a.order ~= b.order then return a.order < b.order end
    return a.serial < b.serial
  end)
  return out
end

-- Calls entry[field](ctx) safely; a failure breaks the entry for the session.
function Registry:call(entry, field, ctx)
  local fn = entry[field]
  if type(fn) ~= "function" then return true, fn end
  local ok, result = pcall(fn, ctx)
  if not ok then
    self.broken[entry.id] = true
    self.log(("%s.%s failed, left out: %s"):format(entry.id, field, tostring(result)))
    return false
  end
  return true, result
end

local function shown(self, entry, ctx)
  if entry.shown == nil then return true end
  local ok, yes = self:call(entry, "shown", ctx)
  return ok and yes == true
end

-- A row as the screen reads it, or nil when it is not one.
function Registry.row(raw, from)
  if type(raw) ~= "table" or type(raw.title) ~= "string" or raw.title == "" then return nil end
  local r = { from = from }
  for _, k in ipairs(Registry.ROW_FIELDS) do r[k] = raw[k] end
  r.icon = type(r.icon) == "string" and r.icon or "note"
  r.done = r.done == true
  if type(r.progress) ~= "table" or type(r.progress[1]) ~= "number" or type(r.progress[2]) ~= "number" then
    r.progress = nil
  end
  if type(r.count) ~= "number" then r.count = nil end
  if type(r.names) ~= "table" then r.names = nil end
  return r
end

function Registry:rows(page, ctx)
  local out = {}
  for _, e in ipairs(self:list("row")) do
    if e.page == page then
      local ok, got = self:call(e, "rows", ctx)
      if ok and type(got) == "table" then
        local list = got.title ~= nil and { got } or got
        for _, raw in ipairs(list) do
          local r = Registry.row(raw, e.id)
          if r then out[#out + 1] = r end
        end
      end
    end
  end
  return out
end

local function has(list, v)
  for _, x in ipairs(list) do if x == v then return true end end
  return false
end

function Registry:week(weekday, ctx)
  local out = {}
  for _, e in ipairs(self:list("week")) do
    if has(e.days, weekday) and shown(self, e, ctx) then
      out[#out + 1] = { id = e.id, icon = e.icon or "note", title = e.title, map = e.map, where = e.where,
        period = e.period, note = e.note }
    end
  end
  return out
end

function Registry:guide(ctx)
  local out = {}
  for _, e in ipairs(self:list("guide")) do
    if shown(self, e, ctx) then
      local ok, pages = self:call(e, "pages", ctx)
      if ok and type(pages) == "table" and #pages > 0 then
        out[#out + 1] = { id = e.id, title = e.title, pages = pages }
      end
    end
  end
  return out
end

function Registry:marks(ctx)
  local out = {}
  for _, e in ipairs(self:list("mark")) do
    local ok, marks = self:call(e, "marks", ctx)
    if ok and type(marks) == "table" then
      for _, m in ipairs(marks) do
        if type(m) == "table" and type(m.map) == "string" then
          out[#out + 1] = { id = e.id, map = m.map, icon = type(m.icon) == "string" and m.icon or "note" }
        end
      end
    end
  end
  return out
end

function Registry:news(ctx)
  local out = {}
  for _, e in ipairs(self:list("news")) do
    local ok, lines = self:call(e, "lines", ctx)
    if ok and type(lines) == "string" then lines = { lines } end
    if ok and type(lines) == "table" then
      for _, l in ipairs(lines) do if type(l) == "string" and l ~= "" then out[#out + 1] = l end end
    end
  end
  return out
end

-- The calls whose `when` is true now and that `told[id]` has not marked,
-- each { id, lines }.
function Registry:calls(ctx, told)
  told = told or {}
  local out = {}
  for _, e in ipairs(self:list("call")) do
    if not told[e.id] then
      local ok, due = self:call(e, "when", ctx)
      if ok and due == true then
        local ok2, lines = self:call(e, "lines", ctx)
        if ok2 and type(lines) == "table" and #lines > 0 then out[#out + 1] = { id = e.id, lines = lines } end
      end
    end
  end
  return out
end

return Registry
