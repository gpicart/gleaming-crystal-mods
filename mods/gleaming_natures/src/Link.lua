-- Links and trades (docs/dev/natures-plan.md, pull request 5).
--
-- What leaves.  The link packet (Protocol.packMon2) carries only Crystal's
-- four DVs, so the nature's two keys would be dropped on the way.  Beside
-- them, in the packet's `extra` (which gen1recomp carries, keeps on the
-- Pokemon and writes in the save, src/link/Protocol.lua), goes a record of
-- the nature.  A game without the mod keeps that record on the Pokemon
-- untouched and sends it back with it.
--
-- What comes back.  A Pokemon a trade makes the player's gets the nature of
-- its record.  One that arrives without a record (from a game that never had
-- the mod, or one that lost it) gets the nature of the sum over its DVs and
-- trainer ID (src/Saves.lua), as a Pokemon from before the mod does: it may
-- not be the one it had.  The record is taken off either way.  A packet can
-- claim any nature: the tea sells every one of them, so there is nothing to
-- refuse but a record that is not two whole numbers 0-4.
--
-- Link battles.  Both games build BOTH parties from the packets and must
-- work out the same stats, with or without the mod on the other side, so a
-- Pokemon in a link battle fights with no nature (the packet's table has
-- none: Crystal's stats).  A Pokemon the engine announces from a link
-- (`pokemon.received`) is "borrowed": nothing gives it a nature until a
-- trade makes it the player's (`trade.completed`).
--
-- NPC trades.  The Pokemon an NPC hands over is built with the DVs of the
-- trade's row, which rolls no nature: it gets the sum's as soon as it joins
-- the party.  The row's DVs and trainer ID are fixed, so every game gets the
-- same nature from the same trade, as in the modern games.
local Link = {}

Link.KEY = "gleaming_natures"   -- the record's key in a Pokemon's `extra`
Link.VERSION = 1

-- The record a Pokemon with a nature travels with, or nil.
function Link.record(Natures, dvs)
  local up, down = Natures.read(dvs)
  if up == nil then return nil end
  return { v = Link.VERSION, up = up, down = down }
end

-- Takes the record off a Pokemon that arrived with one and gives it the
-- nature it says.  Returns true when it wrote one.  The record is removed
-- either way; a Pokemon that has a nature already keeps it.
function Link.restore(Natures, mon)
  local extra = type(mon) == "table" and mon.extra
  if type(extra) ~= "table" or extra[Link.KEY] == nil then return false end
  local record = extra[Link.KEY]
  extra[Link.KEY] = nil
  if next(extra) == nil then mon.extra = nil end
  if type(mon.dvs) ~= "table" or Natures.has(mon.dvs) or type(record) ~= "table" then return false end
  return Natures.write(mon.dvs, record.up, record.down) ~= nil
end

-- Gives a Pokemon that joined the player its nature: the record's, else the
-- sum's (Saves.stamp, which asks Link.restore first), and works its stats
-- out again.  Returns true when it changed.
function Link.adopt(e, mon, data)
  return e.Saves.stamp(e.Natures, e.Mon, mon, data)
end

-- The debug menu's trade (src/Debug.lua): a Pokemon through the link packet
-- and the link's own JSON, rebuilt the way the other game rebuilds it, and
-- announced as a trade's Pokemon is (`pokemon.received`, then
-- `trade.completed`), so every mod that carries data in the packet gets it
-- back as from a real trade.  With `keep` false the nature's record is
-- taken off on the way, as a game that never had the mod sends it.  Answers
-- the Pokemon that comes back (a new table), or nil.
-- e: { Natures, Protocol, Json, emit(name, payload) }
function Link.roundTrip(e, mon, data, keep)
  if type(mon) ~= "table" or not data then return nil end
  local packed = e.Json.decode(e.Json.encode(e.Protocol.packMon2(mon)))
  if not keep and type(packed) == "table" and type(packed.extra) == "table" then
    packed.extra[Link.KEY] = nil
  end
  local back = e.Protocol.unpackMon2(data, packed)
  if type(back) ~= "table" then return nil end
  e.emit("pokemon.received", { mon = back, from = "link", peerName = "DEBUG" })
  e.emit("trade.completed", { sent = mon, received = back })
  return back
end

-- e: { Natures, Mon, Patch, Saves, Protocol, NpcTrade?, events, dataOf }
-- Put on when every mod has loaded (main.lua, `game.ready`), outside the
-- other mods' wraps on the same functions (Gleaming IVs puts its own record
-- and Crystal's DVs on the packet, and converts an NPC's Pokemon).
function Link.install(e)
  local Natures = e.Natures

  -- What leaves: the record beside the DVs.  No public hook reaches the
  -- packet (permission engine_internals).
  e.Patch.wrap(e.Protocol, "packMon2", "gleaming_natures.link", function(original, mon, ...)
    local packed = original(mon, ...)
    local record = type(mon) == "table" and Link.record(Natures, mon.dvs)
    if type(packed) ~= "table" then return packed end
    if type(packed.extra) == "table" then packed.extra[Link.KEY] = nil end
    if record then
      packed.extra = type(packed.extra) == "table" and packed.extra or {}
      packed.extra[Link.KEY] = record
    end
    if type(packed.extra) == "table" and next(packed.extra) == nil then packed.extra = nil end
    return packed
  end)

  -- A Pokemon from a link is borrowed until a trade makes it the player's.
  e.events:on("pokemon.received", function(payload)
    local mon = payload and payload.mon
    if type(mon) == "table" then e.Saves.borrowed[mon] = true end
  end)
  -- Last of every mod's (priority -100): Gleaming IVs builds the Pokemon's
  -- table again on the same event, which would drop the keys written
  -- before it.
  e.events:on("trade.completed", function(payload)
    local mon = payload and payload.received
    if type(mon) ~= "table" then return end
    e.Saves.borrowed[mon] = nil
    Link.adopt(e, mon, e.dataOf())
  end, -100)

  -- NPC trades: the Pokemon handed over joins the party with the sum's.
  if e.NpcTrade then
    e.Patch.wrap(e.NpcTrade, "perform", "gleaming_natures.npctrade", function(original, data, ...)
      local given, received = original(data, ...)
      if type(received) == "table" then Link.adopt(e, received, data or e.dataOf()) end
      return given, received
    end)
  end
end

return Link
