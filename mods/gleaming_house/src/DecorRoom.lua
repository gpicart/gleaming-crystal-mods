-- The decorations in the game (pull request 4): the room's tiles, the
-- pieces' registry, the save, the bedroom shared, and the mode opened from
-- the table and from the PC's DECORATION row.
--
--   local d = DecorRoom.install(mod, deps)
--   d.tileset()        the room's tileset id once built (or nil)
--   d.layoutFor(fixed) Room.apply's `decor`: { blocks, objects, bed }
--   d.open(onDone)     the mode over the room
--
-- Crystal's decorations are shared with the bedroom: what the player owns
-- (its event flags) serves both rooms, and each piece stands in one.  Set
-- up in the house, a piece leaves the bedroom's slot; set up in the bedroom
-- (its PC), it leaves the house the next time the room is built.  The
-- bed's cover is no piece: the bedroom keeps its bed.
local base = (...):gsub("DecorRoom$", "")
local Decor = require(base .. "Decor")
local DecorPieces = require(base .. "DecorPieces")
local DecorMode = require(base .. "DecorMode")
local Catalogue = require(base .. "Catalogue")
local Tiles = require(base .. "Tiles")
local Nora = require(base .. "Nora")

local DecorRoom = {}

DecorRoom.KEY = "decor"
-- Crystal's wDeco* slots that hold a piece (the bed's is a cover).
DecorRoom.SLOTS = { "carpet", "plant", "poster", "console", "bigDoll", "leftOrnament", "rightOrnament" }

-- Takes `decoId` out of the bedroom's slots.  Answers whether it was there.
function DecorRoom.takeFromBedroom(state, decoId)
  local was = false
  for _, slot in ipairs(DecorRoom.SLOTS) do
    if state[slot] == decoId then state[slot] = 0 was = true end
  end
  return was
end

-- Drops from the layout the Crystal pieces the bedroom holds now.
function DecorRoom.reconcile(layout, state)
  local inBedroom = {}
  for _, slot in ipairs(DecorRoom.SLOTS) do
    local id = state and state[slot]
    if id and id ~= 0 then inBedroom[id] = true end
  end
  local n = 0
  for i = #layout.pieces, 1, -1 do
    local id = DecorPieces.decoId(layout.pieces[i].key)
    if id and inBedroom[id] then
      table.remove(layout.pieces, i)
      n = n + 1
    end
  end
  return n
end

function DecorRoom.install(mod, deps)
  local Room = deps.Room
  local function game() return deps.game() end
  local function warn(msg) if mod.log and mod.log.warn then mod.log:warn(msg) end end
  local d = {}
  local built, reg

  local function Decorations()
    local ok, D = pcall(require, "src.core.gen2.Decorations")
    return ok and D or nil
  end

  -- The tiles (once) and the registry.
  local function setup()
    if reg then return reg end
    local g = game()
    local data = g and g.data
    local tilesets = data and data.gen2Tilesets
    if not tilesets then return nil end
    if not built then
      local okA, Assets = pcall(require, "src.render.Assets")
      local okT, TileAttrs = pcall(require, "src.world.gen2.TileAttrs")
      local ok, res, why = pcall(Tiles.build, data, Catalogue.tiles(), {
        Assets = okA and Assets or nil, TileAttrs = okT and TileAttrs or nil })
      if not ok or not res then
        warn("the house's furniture is not in: " .. tostring(ok and why or res))
        built = { blocks = {} }
      else
        built = res
      end
    end
    local ts = tilesets[built.id or ""] or tilesets[Tiles.BASE]
    local D = Decorations()
    local constants = data.gen2Constants or (g.world and g.world.constants) or {}
    reg = DecorPieces.registry({
      attributes = D and D.ATTRIBUTES or {},
      spriteOrder = constants.spriteOrder,
      furniture = built.blocks,
      case = built.blocks and built.blocks.case,
      photo = built.blocks and built.blocks.photo,
      catalogue = Catalogue,
      coll = function(b) return ts and ts.collision and ts.collision[(b or 0) + 1] end,
    })
    return reg
  end

  function d.tileset() setup() return built and built.id end
  function d.registry() return setup() end

  local function bedroomState()
    local D = Decorations()
    local g = game()
    return D and g and g.save and D.state(g.save) or {}
  end

  local function load()
    local r = setup()
    if not r then return nil end
    local layout = Decor.layout(mod.save and mod.save:get(DecorRoom.KEY), r)
    if DecorRoom.reconcile(layout, bedroomState()) > 0 then d.save(layout) end
    return layout
  end
  d.load = load

  function d.save(layout)
    if not mod.save then return end
    local rec = { pieces = {}, cover = layout.cover, owned = layout.owned }
    for i, p in ipairs(layout.pieces) do rec.pieces[i] = { key = p.key, x = p.x, y = p.y } end
    mod.save:set(DecorRoom.KEY, rec)
  end

  -- Marks one of Nora's pieces owned without paying (the debug tab's,
  -- pull request 12, and the drivers').
  function d.give(id)
    return Catalogue.buy(mod.save, id, { money = function() return math.huge end, spend = function() end })
  end

  function d.name(key)
    local r = setup()
    local p = r and r.pieces[key]
    local id = DecorPieces.decoId(key)
    local D = Decorations()
    if id and D then
      local ok, n = pcall(D.name, id)
      if ok and n and n ~= "" then return n end
    end
    return (p and p.label) or key
  end

  local function owns(key)
    local id = DecorPieces.decoId(key)
    if id then
      local D = Decorations()
      local w = game() and game().world
      return D ~= nil and w ~= nil and w.events ~= nil and D.owns(w.events, id)
    end
    local f = DecorPieces.furnId(key)
    if f then return Catalogue.owns(mod.save, f) end
    if key == DecorPieces.PHOTO.key then
      local g = game()
      return Nora.hof(g and g.save)
    end
    return true
  end
  d.owns = owns

  function d.layoutFor(fixed)
    local r = setup()
    if not r then return nil end
    r.fixed = fixed
    local layout = load()
    local objects = Decor.objects(layout, r)
    for _, o in ipairs(objects) do o.name = d.name(o.key) end
    local _, bed = Decor.bedCells(layout, r)
    local blocks = Decor.blocks(layout, r)
    -- A room already drawn with other blocks is drawn again.
    local sig = table.concat(blocks, ",")
    if d.lastBlocks and d.lastBlocks ~= sig then
      local w = game() and game().world
      if w and w.dropMapImages then pcall(w.dropMapImages, w, Room.ID) end
    end
    d.lastBlocks = sig
    return { blocks = blocks, objects = objects, bed = bed, reads = Decor.reads(layout, r) }
  end

  -- The room again, live: the blocks changed, the people rebuilt.
  local function repaint()
    local g = game()
    local w = g and g.world
    if deps.place then deps.place() end
    if not (w and w.map and w.map.id == Room.ID) then return end
    local def = g.data.gen2Maps[Room.ID]
    for by = 0, Room.H - 1 do
      for bx = 0, Room.W - 1 do
        w:changeBlock(bx, by, def.blocks[by * Room.W + bx + 1])
      end
    end
    if w.rebuildPeople then pcall(w.rebuildPeople, w, { seamless = true }) end
  end
  d.repaint = repaint

  -- The mode, pushed over the room; onDone(changed) when it closes.
  -- `hide`: states between the overworld and the mode not drawn meanwhile
  -- (the PC's menu, when it opens it); `leave`: the mode is left on the
  -- stack for onDone to pop (the PC's own DECORATION callback does).
  function d.open(onDone, hide, leave)
    local g = game()
    local r = setup()
    local w = g and g.world
    if not (g and g.stack and r and w) then
      if onDone then onDone(false) end
      return false
    end
    local layout = load()
    local hidden = {}
    for _, s in ipairs(hide or {}) do
      hidden[#hidden + 1] = { s = s, draw = rawget(s, "draw"), opaque = rawget(s, "isOpaque") }
      rawset(s, "draw", function() end)
      rawset(s, "isOpaque", false)
    end
    local mode
    mode = DecorMode.new(g, {
      layout = layout, reg = r, name = d.name,
      player = w.player and { w.player.cellX, w.player.cellY } or nil,
      available = function(category)
        local out = {}
        for _, key in ipairs(DecorPieces.keys(r, category, owns)) do
          if not Decor.placed(layout, key) then out[#out + 1] = key end
        end
        return out
      end,
      covers = function()
        local out = {}
        for _, key in ipairs(DecorPieces.keys(r, "bed", owns)) do out[#out + 1] = DecorPieces.decoId(key) end
        if #out == 0 then out[1] = 2 end
        return out
      end,
      changed = function(what, key)
        local id = DecorPieces.decoId(key)
        if what == "setup" and id then DecorRoom.takeFromBedroom(bedroomState(), id) end
        d.save(layout)
        repaint()
      end,
      sfx = function(name) if w.playSfxNamed then pcall(w.playSfxNamed, w, name) end end,
      onClose = function(changed)
        for _, h in ipairs(hidden) do
          rawset(h.s, "draw", h.draw)
          rawset(h.s, "isOpaque", h.opaque)
        end
        if not leave and g.stack:top() == mode then g.stack:pop() end
        if onDone then onDone(changed) end
      end,
    })
    g.stack:push(mode)
    return true
  end

  return d
end

return DecorRoom
