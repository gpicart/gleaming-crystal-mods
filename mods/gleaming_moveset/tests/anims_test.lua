-- Gleaming Moveset, PRs 14 to 16 (docs/dev/moveset-plan.md, "Animations"):
-- the own animations, composed of Crystal's pieces by name.
--
-- No ROM: the names are checked against the ordered name lists gen1recomp
-- ships for Crystal (tools/rom_manifest_crystal.json), and the install runs
-- on a stand-in of the data made of those names.  With CRYSTAL_DATA (a
-- folder holding the battle_anims.lua gen1recomp writes on import) each
-- script is also checked against the player's own data: every object's
-- sheet loaded before it is drawn, and the sheets within the tiles there
-- are.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local AnimRunner = require("src.battle.gen2.AnimRunner")
local Anims = require("mods.gleaming_moveset.src.Anims")
local Moves = require("mods.gleaming_moveset.src.Moves")

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local C = manifest.constants
local function set(list)
  local out = {}
  for _, v in ipairs(list) do out[v] = true end
  return out
end
local objects, sheets = set(C.battleAnimObjectOrder), set(C.battleAnimGfxOrder)
local effects, sounds = set(C.battleBgEffectOrder), set(C.sfxOrder)
local palettes = set(C.battleAnimObPaletteOrder)

-- ------------------------------------------------------------- the names

T.eq(#Anims.ORDER, 94, "wave 1 (Wave Crash and Gleaming Crystal's 23), wave 2 (30) and wave 3 (40)")
local Wave3 = require("mods.gleaming_moveset.src.anims.Wave3")
T.eq(#Wave3.ORDER, 40, "wave 3 is the forty modern moves")
local modern = {}
for i = #Moves.ORDER - 39, #Moves.ORDER do modern[Moves.ORDER[i]] = true end
for _, id in ipairs(Wave3.ORDER) do
  T.check(modern[id], id .. " is one of the modern block (wave 3)")
  T.check(Wave3.SCRIPTS[id] ~= nil, id .. " has its wave 3 script")
end
for name in pairs(Wave3.TINTS) do
  T.check(Anims.TINTS[name] == Wave3.TINTS[name], name .. ": wave 3's copy is the one installed")
end
local seen = {}
for _, id in ipairs(Anims.ORDER) do
  T.check(Moves.LIST[id] ~= nil, id .. " is one of the mod's moves")
  T.check(not seen[id], id .. " once")
  seen[id] = true
end
for name, tint in pairs(Anims.TINTS) do
  T.check(objects["BATTLE_ANIM_OBJ_" .. tint[1]], name .. ": Crystal has the object " .. tint[1])
  T.check(palettes["PAL_BATTLE_OB_" .. tint[2]], name .. ": Crystal has the palette " .. tint[2])
  T.check(tint[3] == nil or set(C.battleAnimFuncOrder)["BATTLE_ANIM_FUNC_" .. tint[3]],
    name .. ": Crystal has the movement " .. tostring(tint[3]))
end

local KNOWN = {
  ["1gfx"] = true, ["2gfx"] = true, ["3gfx"] = true, ["4gfx"] = true, ["5gfx"] = true,
}
for cmd in pairs(AnimRunner.COMMANDS) do KNOWN[cmd] = true end
KNOWN.ret, KNOWN.wait = true, true

for _, id in ipairs(Anims.ORDER) do
  local scripts, order = Anims.scriptsOf(id)
  T.check(scripts[id] ~= nil, id .. " has a script")
  for _, name in ipairs(order) do
    local rows = scripts[name]
    T.eq(rows[#rows][1], "ret", name .. " ends with ret")
    local waits, kinds, sheetsLoaded, copies = 0, {}, 0, false
    for _, row in ipairs(rows) do
      -- The runner keeps five sheets; a battler's copy takes two of them,
      -- and one kind of copy per script (the second would find no room).
      local count = tonumber(tostring(row[1]):match("^(%d)gfx$"))
      if count then sheetsLoaded = math.max(sheetsLoaded, count) end
      if row[1] == "battlergfx_1row" or row[1] == "battlergfx_2row" then
        kinds[row[1]] = true
        copies = true
      end
      T.check(KNOWN[row[1]], name .. ": a command of the runner: " .. tostring(row[1]))
      if row[1] == "wait" then waits = waits + row[2] end
      for j = 2, #row do
        local arg = row[j]
        if type(arg) == "string" then
          local kind, value = arg:match("^(%a+):(.+)$")
          if kind == "obj" then
            T.check(Anims.TINTS[value] or objects["BATTLE_ANIM_OBJ_" .. value], name .. ": object " .. value)
          elseif kind == "gfx" then
            T.check(sheets["BATTLE_ANIM_GFX_" .. value], name .. ": sheet " .. value)
          elseif kind == "bg" then
            T.check(effects["BATTLE_BG_EFFECT_" .. value], name .. ": BG effect " .. value)
          elseif kind == "sfx" then
            T.check(sounds["Sfx_" .. value], name .. ": sound " .. value)
          elseif kind == "sub" then
            T.check(scripts[value] ~= nil, name .. ": branch " .. value)
          else
            T.check(false, name .. ": a named argument: " .. arg)
          end
        end
      end
    end
    T.check(waits >= 8 and waits <= 400, name .. " lasts a while (" .. waits .. " frames of waits)")
    local nkinds = 0
    for _ in pairs(kinds) do nkinds = nkinds + 1 end
    T.check(nkinds <= 1, name .. ": one kind of battler copy")
    T.check(not copies or sheetsLoaded <= 3, name .. ": room for the battler's copy beside the sheets")
  end
end

-- ------------------------------------------------------------- the install

local function standIn()
  local anims = { scripts = {}, moves = {}, objects = {}, gfx = {} }
  for name in pairs(objects) do
    anims.objects[name] = { frameset = "F", func = "N", gfx = "G", palette = "PAL_BATTLE_OB_GRAY", flags = 1 }
  end
  for name in pairs(sheets) do anims.gfx[name] = { tiles = 1 } end
  for _, id in ipairs(Anims.ORDER) do anims.moves[id] = "borrowed" end
  anims.moves.TACKLE = "tackle"
  return { gen2BattleAnims = anims, audio = { sfxOrder = C.sfxOrder } }
end

do
  local data = standIn()
  local done, missing = Anims.install(data)
  T.eq(#done, #Anims.ORDER, "every move of the wave gets its own script")
  T.eq(next(missing), nil, "nothing missing")
  local anims = data.gen2BattleAnims
  T.eq(anims.moves.TACKLE, "tackle", "Crystal's own moves keep theirs")
  for _, id in ipairs(Anims.ORDER) do
    local key = anims.moves[id]
    T.eq(key, Anims.SCRIPT_PREFIX .. id, id .. " points at its script")
    for _, row in ipairs(anims.scripts[key] or {}) do
      if row[1] == "sound" then
        T.check(type(row[3]) == "number" and C.sfxOrder[row[3] + 1] ~= nil, id .. ": a sound by its index")
      elseif row[1] == "obj" then
        T.check(anims.objects[row[2]] ~= nil, id .. ": the object is in the data: " .. tostring(row[2]))
      elseif row[1] == "if_param_equal" then
        T.check(anims.scripts[row[3]] ~= nil, id .. ": the branch is in the data")
      end
    end
  end
  local copy = anims.objects[Anims.OBJECT_PREFIX .. "BITE_RED"]
  T.eq(copy and copy.palette, "PAL_BATTLE_OB_RED", "a recoloured copy takes its palette")
  T.eq(copy and copy.frameset, "F", "and keeps the rest of Crystal's object")
  T.eq(anims.objects.BATTLE_ANIM_OBJ_BITE.palette, "PAL_BATTLE_OB_GRAY", "the object itself is untouched")

  -- Again: the same.
  local before = 0
  for _ in pairs(anims.scripts) do before = before + 1 end
  Anims.install(data)
  local after = 0
  for _ in pairs(anims.scripts) do after = after + 1 end
  T.eq(after, before, "installing twice adds nothing")
end

-- A piece the data lacks leaves that move on its borrowed animation.
do
  local data = standIn()
  data.gen2BattleAnims.objects.BATTLE_ANIM_OBJ_HYDRO_PUMP = nil
  local done, missing = Anims.install(data)
  T.eq(data.gen2BattleAnims.moves.WAVE_CRASH, "borrowed", "Wave Crash keeps the borrowed one")
  T.eq(missing.WAVE_CRASH, "obj:HYDRO_PUMP", "and says what was missing")
  T.eq(#done, #Anims.ORDER - 4, "the others still get theirs (Liquidation, Aqua Jet and Earth Power need Hydro Pump too)")
  local none = Anims.install({})
  T.eq(#none, 0, "no data, nothing done")
end

-- A script runs to its end on the engine's own runner.
do
  local data = standIn()
  Anims.install(data)
  local anims = data.gen2BattleAnims
  for _, id in ipairs(Anims.ORDER) do
    for _, param in ipairs(id == "PHANTOM_FORCE" and { 0, 1, 2 } or { 0 }) do
      for turn = 0, 1 do
        local runner = AnimRunner.new({ data = anims, constants = C, battleTurn = turn, param = param,
          sfxOrder = C.sfxOrder })
        runner:start(anims.moves[id])
        local ok, frames = pcall(function()
          local n = 0
          while runner:step() and n < 3000 do n = n + 1 end
          return n
        end)
        T.check(ok and frames > 8 and frames < 3000,
          ("%s param %d turn %d runs to its end (%s)"):format(id, param, turn, tostring(frames)))
      end
    end
  end
end

-- ------------------------------------------------------------- the player's data

local dir = os.getenv("CRYSTAL_DATA")
local path = dir and (dir .. "/battle_anims.lua")
local f = path and io.open(path, "r")
if f then
  f:close()
  local real = dofile(path)
  for _, id in ipairs(Anims.ORDER) do
    local scripts = Anims.compile(id, real, C.sfxOrder)
    T.check(scripts ~= nil, id .. " compiles on the imported data")
    for name, rows in pairs(scripts or {}) do
      local loaded, tiles = {}, 0
      for _, row in ipairs(rows) do
        local count = tonumber(row[1]:match("^(%d)gfx$"))
        if count then
          loaded, tiles = {}, 0
          for i = 2, count + 1 do
            loaded[row[i]] = true
            tiles = tiles + (real.gfx[row[i]] and real.gfx[row[i]].tiles or 0)
          end
          T.check(tiles <= AnimRunner.MAX_ANIM_TILES, name .. ": the sheets fit (" .. tiles .. " tiles)")
        elseif row[1] == "battlergfx_1row" or row[1] == "battlergfx_2row" then
          -- The copy of a battler's pic sits at fixed tiles (the runner's
          -- BATTLER_TILES): the sheets loaded must end below it.  The
          -- runner's names cross (_1row loads two rows).
          local rows2 = row[1] == "battlergfx_1row"
          local start = (rows2 and AnimRunner.BATTLER_TILES.twoRow or AnimRunner.BATTLER_TILES.oneRow).player
          T.check(tiles <= start, ("%s: the sheets (%d tiles) stay below the battler's copy (%d)")
            :format(name, tiles, start))
        elseif row[1] == "obj" then
          local object = real.objects[row[2]] or Anims.tints(real)[row[2]]
          T.check(object and loaded[object.gfx], name .. ": " .. row[2] .. "'s sheet is loaded first")
        end
      end
    end
  end
else
  print("CRYSTAL_DATA not set (or no battle_anims.lua there): the check against imported data is skipped")
end

T.finish("gleaming_moveset animations")
