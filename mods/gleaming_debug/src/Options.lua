-- The other mods' options, read and changed from the Mods page.
--
-- Every installed mod that declared options with `mod.options:define` (or
-- shipped an options_schema file the manager already loaded) has them in
-- the loader's `optionSchemas`; their current values are in `modOptions`.
-- A toggle flips and a choice steps to the next one, written the way the
-- mod manager's own options screen writes them (ManagerState:setOption):
-- into the options file, the loader's table, and the `mod.options_changed`
-- event, so the mod sees the change at once.  Number and text rows are left
-- to the mod manager.  Pure but for the writing (game:writeOptions).
local Options = {}

Options.KINDS = { toggle = true, choice = true }

-- The rows of `modId`'s schema this page can change.
function Options.rows(loader, modId)
  local schema = loader and loader.optionSchemas and loader.optionSchemas[modId]
  local out = {}
  for _, row in ipairs(type(schema) == "table" and schema or {}) do
    if type(row) == "table" and type(row.key) == "string" and Options.KINDS[row.type] then
      out[#out + 1] = row
    end
  end
  return out
end

function Options.value(loader, modId, row)
  local stored = loader and loader.modOptions and loader.modOptions[modId]
  local v = stored and stored[row.key]
  if v == nil then v = row.default end
  return v
end

-- The text on the right of the row: On or Off, or the choice's label.
function Options.text(loader, modId, row)
  local v = Options.value(loader, modId, row)
  if row.type == "toggle" then return v and "On" or "Off" end
  for _, choice in ipairs(row.choices or {}) do
    if choice[2] == v then return tostring(choice[1]) end
  end
  local first = (row.choices or {})[1]
  return first and tostring(first[1]) or ""
end

-- The value after one press of A.
function Options.next(loader, modId, row)
  local v = Options.value(loader, modId, row)
  if row.type == "toggle" then return not v end
  local choices = row.choices or {}
  if #choices == 0 then return v end
  local index = 0
  for i, choice in ipairs(choices) do
    if choice[2] == v then index = i break end
  end
  return choices[index % #choices + 1][2]
end

-- Writes `value` as the mod manager does.  Answers false in safe mode.
function Options.set(game, modId, key, value)
  local okR, Runtime = pcall(require, "src.mods.Runtime")
  if okR and Runtime.safeMode then return false end
  local save = game and game.save
  if save and save.options then
    save.options.modOptions = save.options.modOptions or {}
    local t = save.options.modOptions
    t[modId] = t[modId] or {}
    t[modId][key] = value
  end
  local loader = game and game.mods
  if loader then
    loader.modOptions = loader.modOptions or {}
    loader.modOptions[modId] = loader.modOptions[modId] or {}
    loader.modOptions[modId][key] = value
  end
  if game and game.writeOptions then game:writeOptions() end
  if loader and loader.events then
    loader.events:emit("mod.options_changed", { mod = modId, key = key, value = value })
  end
  return true
end

-- A mod's tab: the last word of its name ("Gleaming Split" -> "Split").
function Options.tabName(name, id)
  name = tostring(name or id or "")
  return name:match("(%S+)%s*$") or name
end

return Options
