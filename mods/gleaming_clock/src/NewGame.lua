-- A new game with the clock (docs/dev/events-plan.md, gleaming_clock PR 2,
-- decision 3).
--
-- Oak's question ("What time is it?") stays: the game starts on the hour
-- the player sets.  The day is a Monday (the first Monday from the
-- computer's day, so the day counter never goes back), and Mom, when she
-- hands over the POKEGEAR, no longer asks the weekday or about daylight
-- saving: the clock is the game's, there is nothing to set.
--
-- Mom's script (MeetMomScript, maps/PlayersHouse1F.asm, in its two entries:
-- walking up to the player and being talked to) is found by its shape, not
-- by an address:
--
--   writetext  MomGivesPokegearText   "...good trainer. Oh, the day of the
--                                       week isn't set. You mustn't forget!"
--   promptbutton
--   special    SetDayOfWeek
--   writetext  IsItDSTText ... the DST ladder ... sjump .DayOfWeekDone
--
-- and becomes
--
--   writetext  the mod's "...good trainer."   (the first two pages, kept)
--   promptbutton
--   writetext  the mod's "By the way, do you know how to use the PHONE?"
--   yesorno
--   iffalse / sjump  where .DayOfWeekDone's yesorno went
--
-- .DayOfWeekDone ("Come home to adjust your clock for Daylight Saving
-- Time. By the way, do you know how to use the PHONE?") is read through
-- the sjump the ladder ends on, so its two branches are taken from there.
-- A script not shaped as expected is left as it is.
local NewGame = {}

NewGame.MONDAY = 1
NewGame.GEAR_TEXT = "gleaming_clock:mom:pokegear"
NewGame.PHONE_TEXT = "gleaming_clock:mom:phone"
NewGame.TEXT = {
  -- Crystal's MomGivesPokegearText without its last two pages.
  pokegear = "POKéMON GEAR, or\njust POKéGEAR.\f"
    .. "It's essential if\nyou want to be a\vgood trainer.{DONE}",
  phone = "By the way, do you\nknow how to use\vthe PHONE?{DONE}",
}

-- The day a new game starts on: the first Monday from `hostDay`.
function NewGame.firstDay(hostDay)
  hostDay = math.floor(tonumber(hostDay) or 0)
  return hostDay + (NewGame.MONDAY - hostDay) % 7
end

-- The rows of `list` from `i` on that make Mom's ladder: the special's
-- index and, from the end of the ladder, .DayOfWeekDone's key.
local function ladderAt(list, i, special, scripts)
  local row = list[i]
  if not (row and row.op == "special" and row.id == special.setDay) then return nil end
  for j = i + 1, #list do
    local r = list[j]
    if r.op == "sjump" then
      local done = scripts[r.script]
      -- .DayOfWeekDone: writetext, yesorno, iffalse, sjump.
      if type(done) == "table" and done[1] and done[1].op == "writetext" and done[2]
        and done[2].op == "yesorno" and done[3] and done[3].op == "iffalse" and done[4]
        and done[4].op == "sjump" then
        return done
      end
      return nil
    end
    if r.op == "special" and r.id ~= special.dstOn and r.id ~= special.dstOff then return nil end
  end
  return nil
end

-- Mom's scripts edited in `scripts`; the texts put in `texts`.
-- `special` = { setDay, dstOn, dstOff } ids in Crystal's order.  The number
-- of scripts changed.
function NewGame.install(scripts, texts, special)
  if type(scripts) ~= "table" or not (special and special.setDay) then return 0 end
  local changed = 0
  for _, list in pairs(scripts) do
    if type(list) == "table" and not list.gleamingClock then
      for i = 3, #list do
        local done = ladderAt(list, i, special, scripts)
        if done and list[i - 1].op == "promptbutton" and list[i - 2].op == "writetext" then
          list[i - 2] = { op = "writetext", text = NewGame.GEAR_TEXT }
          for j = #list, i, -1 do list[j] = nil end
          list[#list + 1] = { op = "writetext", text = NewGame.PHONE_TEXT }
          list[#list + 1] = { op = "yesorno" }
          list[#list + 1] = { op = "iffalse", script = done[3].script }
          list[#list + 1] = { op = "sjump", script = done[4].script }
          list.gleamingClock = true
          changed = changed + 1
          break
        end
      end
    end
  end
  if changed > 0 and type(texts) == "table" then
    texts[NewGame.GEAR_TEXT] = NewGame.TEXT.pokegear
    texts[NewGame.PHONE_TEXT] = NewGame.TEXT.phone
  end
  return changed
end

return NewGame
