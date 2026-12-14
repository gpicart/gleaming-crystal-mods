-- COMPLETION's prize at half the badges (docs/dev/candy-plan.md): when the
-- Badges row reaches 8 of 16, three EXP.CANDY L from Gleaming Exp, paid on
-- the map like an achievement ("COMPLETION!" first, then the candies), once
-- a save.  Only with Gleaming Exp installed; a save already past 8 badges
-- gets it at its next idle moment.
local BadgePrize = {}

BadgePrize.KEY = "badgePrizePaid"
BadgePrize.AT = 8
BadgePrize.CANDY = "EXP_CANDY_L"
BadgePrize.COUNT = 3
-- 18 glyphs a line.
BadgePrize.TEXT = "COMPLETION!\nBadges: %d/%d"

-- Whether the prize is due: Gleaming Exp there, `badges` at AT or more,
-- not paid yet.
function BadgePrize.due(paid, badges, exp)
  return exp ~= nil and not paid and (tonumber(badges) or 0) >= BadgePrize.AT
end

-- The boxes: the heading, then Gleaming Exp's lines for the candies.
function BadgePrize.boxes(badges, total, lines)
  local out = { BadgePrize.TEXT:format(math.min(badges, total), total) }
  for _, line in ipairs(lines or {}) do out[#out + 1] = line end
  return out
end

return BadgePrize
