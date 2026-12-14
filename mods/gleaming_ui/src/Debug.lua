-- Gleaming UI's rows in the debug menu (gleaming_debug, a development tool;
-- docs/dev/ui-plan.md, gleaming_ui PR 3).  Only used when that mod is
-- installed: main.lua asks `mod.find("gleaming_debug")` when the game is
-- ready and hands its exports here.  Nothing here runs in a game without it.
--
-- The rows sit on the Mods page, in the UI tab, under the mod's options
-- (FRAME and SPEAKER TAB; the debug menu lists those itself).  Each opens a
-- real dialogue box over the menu, so the card, the tab and the highlight
-- can be looked at without walking to someone:
--
--   Named line     ELM's line from the ROM: the tab, the name off the text
--   Page by page   a line where the player speaks on some pages only
--   Trainer        a line with a trainer's tab, the longest Crystal has
--   YES/NO         a question: the card and the highlight
--   Map sign       closes the menu and puts up the map's name sign for the
--                  place the player is in (Crystal only)
--   Names found    how many paragraphs of the ROM's texts start with a name
--   Kit            the kit's version the other UI mods read
local Debug = {}

Debug.ID = "gleaming_ui"
Debug.TITLE = "UI"
-- ROM texts by key (Crystal 1.1): ELM on the starters, and the player asking
-- for the POKé DOLL, on pages 1, 3 and 4.
Debug.ELM = "1e:53c8"
Debug.DOLL = "62:7064"
-- Crystal's longest trainer tab.
Debug.TRAINER = "PKMN TRAINER RED"
Debug.TRAINER_LINE = "…{DONE}"
Debug.QUESTION = "Does this look\nright to you?{DONE}"

-- How many paragraphs of `texts` start with a name, by `split`.
function Debug.countNames(texts, split)
  local n = 0
  for _, body in pairs(texts or {}) do
    if type(body) == "string" then
      for paragraph in (body .. "\f"):gmatch("(.-)\f") do
        if split(paragraph) then n = n + 1 end
      end
    end
  end
  return n
end

-- Adds the UI tab.  `api` is gleaming_debug's exports; `deps` comes from
-- main.lua: { TextBox, Speaker, KIT, MapNameSign }.
function Debug.register(api, deps)
  local TextBox, Speaker = deps.TextBox, deps.Speaker
  local counted = nil

  local function texts(game)
    local vm = game and game.world and game.world.vm
    return vm and vm.text or nil
  end

  -- A dialogue box over the menu; TextBox pops itself when done.
  local function show(ctx, text, opts)
    if type(text) ~= "string" then return ctx.say("Not in this ROM's texts") end
    ctx.game.stack:push(TextBox.new(ctx.game, text, nil, opts))
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Named line", value = "ELM", action = function(ctx)
            local t = texts(ctx.game)
            show(ctx, t and t[Debug.ELM])
          end },
        { label = "Page by page", value = "You", action = function(ctx)
            local t = texts(ctx.game)
            show(ctx, t and t[Debug.DOLL])
          end },
        { label = "Trainer", value = "Red", action = function(ctx)
            Speaker.as(Debug.TRAINER, show, ctx, Debug.TRAINER_LINE)
          end },
        { label = "YES/NO", value = "Ask", action = function(ctx)
            show(ctx, Debug.QUESTION, {
              choice = function(yes) ctx.say(yes and "YES" or "NO") end,
            })
          end },
        { label = "Map sign", value = "Show", action = function(ctx)
            if not deps.MapNameSign then return ctx.say("Crystal only") end
            local world = ctx.game and ctx.game.world
            local name = world and world.landmarkName and world:landmarkName()
            if not name then return ctx.say("No place here") end
            ctx.close()
            world.mapSign = { timer = deps.MapNameSign.DURATION or 60, frames = 0, shown = false,
              name = (name:gsub("\n", " ")) }
          end },
        { label = "Names found", dim = true, value = function(ctx)
            if counted == nil then
              local t = texts(ctx and ctx.game)
              if not t then return "?" end
              counted = Debug.countNames(t, Speaker.split)
            end
            return tostring(counted)
          end },
        { label = "Kit", dim = true, value = "KIT " .. tostring(deps.KIT) },
      }
    end,
  })
end

return Debug
