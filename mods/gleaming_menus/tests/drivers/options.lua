-- Gleaming Menus PR 5 in the real game: OPTIONS with every mod's rows.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_menus/tests/drivers/options.lua
--
-- OPTIONS opens drawn as Gleaming's list with the Gleaming pages first and
-- no Gleaming mod under Other (docs/dev/options-tree-plan.md); every page
-- and sub-page opens, each row described in two lines; Comfort > Walking
-- shows gleaming_comforts' rows, a switch steps the mod's own option (the
-- same value its Mods page shows); World holds the house; OPTIONS CRYSTAL
-- gives Crystal's screen back, the pages still there.  Shots in SHOT_DIR
-- (options-<n>-<name>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[options] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[options] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/options-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local menus = loader.exports.gleaming_menus
  local OptionsView = menus and menus.OptionsView
  if not ok(menus and menus.optionsOn and menus.optionsOn() == true, "OPTIONS is GLEAMING by default") then
    return finish()
  end
  game.world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local overworld = game.stack:top()

  game:showOptions()
  U.wait(40)
  local menu = game.stack:top()
  local rows = menu and menu:visible() or {}
  ok(rows[1] and rows[1].section == "Gleaming", "the Gleaming pages first (%s)", tostring(rows[1] and rows[1].label))
  local before = menus.optionsDrawn()
  U.wait(10)
  ok(menus.optionsDrawn() > before, "drawn as Gleaming's list")
  shot("top")
  for _ = 1, 6 do U.tap(game, "down") U.wait(6) end
  shot("top-scrolled")
  for _ = 1, 6 do U.tap(game, "up") U.wait(6) end

  -- The pages: each opens on A, and a sub-page's row on a page too.
  local function open(on, id)
    for i, row in ipairs(on:visible()) do
      if row.id == id then
        on.index = i
        on:ensureVisible()
        U.wait(5)
        U.tap(game, "a") U.wait(30)
        return game.stack:top() ~= on and game.stack:top() or nil
      end
    end
    return nil
  end
  local function back(page)
    U.tap(game, "b") U.wait(20)
    return game.stack:top() ~= page
  end
  -- The pages whose mods are installed (Gold and Silver have no Comforts,
  -- Exp. or House: those pages are not there).
  local present, strays = {}, {}
  for _, row in ipairs(menu:visible()) do
    present[row.id or ""] = true
    local mod = tostring(row.id or ""):match("^mod:(.+)$")
    if mod and mod:match("^gleaming_") then strays[#strays + 1] = mod end
  end
  ok(#strays == 0, "no Gleaming mod under Other (%s)", table.concat(strays, ", "))
  local comforts = loader.mods and loader.mods.gleaming_comforts and loader.mods.gleaming_comforts.state == "loaded"
  local house = loader.mods and loader.mods.gleaming_house and loader.mods.gleaming_house.state == "loaded"
  ok(present["gleaming.look"] and (present["gleaming.comfort"] or not comforts) and true or false,
    "the Look page, and the Comfort page with Gleaming Comforts")
  -- Every row's description fits the footer in the real small font.
  local function described(id, page)
    local long = {}
    for _, row in ipairs(page.rows) do
      local d = OptionsView.describe(row, page)
      if not d.desc or not OptionsView.footer(d.desc, d.default).fits then long[#long + 1] = row.label end
    end
    ok(#long == 0, "%s: every row described in two lines (%s)", id, table.concat(long, ", "))
  end
  for _, id in ipairs({ "gleaming.rules", "gleaming.battles",
    "gleaming.exp", "gleaming.comfort", "gleaming.world", "gleaming.look" }) do
    local page = present[id] and open(menu, id)
    if present[id] and ok(page ~= nil, "%s opens", id) then
      described(id, page)
      shot(id:gsub("gleaming%.", ""))
      if id == "gleaming.world" and house then
        local found = false
        for _, row in ipairs(page.rows) do found = found or row.gleamingMod == "gleaming_house" end
        ok(found, "the World page holds the house's rows")
      end
      local subs = {}
      for _, row in ipairs(page.rows) do if row.gleamingSub then subs[#subs + 1] = row.gleamingSub end end
      for _, subId in ipairs(subs) do
        local sub = open(page, subId)
        if ok(sub ~= nil and sub.sub == true, "%s opens", subId) then
          described(subId, sub)
          shot(subId:gsub("gleaming%.", ""))
          if subId == "gleaming.comfort.walking" then
            loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
            loader.modOptions.gleaming_comforts.repelAgain = true
            local was = true
            sub.index = 1
            local row = sub:row()
            ok(row and row.gleamingMod == "gleaming_comforts" and row.id == "repelAgain",
              "Walking's first row is REPEL AGAIN (%s)", tostring(row and row.label))
            U.tap(game, "right") U.wait(10)
            local now = loader.modOptions.gleaming_comforts.repelAgain
            ok(now == (was == false), "right steps REPEL AGAIN (%s -> %s)", tostring(was), tostring(now))
            shot("walking-changed")
          end
          ok(back(sub), "B goes back to the page")
        end
      end
      ok(back(page), "B goes back")
    end
  end

  loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
  loader.modOptions.gleaming_menus.options = "crystal"
  U.wait(10)
  local drawn = menus.optionsDrawn()
  U.wait(10)
  ok(menus.optionsDrawn() == drawn, "OPTIONS CRYSTAL: Crystal's screen")
  shot("crystal")
  loader.modOptions.gleaming_menus.options = "gleaming"
  for _ = 1, 10 do
    if game.stack:top() == overworld then break end
    U.tap(game, "b") U.wait(20)
  end
  if not comforts then return finish() end
  -- Left: the step is kept, where the Mods page keeps it.
  local saved = game.options and game.options.modOptions and game.options.modOptions.gleaming_comforts
  local kept = game.save.options and game.save.options.modOptions and game.save.options.modOptions.gleaming_comforts
  ok(loader.modOptions.gleaming_comforts.repelAgain == false and saved and saved.repelAgain == false
    and kept and kept.repelAgain == false, "after leaving, REPEL AGAIN stays off (loader, options, save)")
  loader.modOptions.gleaming_comforts.repelAgain = true
  if saved then saved.repelAgain = true end
  if kept then kept.repelAgain = true end
  finish()
end
