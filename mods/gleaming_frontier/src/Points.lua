-- Battle Points (docs/dev/frontier-plan.md, decision 2): a count kept in
-- this mod's own save data, from 0 to MAX.  `store` is anything with
-- get(key) and set(key, value) (the mod's save, or a table in the tests).
local Points = {}

Points.KEY = "bp"
Points.MAX = 9999

local function whole(n)
  n = math.floor(tonumber(n) or 0)
  return n
end

function Points.count(store)
  if not store then return 0 end
  local n = whole(store:get(Points.KEY))
  return math.max(0, math.min(n, Points.MAX))
end

-- Adds `n` (a whole number above 0), up to MAX; answers what was added.
function Points.give(store, n)
  n = whole(n)
  if not store or n <= 0 then return 0 end
  local have = Points.count(store)
  local now = math.min(Points.MAX, have + n)
  store:set(Points.KEY, now)
  return now - have
end

-- Takes `n` if there are that many; answers true when it did.
function Points.take(store, n)
  n = whole(n)
  if not store or n < 0 then return false end
  local have = Points.count(store)
  if have < n then return false end
  store:set(Points.KEY, have - n)
  return true
end

-- Sets the count (the shop's till and the debug tab).
function Points.set(store, n)
  if not store then return end
  store:set(Points.KEY, math.max(0, math.min(whole(n), Points.MAX)))
end

-- "34 BP", the way every screen of this mod writes points.
function Points.text(n)
  return ("%d BP"):format(math.max(0, whole(n)))
end

return Points
