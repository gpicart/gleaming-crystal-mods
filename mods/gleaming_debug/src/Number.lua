-- A number on its own page of the debug menu: a level, a DV, an amount.
--
-- The page is a debug list (src/List.lua) with one row, the label and the
-- value; the keys:
--
--   up / down      one more / one less (opts.step, default 1)
--   right / left   ten more / ten less (opts.big, default 10)
--   A              done: onSet(value, list), the page closes
--   B              back: nothing changes
--
-- The value stays between min and max; up at max goes to min and down at
-- min to max, so 1 to 100 is one key away.
--
--   Number.open(game, { title, label, value, min, max, step, big,
--     format = function(v) return text end, onSet = function(v, list) end })
local MODULE = ...
local BASE = (MODULE or "src.Number"):gsub("Number$", "")
local List = require(BASE .. "List")

local Number = {}

Number.HINT = "Up/Dn 1  L/R 10  A OK  B Back"

-- One key on the value: the new value (pure).
function Number.press(value, key, opts)
  local min, max = opts.min or 0, opts.max or 999
  local step, big = opts.step or 1, opts.big or 10
  if key == "up" then
    value = value + step
    if value > max then value = min end
  elseif key == "down" then
    value = value - step
    if value < min then value = max end
  elseif key == "right" then
    value = math.min(max, value + big)
  elseif key == "left" then
    value = math.max(min, value - big)
  end
  return value
end

-- The page, not pushed (Number.open pushes it).
function Number.new(game, opts)
  opts = opts or {}
  local min, max = opts.min or 0, opts.max or 999
  local value = math.max(min, math.min(max, math.floor(tonumber(opts.value) or min)))
  local format = opts.format or tostring
  local list = List.new(game, {
    title = opts.title,
    hint = opts.hint or Number.HINT,
    rows = function()
      return { { label = opts.label or "Value", value = format(value), colour = List.COL.gold } }
    end,
  })
  list.value = function() return value end
  list.step = function(self, pressed)
    if pressed("b") then
      self:playSfx("Sfx_ReadText2")
      return self:close()
    end
    if pressed("a") then
      self:playSfx("Sfx_ReadText2")
      self:close()
      if opts.onSet then opts.onSet(value, self) end
      return
    end
    for _, key in ipairs({ "up", "down", "left", "right" }) do
      if pressed(key) then
        value = Number.press(value, key, opts)
        self:refresh()
        return
      end
    end
  end
  return list
end

function Number.open(game, opts)
  local list = Number.new(game, opts)
  game.stack:push(list)
  return list
end

return Number
