-- The TM COUNTER (docs/dev/house-plan.md, decision 3; pull request 9):
-- every TM, no HMs, as in Gleaming Crystal.  The list grows with the
-- badges:
--
--   * a TM some mart of the game sells (Crystal's Dept. Stores, and the
--     rows gleaming_moveset adds to the towns' marts) is on the counter
--     from the badges that reach that mart (TmCounter.MARTS), at its own
--     price;
--   * the rest by the move's power, the strongest last (TmCounter.TIERS);
--     a status move with the second tier.
--
-- gleaming_moveset's TMs (TM51 to TM105) are on it when that mod is
-- installed: they are items of the game then.
--
-- Pure: tested without LOVE (tests/basement2_test.lua).
local TmCounter = {}

-- Crystal's marts by number (data/items/marts.asm order) and the badges
-- from which each is reached: Johto's gyms in order, Kanto from the League.
-- A mart not listed is not counted (Mt. Moon's, the Underground's, ...).
TmCounter.MARTS = {
  [0] = 0, [1] = 0, [2] = 0, [3] = 1, [4] = 4, [5] = 2, [6] = 2, [7] = 2, [8] = 2,
  [9] = 2, [10] = 2, [11] = 2, [12] = 2, [13] = 4, [14] = 3, [15] = 7, [16] = 7,
  [17] = 7, [18] = 8, [19] = 8, [20] = 8, [21] = 8, [22] = 8, [23] = 8, [24] = 8,
  [25] = 8, [26] = 8, [27] = 8, [28] = 8, [29] = 8, [30] = 8, [32] = 8,
}

-- A TM no mart sells, by its move's power (0 a status move, 1 a power the
-- battle works out): the first tier whose `upTo` it fits.
TmCounter.TIERS = {
  { upTo = 70, status = false, badges = 4, price = 10000 },
  { upTo = 85, status = true, badges = 8, price = 20000 },
  { upTo = 100, badges = 12, price = 30000 },
  { upTo = math.huge, badges = 16, price = 50000 },
}

-- A TM's number: Crystal's tmNumber, else the digits of its label (TM51..).
function TmCounter.number(item)
  if type(item) ~= "table" then return nil end
  if tonumber(item.tmNumber) then return tonumber(item.tmNumber) end
  local label = item.tmLabel or item.name
  return label and tonumber(tostring(label):match("^TM(%d+)")) or nil
end

-- Every TM some counted mart sells: { [id] = { badges, price } }, the
-- mart reached first.  `lists`: the marts' lists (indexed from 1 = mart 0),
-- item ids or { item, price }.
function TmCounter.sold(lists)
  local sold = {}
  for i, list in pairs(lists or {}) do
    local badges = type(i) == "number" and TmCounter.MARTS[i - 1] or nil
    for _, e in ipairs(badges and type(list) == "table" and list or {}) do
      local id = type(e) == "table" and (e.item or e.id) or e
      local was = type(id) == "string" and id:find("^TM_") and sold[id]
      if type(id) == "string" and id:find("^TM_") and (not was or badges < was.badges) then
        sold[id] = { badges = badges, price = type(e) == "table" and tonumber(e.price) or nil }
      end
    end
  end
  return sold
end

-- The tier of a move of power `p`.
function TmCounter.tier(p)
  for _, t in ipairs(TmCounter.TIERS) do
    if (p == 0 and t.status) or (p > 0 and p <= t.upTo) then return t end
  end
  return nil
end

-- The TM items of `items` in number order: { { id, item, number } }.
function TmCounter.items(items)
  local tms = {}
  for id, item in pairs(items or {}) do
    if type(id) == "string" and id:find("^TM_") and type(item) == "table" and TmCounter.number(item) then
      tms[#tms + 1] = { id = id, item = item, number = TmCounter.number(item) }
    end
  end
  table.sort(tms, function(a, b)
    if a.number ~= b.number then return a.number < b.number end
    return a.id < b.id
  end)
  return tms
end

-- The counter's rows: { { id, price, badges, sold } } for every TM item, in
-- number order.  `items`: the game's items; `lists`: the marts' lists;
-- `power(move)`.
function TmCounter.rows(items, lists, power)
  local sold = TmCounter.sold(lists)
  local out = {}
  for _, tm in ipairs(TmCounter.items(items)) do
    local s = sold[tm.id]
    if s then
      out[#out + 1] = { id = tm.id, badges = s.badges, price = s.price or tonumber(tm.item.price) or 3000, sold = true }
    else
      local t = TmCounter.tier(tonumber(power(tm.item.teaches)) or 0)
      if t then out[#out + 1] = { id = tm.id, badges = t.badges, price = t.price } end
    end
  end
  return out
end

-- The ids on sale at `badges` and their prices: ids, { [id] = ¥ }.
function TmCounter.stock(rows, badges)
  local ids, prices = {}, {}
  for _, r in ipairs(rows or {}) do
    if (badges or 0) >= r.badges then
      ids[#ids + 1] = r.id
      prices[r.id] = r.price
    end
  end
  return ids, prices
end

return TmCounter
