-- Link battles and trades.  The engine packs a Gen 2 Pokemon's five stat
-- experience words by name (`Protocol.packMon2`, src/link/Protocol.lua), and
-- the other side rebuilds its stats from them with Crystal's formula.  A
-- table of EVs has no `special` word, so packed as it is it would arrive
-- with almost no training and no Special at all.
--
-- The packet is the one thing changed (permission engine_internals): it
-- carries Crystal's words worth the same stats (src/Evs.lua toStatExp), so
-- a game without this mod sees the Pokemon as strong as it is.  Only the
-- copy that leaves is changed; the Pokemon at home keeps its EVs.  What
-- comes back is Crystal's stat experience, converted again like any other.
local Link = {}

function Link.install(Patch, Protocol, Evs)
  return Patch.wrap(Protocol, "packMon2", "gleaming_evs.link", function(original, mon, ...)
    if type(mon) ~= "table" or not Evs.isEvs(mon.statExp) then return original(mon, ...) end
    local evs = mon.statExp
    mon.statExp = Evs.toStatExp(evs)
    local ok, packed = pcall(original, mon, ...)
    mon.statExp = evs
    if not ok then error(packed, 0) end
    return packed
  end)
end

return Link
