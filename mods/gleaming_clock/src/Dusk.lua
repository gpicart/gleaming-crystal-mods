-- The slow dusk (docs/dev/events-plan.md, gleaming_clock PR 3).
--
-- In the last WINDOW game minutes before a part of the day starts (4:00
-- morning, 10:00 day, 18:00 night: Crystal's hours, engine/tilesets/
-- timeofday_pals.asm via Palettes.clockDaytime) the map's colours move
-- from the part of the day now to the next one in STEPS steps; at the hour
-- the next one's own colours come in, as Crystal has them.  With the
-- default 72-minute day the window is 90 real seconds, a step every 11.
--
-- Only maps that follow the clock blend: a map header that pins a palette
-- (most interiors) or a dark cave keeps its colours.  People and objects
-- keep the period's own colours until the hour.  With Gmarc's Gen 2 Voxel
-- Mod (DAYTIME SYNC) the 3D light already moves by itself on the world's
-- hour and minute, which are the game's clock; the map's colours under it
-- blend as on the flat screen.
--
-- Mechanisms (permission engine_internals, no public hook hands over the
-- map's colours): World.applyPalettes is wrapped to work out the blend
-- from the world's hour and minute and to answer "changed" when its step
-- moves, so World:pollTimeOfDay re-bakes the map once a step;
-- World.mapCacheKey is wrapped so each step's bake has a key of its own;
-- Palettes.bgSet mixes the two periods' sets.
local Dusk = {}

Dusk.WINDOW = 30 -- game minutes before the hour
Dusk.STEPS = 8
-- The hours Crystal's parts of the day start at.
Dusk.HOURS = { MORN = 4, DAY = 10, NITE = 18 }

local TAG = "gleaming_clock.dusk"

-- The blend at `hour`:`minute`: { from, to, t, step } or nil outside a
-- window (and on its first step, which would look the same).
-- `daytimeOf(hour)` answers MORN, DAY or NITE.
function Dusk.at(hour, minute, daytimeOf)
  local now = (math.floor(tonumber(hour) or 0) % 24) * 60 + math.floor(tonumber(minute) or 0)
  for _, h in pairs(Dusk.HOURS) do
    local left = (h * 60 - now) % 1440
    if left > 0 and left <= Dusk.WINDOW then
      local step = math.floor((Dusk.WINDOW - left) / Dusk.WINDOW * Dusk.STEPS)
      if step < 1 then return nil end
      return { from = daytimeOf(math.floor(now / 60)), to = daytimeOf(h), t = step / Dusk.STEPS, step = step }
    end
  end
  return nil
end

-- Whether a map's colours follow the clock.
function Dusk.follows(mapDef)
  if type(mapDef) ~= "table" then return false end
  return mapDef.palette == nil or mapDef.palette == "PALETTE_AUTO"
end

local function mix(a, b, t)
  return math.floor(a + (b - a) * t + 0.5)
end

-- Two { {r,g,b} x4 } x8 sets mixed at `t`.
function Dusk.lerpSet(a, b, t)
  local out = {}
  for slot, row in ipairs(a) do
    out[slot] = {}
    for i, c in ipairs(row) do
      local d = b[slot] and b[slot][i] or c
      out[slot][i] = { mix(c[1], d[1], t), mix(c[2], d[2], t), mix(c[3], d[3], t) }
    end
  end
  return out
end

-- The blend the world is in now, or nil.
Dusk.current = nil

-- `engine` (tests): World, Palettes.
function Dusk.install(Patch, engine)
  engine = engine or {}
  local World = engine.World or require("src.world.gen2.World")
  local Palettes = engine.Palettes or require("src.world.gen2.Palettes")

  if not Patch.wrap(Palettes, "bgSet", TAG, function(original, data, mapDef, daytime, ...)
    local blend = Dusk.current
    if not (blend and daytime == blend.from and Dusk.follows(mapDef)) then
      return original(data, mapDef, daytime, ...)
    end
    local a = original(data, mapDef, blend.from, ...)
    local b = original(data, mapDef, blend.to, ...)
    if not (a and b) then return a end
    return Dusk.lerpSet(a, b, blend.t)
  end) then return false end

  Patch.wrap(World, "applyPalettes", TAG, function(original, self, ...)
    local blend = nil
    if self.map and Dusk.follows(self.map.def) and not self.clockHour then
      -- A driver's pinned hour has no minute of its own: no blend.
      local okH, hour = pcall(self.hour, self)
      local okM, minute = pcall(self.minute, self)
      if okH and okM then blend = Dusk.at(hour, minute, Palettes.clockDaytime) end
    end
    Dusk.current = blend
    local changed = original(self, ...)
    local step = blend and (blend.from .. ">" .. blend.to .. ":" .. blend.step) or nil
    if step ~= self.gleamingDuskStep then
      self.gleamingDuskStep = step
      changed = true
    end
    return changed
  end)

  Patch.wrap(World, "mapCacheKey", TAG, function(original, self, mapId, ...)
    local key = original(self, mapId, ...)
    local step = self.gleamingDuskStep
    if step and Dusk.follows(self.maps and self.maps[mapId]) then key = key .. "|dusk:" .. step end
    return key
  end)
  return true
end

return Dusk
