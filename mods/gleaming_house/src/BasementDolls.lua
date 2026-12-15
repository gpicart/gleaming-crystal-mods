-- The basements' dolls, as Gleaming Crystal had them (its
-- HouseBasementDecor.lua; the owner's ask, 2026-12-15: "put some dolls as
-- Gleaming had"): Pokemon dolls standing still, each the species' party
-- icon (World:breedmonSpriteDef, as the pen's and the Day-Care's Pokemon),
-- off the people and the ways.
--
--   * the first basement: a corner of dolls by the dummy, south west
--     (the owner's pick, 2026-12-15): Machop, Voltorb, Geodude, Oddish;
--   * the Day-Care's: Pichu, Togepi, Cleffa and Igglybuff on the kitchen
--     table, the babies' toys.
--
-- A on one reads "It's an adorable <NAME> DOLL." (Crystal's line for an
-- ornament).  Pure but for the data tables `apply` writes.
local BasementDolls = {}

BasementDolls.TAG = "gleaming_house:doll"
BasementDolls.KEY = "gleaming_house:doll"
-- SPRITEMOVEDATA_STILL, as the bedroom's dolls.
BasementDolls.MOVE_STILL = 1

-- { x, y, species } by map.
BasementDolls.DOLLS = {
  GLEAMING_HOUSE_B1F = {
    { 1, 5, "MACHOP" },
    { 0, 6, "VOLTORB" },
    { 1, 6, "GEODUDE" },
    { 0, 7, "ODDISH" },
  },
  GLEAMING_HOUSE_B2F = {
    { 9, 5, "PICHU" },
    { 10, 5, "TOGEPI" },
    { 9, 6, "CLEFFA" },
    { 10, 6, "IGGLYBUFF" },
  },
}

function BasementDolls.script(mapId, i) return BasementDolls.KEY .. ":" .. mapId .. ":" .. i end

-- "VOLTORB DOLL", the name as Crystal's decorations spell it.
function BasementDolls.name(species)
  return (tostring(species):gsub("_", " ")) .. " DOLL"
end

BasementDolls.TEXT = "It's an adorable\n%s."

-- The dolls of `mapId` into `def.objects` (the old ones out first), each
-- with `spriteFor(species)`'s sprite; one without a sprite is left out.
-- Answers how many stand.
function BasementDolls.place(def, mapId, spriteFor)
  if type(def) ~= "table" then return 0 end
  def.objects = def.objects or {}
  for i = #def.objects, 1, -1 do
    local o = def.objects[i]
    if type(o) == "table" and o.gleamingHouse == BasementDolls.TAG then table.remove(def.objects, i) end
  end
  local n = 0
  for _, o in ipairs(def.objects) do n = math.max(n, o.index or 0) end
  local placed = 0
  for i, d in ipairs(BasementDolls.DOLLS[mapId] or {}) do
    local sprite = spriteFor and spriteFor(d[3])
    if sprite then
      n = n + 1
      placed = placed + 1
      def.objects[#def.objects + 1] = {
        index = n, type = 0, sprite = sprite, movement = BasementDolls.MOVE_STILL,
        x = d[1], y = d[2], radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
        eventFlag = 0xFFFF, scriptKey = BasementDolls.script(mapId, i), gleamingHouse = BasementDolls.TAG,
        doll = d[3],
      }
    end
  end
  return placed
end

-- The dolls' scripts and lines into the game's data.
function BasementDolls.scripts(data)
  data.gen2Scripts = data.gen2Scripts or {}
  data.gen2Text = data.gen2Text or {}
  for mapId, list in pairs(BasementDolls.DOLLS) do
    for i, d in ipairs(list) do
      local key = BasementDolls.script(mapId, i)
      data.gen2Text[key] = BasementDolls.TEXT:format(BasementDolls.name(d[3]))
      data.gen2Scripts[key] = { { op = "opentext" }, { op = "writetext", text = key }, { op = "waitbutton" },
        { op = "closetext" }, { op = "end" } }
    end
  end
end

-- Both basements' dolls: `spriteFor(species)` -> sprite or nil.
function BasementDolls.apply(data, spriteFor)
  local maps = data and data.gen2Maps
  if type(maps) ~= "table" then return 0 end
  BasementDolls.scripts(data)
  local n = 0
  for mapId in pairs(BasementDolls.DOLLS) do n = n + BasementDolls.place(maps[mapId], mapId, spriteFor) end
  return n
end

return BasementDolls
