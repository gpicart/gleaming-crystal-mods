-- The bag, the money and the badges in the debug menu
-- (docs/dev/debug-plan.md, pull request 2).
--
--   Items     a tab a pocket (Items, Balls, Key, TM/HM), every item the
--             game has, another mod's new ones included (TM51 and up), with
--             how many the bag holds; A sets the count (0 to 99, a key item
--             or a TM/HM 0 or 1).  TM/HM starts with "Give every TM and HM".
--             The engine's own bag (src/inventory/Bag.lua) does the adding,
--             so the pockets keep their room and their order.
--   Money     0 to 999999
--   Badges    the sixteen, each on or off, and "All badges" / "No badges"
--
-- Every change backs the save up first (ctx.touch).
local Items = {}

Items.ORDER = { items = 30, money = 40, badges = 45 }
Items.POCKETS = { { "ITEM", "Items" }, { "BALL", "Balls" }, { "KEY_ITEM", "Key" }, { "TM_HM", "TM/HM" } }
Items.ONE = { KEY_ITEM = true, TM_HM = true }
Items.MAX_STACK = 99
Items.MAX_MONEY = 999999
Items.JOHTO = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "MINERAL", "STORM", "GLACIER", "RISING" }
Items.KANTO = { "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }

-- ------------------------------------------------------------ pure

-- Whether an item record is a real item: not one of the ROM's unused
-- slots ("TERU-SAMA", no name).
function Items.real(id, def)
  if type(def) ~= "table" or type(def.name) ~= "string" or def.name == "" then return false end
  if def.name == "?" or def.name == "TERU-SAMA" then return false end
  return not tostring(id):match("^ITEM_%x%x$")
end

-- The item ids of a pocket (or "held": the ones with a held effect; nil:
-- every one), TMs and HMs by number and the rest by name.
function Items.ids(items, which, Names)
  local out = {}
  for id, def in pairs(items or {}) do
    if Items.real(id, def) then
      local fits
      if which == nil then fits = true
      elseif which == "held" then fits = def.heldEffect and def.heldEffect ~= "HELD_NONE"
      else fits = (def.pocket or "ITEM") == which end
      if fits then out[#out + 1] = id end
    end
  end
  local function key(id)
    local def = items[id]
    local label = tostring(def.tmLabel or def.name)
    -- HMs after every TM, the new TMs (TM51 and up) in their place.
    local hm, n = label:match("^(%a)M(%d+)$")
    if hm then return string.format("%s%05d", hm == "T" and "1" or "2", tonumber(n)) end
    return "0" .. Names.of(def, id)
  end
  table.sort(out, function(a, b) return key(a) < key(b) end)
  return out
end

-- How many of an item the bag holds.
function Items.count(save, id)
  return (save and save.inventory and save.inventory[id]) or 0
end

-- Sets the bag's count of `id` through the engine's Bag: answers false and
-- why when the pocket has no room.
function Items.setCount(save, id, n, data, Bag)
  local have = Items.count(save, id)
  if n > have then
    if not Bag.add(save, id, n - have, data) then return false, "the pocket is full" end
  elseif n < have then
    Bag.remove(save, id, have - n, data)
  end
  return true
end

-- Every TM and HM, one each.  Answers how many were added.
function Items.giveAllTms(save, data, Bag, Names)
  local n = 0
  for _, id in ipairs(Items.ids(data.items, "TM_HM", Names)) do
    if Items.count(save, id) == 0 and Bag.add(save, id, 1, data) then n = n + 1 end
  end
  return n
end

function Items.hasBadge(save, store, name)
  local owned = save and save.player and save.player[store]
  return type(owned) == "table" and owned[name] == true
end

function Items.setBadge(save, store, name, on)
  save.player = save.player or {}
  save.player[store] = save.player[store] or {}
  save.player[store][name] = on and true or nil
  return true
end

function Items.badgeCount(save)
  local n = 0
  for _, name in ipairs(Items.JOHTO) do if Items.hasBadge(save, "badges", name) then n = n + 1 end end
  for _, name in ipairs(Items.KANTO) do if Items.hasBadge(save, "kantoBadges", name) then n = n + 1 end end
  return n
end

function Items.money(save)
  return (save and save.player and save.player.money) or 0
end

-- ------------------------------------------------------------ the pages

function Items.register(api, deps)
  local Names, List = deps.Names, deps.List
  local function Bag() return deps.Bag or require("src.inventory.Bag") end

  local function edit(ctx, fn, note)
    ctx.touch()
    local ok, why = fn()
    if not ok then
      ctx.say("Cannot: " .. tostring(why or "?"), List.COL.red)
      return false
    end
    if note then ctx.say(note) end
    return true
  end

  local function openBag(ctx)
    local game = ctx.game
    local data, save = game.data, game.save
    api.list({
      title = "Items", tabs = { "Items", "Balls", "Key", "TM/HM" }, hint = "A Count   SEL Pocket   B Back",
      rows = function(tab)
        local pocket = Items.POCKETS[tab][1]
        local rows = {}
        if pocket == "TM_HM" then
          rows[1] = { label = "Give every TM and HM", action = function(c)
            local n
            edit(c, function() n = Items.giveAllTms(save, data, Bag(), Names) return true end)
            c.say(n .. " TMs and HMs added")
          end }
        end
        for _, id in ipairs(Items.ids(data.items, pocket, Names)) do
          local n = Items.count(save, id)
          rows[#rows + 1] = { label = Names.item(data, id), value = "\xc3\x97" .. n,
            colour = n > 0 and List.COL.green or nil,
            action = function(c)
              if Items.ONE[pocket] then
                local want = n > 0 and 0 or 1
                edit(c, function() return Items.setCount(save, id, want, data, Bag()) end,
                  want == 1 and "Given" or "Taken")
                return
              end
              api.number({ title = Names.item(data, id), label = "How many", min = 0, max = Items.MAX_STACK,
                value = n > 0 and n or 1,
                onSet = function(v, nctx)
                  edit(nctx, function() return Items.setCount(save, id, v, data, Bag()) end,
                    Names.item(data, id) .. " \xc3\x97" .. v)
                end })
            end }
        end
        return rows
      end,
    })
  end

  local function openBadges(ctx)
    local save = ctx.game.save
    api.list({
      title = "Badges", hint = "A On/Off   B Back",
      rows = function()
        local rows = {
          { label = "All badges", action = function(c)
            edit(c, function()
              for _, n in ipairs(Items.JOHTO) do Items.setBadge(save, "badges", n, true) end
              for _, n in ipairs(Items.KANTO) do Items.setBadge(save, "kantoBadges", n, true) end
              return true
            end, "All 16 badges")
          end },
          { label = "No badges", action = function(c)
            edit(c, function()
              for _, n in ipairs(Items.JOHTO) do Items.setBadge(save, "badges", n, false) end
              for _, n in ipairs(Items.KANTO) do Items.setBadge(save, "kantoBadges", n, false) end
              return true
            end, "No badges")
          end },
        }
        local function add(store, name)
          local on = Items.hasBadge(save, store, name)
          rows[#rows + 1] = { label = Names.pretty(name) .. " Badge", value = on and "On" or "Off",
            colour = on and List.COL.green or nil,
            action = function(c) edit(c, function() return Items.setBadge(save, store, name, not on) end) end }
        end
        for _, n in ipairs(Items.JOHTO) do add("badges", n) end
        for _, n in ipairs(Items.KANTO) do add("kantoBadges", n) end
        return rows
      end,
    })
  end

  api.addRow({ order = Items.ORDER.items, label = "Items",
    value = function(ctx)
      local n = 0
      for id, c in pairs((ctx.game.save and ctx.game.save.inventory) or {}) do
        if c > 0 and not tostring(id):find("BADGE", 1, true) then n = n + 1 end
      end
      return n .. " kinds"
    end,
    action = openBag })
  api.addRow({ order = Items.ORDER.money, label = "Money",
    value = function(ctx) return "\xc2\xa5" .. Items.money(ctx.game.save) end,
    action = function(ctx)
      local save = ctx.game.save
      api.number({ title = "Money", label = "Money", min = 0, max = Items.MAX_MONEY, value = Items.money(save),
        step = 1000, big = 100000, format = function(v) return "\xc2\xa5" .. v end,
        onSet = function(v, nctx)
          edit(nctx, function()
            save.player = save.player or {}
            save.player.money = v
            return true
          end, "Money \xc2\xa5" .. v)
        end })
    end })
  api.addRow({ order = Items.ORDER.badges, label = "Badges",
    value = function(ctx) return Items.badgeCount(ctx.game.save) .. " badges" end,
    action = openBadges })
end

return Items
