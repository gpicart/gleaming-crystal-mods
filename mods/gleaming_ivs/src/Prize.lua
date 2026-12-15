-- A BOTTLE CAP among the prizes of Goldenrod's Game Corner
-- (docs/dev/gold-silver-plan.md, pull request 3), for a game where no other
-- mod gives caps: Gold and Silver, where the Battle Tower and the mods that
-- give caps in Crystal do not run, and Crystal without Gleaming Frontier.
-- src/Goldenrod.lua decides when; this file only changes the script.
--
-- The TM counter is map script, not an engine screen: `loadmenu` (the
-- menu's rows), `verticalmenu`, `ifequal 1..3` to the three TM branches,
-- `sjump` to the goodbye.  The scripts are keyed by their ROM address,
-- which differs between Gold, Silver and Crystal, so the counter is found
-- by what it is: a menu whose rows are TMs with a price and CANCEL, in a
-- script that a person of GOLDENROD_GAME_CORNER reaches.  Then:
--   * a row "BOTTLE CAP <coins>" goes in before CANCEL, every row padded so
--     the prices line up, the window wider and taller to fit it (it grows
--     downwards: the COIN window sits above it);
--   * an `ifequal <row>` before the `sjump` leads to a new script, a copy
--     of the first TM's branch (ask, check the coins, give the item, take
--     the coins, "Here you go") with the cap and its price in it.
-- Coins only: the cap is still never sold for money.
--
--   Prize.apply(scripts, maps, item, coins)   -> true once the row is there
--
-- Pure; tested without LOVE (tests/prize_test.lua).
local Prize = {}

Prize.MAP = "GOLDENROD_GAME_CORNER"
Prize.KEY = "gleaming_ivs:prize_bottle_cap"
Prize.NAME = "BOTTLE CAP"
Prize.COINS = 2500

-- The script keys a person of `mapId` reaches, following every jump.
local function reached(scripts, maps, mapId)
  local seen, todo = {}, {}
  local def = type(maps) == "table" and maps[mapId]
  for _, o in ipairs(type(def) == "table" and def.objects or {}) do
    if type(o) == "table" and o.scriptKey then todo[#todo + 1] = o.scriptKey end
  end
  while #todo > 0 do
    local key = table.remove(todo)
    if not seen[key] and type(scripts[key]) == "table" then
      seen[key] = true
      for _, op in ipairs(scripts[key]) do
        if type(op) == "table" and op.script then todo[#todo + 1] = op.script end
      end
    end
  end
  return seen
end

-- "TM25    5500" rows and CANCEL last.
local function isTmMenu(menu)
  local items = type(menu) == "table" and menu.items
  if type(items) ~= "table" or #items < 2 or items[#items] ~= "CANCEL" then return false end
  for i = 1, #items - 1 do
    local text = tostring(items[i])
    if not (text:match("^TM%d+%s+%d+$") or text:match("^" .. Prize.NAME .. "%s+%d+$")) then return false end
  end
  return true
end
Prize.isTmMenu = isTmMenu

local function row(name, price, width)
  return name .. (" "):rep(math.max(1, width - #name - #price)) .. price
end

-- One script holding the counter's menu: the new row and its `ifequal`.
-- Answers the first row's branch (the copy's model), or nil.
local function patch(ops, coins)
  local at, jump
  for i, op in ipairs(ops) do
    if not at and op.op == "loadmenu" and isTmMenu(op.menu) then at = i end
    if at and not jump and op.op == "sjump" then jump = i end
  end
  if not (at and jump) then return nil end
  local first, done
  for i = at, jump do
    local op = ops[i]
    if op.op == "ifequal" and op.value == 1 then first = op.script end
    if op.op == "ifequal" and op.script == Prize.KEY then done = true end
  end
  if done then return first end
  local menu = ops[at].menu
  -- Two scripts can share one menu (the first talk and the loop after a
  -- prize): the row goes in once, the `ifequal` in each.
  local n = #menu.items - 1
  if tostring(menu.items[n]):match("^" .. Prize.NAME) then
    table.insert(ops, jump, { op = "ifequal", value = n, script = Prize.KEY })
    return first
  end
  local rows = {}
  for i = 1, #menu.items - 1 do
    local name, price = tostring(menu.items[i]):match("^(.-)%s+(%d+)$")
    rows[i] = { name, price }
  end
  rows[#rows + 1] = { Prize.NAME, tostring(coins) }
  local width = 0
  for _, r in ipairs(rows) do width = math.max(width, #r[1] + 1 + #r[2]) end
  local items = {}
  for i, r in ipairs(rows) do items[i] = row(r[1], r[2], width) end
  items[#items + 1] = "CANCEL"
  menu.items = items
  -- The border, the cursor and the text: the text starts two tiles in.
  local left = menu.left or 0
  menu.right = math.min(19, math.max(menu.right or 15, left + width + 3))
  -- One row of text every other tile row, between the two borders.
  local top = menu.top or 2
  menu.bottom = math.max(menu.bottom or 11, top + 2 * #items + 1)
  table.insert(ops, jump, { op = "ifequal", value = #rows, script = Prize.KEY })
  return first
end

-- The first row's branch with the cap and its price.
local function branch(model, item, coins)
  local lo, hi = coins % 256, math.floor(coins / 256)
  local out = {}
  for i, op in ipairs(model) do
    local c = {}
    for k, v in pairs(op) do c[k] = v end
    if c.op == "checkcoins" or c.op == "takecoins" then c.args = { lo, hi } end
    if c.op == "getitemname" or c.op == "giveitem" or c.op == "verbosegiveitem" then c.item = item end
    out[i] = c
  end
  return out
end

-- `scripts`, `maps`: the game's (data.gen2Scripts, data.gen2Maps); `item`:
-- the BOTTLE CAP's item index; `coins`: its price (Prize.COINS when nil).
-- Safe to call again: a counter that has the row is left alone.
function Prize.apply(scripts, maps, item, coins)
  if type(scripts) ~= "table" or type(item) ~= "number" then return false end
  coins = math.floor(tonumber(coins) or Prize.COINS)
  if scripts[Prize.KEY] then return true end
  local model
  for key in pairs(reached(scripts, maps, Prize.MAP)) do
    for _, op in ipairs(scripts[key]) do
      if op.op == "loadmenu" and isTmMenu(op.menu) then
        model = patch(scripts[key], coins) or model
        break
      end
    end
  end
  if not (model and type(scripts[model]) == "table") then return false end
  scripts[Prize.KEY] = branch(scripts[model], item, coins)
  return true
end

return Prize
