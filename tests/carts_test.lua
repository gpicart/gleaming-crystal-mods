-- The cartridges (docs/dev/packs-plan.md, PR 2; carts/README.md): the rules
-- every carts/<id>/ folder keeps, read from the repository itself.
--
--   * Gleaming Complete pins every released mod of this repository, packs
--     left out; Gleaming Hard pins the Modern UI, Modern Battle Mechanics and
--     Hard Mode packs' dependencies, and sets DIFFICULTY to HARD;
--   * a pin of this repository names only its id (and enabled or options):
--     tools/release.sh writes the rest; every hard dependency of a pin is
--     pinned too, and every option a pin sets is one its mod defines;
--   * a cartridge plays Crystal, is open (gen1recomp gives a sealed one's
--     pins only the cartridge's options at every boot), pins no other
--     repository's mod, and has its label, index entry and description.
--
-- No ROM, no build.  The built .g1rcart is checked by cartkit in
-- tools/release.sh and played by tools/drivers/carts.lua.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")

local REPO = "gpicart/gleaming-crystal-mods"
local DEV_ONLY = { gleaming_debug = true }        -- tools/release.sh DEV_ONLY
local CARTS = { "gleaming_complete", "gleaming_hard" }
local HARD_PACKS = { "gleaming_pack_look", "gleaming_pack_modern", "gleaming_pack_challenge" }
local HARD_OPTIONS = { gleaming_difficulty = { difficulty = "hard" } }
-- What tools/release.sh writes into a template; a template never carries it.
local WRITTEN = { "version", "engine", "load_order" }
local PIN_KEYS = { id = true, enabled = true, options = true }

local function readFile(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local text = f:read("*a")
  f:close()
  return text
end

local function readJson(path)
  local text = readFile(path)
  return text and Json.decode(text) or nil
end

local function depId(spec)
  local id = type(spec) == "table" and spec.id or spec
  return (tostring(id):match("^[^@#]+"))
end

-- The released mods, by manifest, packs apart.
local manifests, released, packs = {}, {}, {}
local p = assert(io.popen("ls mods"))
for name in p:lines() do
  local m = readJson("mods/" .. name .. "/manifest.json")
  if m and not DEV_ONLY[name] then
    manifests[name] = m
    if name:match("^gleaming_pack_") then packs[name] = m else released[#released + 1] = name end
  end
end
p:close()
table.sort(released)

-- The folders: exactly the two of the plan.
local folders = {}
p = assert(io.popen("ls carts"))
for name in p:lines() do
  if readFile("carts/" .. name .. "/cart-template.json") then folders[#folders + 1] = name end
end
p:close()
table.sort(folders)
T.eq(table.concat(folders, ","), table.concat(CARTS, ","), "carts/ holds the plan's two cartridges")

local function pinSet(cart)
  local out = {}
  for _, pin in ipairs(cart.mods or {}) do out[pin.id] = pin end
  return out
end

local function sortedKeys(map)
  local out = {}
  for k in pairs(map) do out[#out + 1] = k end
  table.sort(out)
  return out
end

local templates = {}
for _, id in ipairs(CARTS) do
  local cart = readJson("carts/" .. id .. "/cart-template.json")
  T.check(cart ~= nil, id .. ": cart-template.json is JSON")
  if cart then
    templates[id] = cart
    T.eq(cart.id, id, id .. ": the template's id is its folder")
    T.eq(cart.base, "crystal", id .. ": plays Crystal")
    T.eq(cart.seal, "open", id .. ": is open (carts/README.md)")
    T.eq(cart.repo, REPO, id .. ": names this repository")
    T.eq(cart.label, "label.png", id .. ": its label is label.png")
    T.check(type(cart.title) == "string" and cart.title:match("^Gleaming ") ~= nil, id .. ": titled Gleaming ...")
    T.check(type(cart.summary) == "string" and #cart.summary <= 120, id .. ": a summary within cartkit's 120")
    for _, key in ipairs(WRITTEN) do
      T.eq(cart[key], nil, id .. ": the template leaves " .. key .. " to tools/release.sh")
    end
    T.check(type(cart.mods) == "table" and #cart.mods > 0 and #cart.mods <= 64, id .. ": pins 1 to 64 mods")

    local seen = {}
    for _, pin in ipairs(cart.mods or {}) do
      T.check(not seen[pin.id], id .. ": pins " .. tostring(pin.id) .. " once")
      seen[pin.id] = true
      local m = manifests[pin.id]
      T.check(m ~= nil and not packs[pin.id], id .. ": " .. tostring(pin.id) .. " is a released mod, not a pack")
      for key in pairs(pin) do
        T.check(PIN_KEYS[key] == true, id .. ": " .. pin.id .. "'s pin leaves " .. key .. " to tools/release.sh")
      end
      if m then
        T.check(m.games and table.concat(m.games, ","):find("crystal") ~= nil,
          id .. ": " .. pin.id .. " runs on Crystal")
        for _, spec in ipairs(m.dependencies or {}) do
          T.check(pinSet(cart)[depId(spec)] ~= nil,
            id .. ": " .. pin.id .. "'s dependency " .. depId(spec) .. " is pinned")
        end
        local main = readFile("mods/" .. pin.id .. "/main.lua") or ""
        for key in pairs(pin.options or {}) do
          T.check(main:find('key = "' .. key .. '"', 1, true) ~= nil,
            id .. ": " .. pin.id .. " defines the option " .. key)
        end
      end
      if pin.enabled ~= nil then
        T.check(type(pin.enabled) == "boolean", id .. ": " .. pin.id .. " enabled is a boolean")
      end
    end

    local label = readFile("carts/" .. id .. "/label.png") or ""
    T.eq(label:sub(1, 8), "\137PNG\r\n\26\n", id .. ": label.png is a PNG")
    local w = label:byte(17) * 2 ^ 24 + label:byte(18) * 2 ^ 16 + label:byte(19) * 2 ^ 8 + label:byte(20)
    local h = label:byte(21) * 2 ^ 24 + label:byte(22) * 2 ^ 16 + label:byte(23) * 2 ^ 8 + label:byte(24)
    T.check(w == 500 and h == 441, id .. ": the label is 500x441, the launcher's own size")
    T.check(#label < 256 * 1024, id .. ": the label is small (cartkit warns from 256 KB)")

    local meta = readJson("carts/" .. id .. "/meta.json")
    T.check(meta ~= nil, id .. ": has an index entry")
    if meta then
      T.eq(meta.id, id, id .. ": the entry's id")
      T.eq(meta.title, cart.title, id .. ": the entry's title")
      T.eq(meta.github, REPO, id .. ": the entry reads this repository's Releases")
      T.eq(meta.downloadURL, ("https://github.com/%s/releases/latest/download/cart-%s.zip"):format(REPO, id),
        id .. ": the entry points the index's scan at the Lua-free bundle")
      local tags = {}
      for _, t in ipairs(meta.tags or {}) do tags[t] = true end
      T.check(tags.cart and tags.crystal, id .. ": the entry is tagged cart and crystal")
      T.check(#(meta.tags or {}) <= 8, id .. ": at most the index's 8 tags")
      for _, key in ipairs({ "summary", "version", "base", "seal", "shell", "mods", "load_order", "game_version" }) do
        T.eq(meta[key], nil, id .. ": the entry leaves " .. key .. " to tools/release.sh")
      end
    end
    T.check(readFile("carts/" .. id .. "/description.md") ~= nil, id .. ": has an index description")
  end
end

-- Gleaming Complete: every released mod.
local complete = templates.gleaming_complete
if complete then
  T.eq(table.concat(sortedKeys(pinSet(complete)), ","), table.concat(released, ","),
    "gleaming_complete pins every released mod of this repository")
  for _, pin in ipairs(complete.mods) do
    T.eq(pin.options, nil, "gleaming_complete leaves " .. pin.id .. " at its own defaults")
    T.eq(pin.enabled, nil, "gleaming_complete ships " .. pin.id .. " on")
  end
end

-- Gleaming Hard: the three packs' dependencies, DIFFICULTY on HARD.
local hard = templates.gleaming_hard
if hard then
  local want = {}
  for _, pack in ipairs(HARD_PACKS) do
    for _, spec in ipairs(packs[pack] and packs[pack].dependencies or {}) do want[depId(spec)] = true end
  end
  T.eq(table.concat(sortedKeys(pinSet(hard)), ","), table.concat(sortedKeys(want), ","),
    "gleaming_hard pins the Modern UI, Modern Battle Mechanics and Hard Mode packs' mods")
  local pins = pinSet(hard)
  for _, pin in ipairs(hard.mods) do
    local expected = HARD_OPTIONS[pin.id]
    if expected then
      for key, value in pairs(expected) do
        T.eq(pin.options and pin.options[key], value, "gleaming_hard sets " .. pin.id .. " " .. key .. " to " .. value)
      end
    else
      T.eq(pin.options, nil, "gleaming_hard leaves " .. pin.id .. " at its own defaults")
    end
    T.eq(pin.enabled, nil, "gleaming_hard ships " .. pin.id .. " on")
  end
  T.check(pins.gleaming_difficulty ~= nil, "gleaming_hard pins Gleaming Difficulty")
end

T.finish("carts")
