-- Gleaming Card's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/card-plan.md, gleaming_card PR 4).  Only used when that
-- mod is installed: main.lua asks `mod.find("gleaming_debug")` when the
-- game is ready and hands its exports here.  Nothing here runs in a game
-- without it.
--
-- The rows sit on the Mods page, in the Card tab, under the mod's option
-- (TRAINER CARD; the debug menu lists it itself):
--
--   Rank          the stars the licence shows: the save's, or 0 to 4
--                 (only on the card; the save is not touched)
--   All badges    the sixteen badges into the save
--   Sample cards  Records and Stats with sample rows (twenty marks, ten
--                 counters, nine parts), with or without Gleaming Records
--   Open card     the trainer card, as START opens it
local Debug = {}

Debug.ID = "gleaming_card"
Debug.TITLE = "Card"

-- What the card shows instead of the save, read by src/Screen.lua: rank
-- (nil = the save's, else 0-4 stars) and sample (Records and Stats from
-- Debug.records).
Debug.state = { rank = nil, sample = false }

Debug.RANKS = { "hof", "badges", "dex", "completion" }

-- The view's stars for the debug rank, or the view's own.
function Debug.apply(view)
  local n = Debug.state.rank
  if n == nil or not view then return view end
  view.rank = {}
  for i, key in ipairs(Debug.RANKS) do view.rank[key] = i <= n end
  return view
end

-- Sample exports in Gleaming Records' shape.
function Debug.records()
  return {
    marks = function()
      local labels = { "Champion", "16 Badges", "Red", "Pokédex", "Unown", "Shiny", "Tower", "Beasts", "Lugia",
        "Ho-Oh", "Red Gyarados", "Sudowoodo", "Snorlax", "Lv. 100", "Eeveelutions", "Rematch 16", "Heist",
        "Alpha", "Outbreak", "Challenger" }
      local out = {}
      for i, l in ipairs(labels) do out[i] = { key = "m" .. i, label = l, met = i % 3 ~= 0 } end
      return out
    end,
    rows = function()
      return {
        { key = "trainerWins", label = "Trainers", value = "214" },
        { key = "wildKOs", label = "Wild KOs", value = "1873" },
        { key = "caught", label = "Caught", value = "156" }, { key = "hatched", label = "Hatched", value = "23" },
        { key = "shiniesMet", label = "Shinies", value = "2" }, { key = "steps", label = "Steps", value = "48120" },
        { key = "playTime", label = "Time", value = "31:07" }, { key = "rematches", label = "Rematches", value = "12" },
        { key = "heists", label = "Heists", value = "4" }, { key = "alphas", label = "Alphas", value = "7" },
      }
    end,
    tier = function(key)
      local at = { trainerWins = 250, caught = 200, hatched = 25, steps = 50000 }
      return at[key] and { at = at[key] } or nil
    end,
    completion = function()
      local parts = { { "Pokédex", 187, 251 }, { "Badges", 11, 16 }, { "Unown", 26, 26 }, { "Legends", 3, 5 },
        { "Trainers", 301, 540 }, { "Items", 140, 212 }, { "Marks", 13, 20 }, { "Prizes", 9, 25 },
        { "Outbreaks", 4, 20 } }
      local rows = {}
      for i, p in ipairs(parts) do
        rows[i] = { key = "p" .. i, label = p[1], have = p[2], all = p[3], done = p[2] >= p[3] }
      end
      return { rows = rows, total = 62 }
    end,
  }
end

local function rankText()
  local n = Debug.state.rank
  if n == nil then return "Save" end
  return n == 1 and "1 star" or (n .. " stars")
end

-- Adds the Card tab.  `api` is gleaming_debug's exports, `open(game)` the
-- mod's.
function Debug.register(api, open)
  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Rank", value = rankText, action = function(ctx)
            local n = Debug.state.rank
            if n == nil then n = 0 elseif n >= #Debug.RANKS then n = nil else n = n + 1 end
            Debug.state.rank = n
            ctx.say("The licence: " .. rankText())
          end },
        { label = "All badges", value = "Give", action = function(ctx)
            local player = ctx.game and ctx.game.save and ctx.game.save.player
            if not player then return end
            ctx.touch()
            player.badges, player.kantoBadges = player.badges or {}, player.kantoBadges or {}
            for _, k in ipairs({ "ZEPHYR", "HIVE", "PLAIN", "FOG", "MINERAL", "STORM", "GLACIER", "RISING" }) do
              player.badges[k] = true
            end
            for _, k in ipairs({ "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }) do
              player.kantoBadges[k] = true
            end
            ctx.say("Sixteen badges")
          end },
        { label = "Sample cards", value = function() return Debug.state.sample and "ON" or "OFF" end,
          action = function(ctx)
            Debug.state.sample = not Debug.state.sample
            ctx.say(Debug.state.sample and "Records and Stats: samples" or "Records and Stats: the game's")
          end },
        { label = "Open card", value = "Open", action = function(ctx) open(ctx.game) end },
      }
    end,
  })
end

return Debug
