-- The daily gift: a MYSTERY GIFT row in the player's own PC (after MAIL
-- BOX), from the start of the game.  Once a day it gives one gift, drawn
-- from the day and the trainer ID like every daily event:
--
--   * one day in ten, a RARE CANDY;
--   * four days in ten, a decoration the player does not own yet (Crystal's
--     dolls, posters, carpets, plants, consoles and beds: what Crystal's own
--     Mystery Gift gave); once they own them all, an item instead;
--   * else an item: a berry or an ETHER.
--
-- A decoration goes home (its flag, as Mom's purchases do); an item to the
-- bag, or to the PC when its pocket is full.  A second visit the same day:
-- "No new gift today."
local Today = require((...):gsub("Gift$", "Today"))

local Gift = {}

Gift.SALT = "gift"
Gift.ENTRY = { id = "gleaming_daily_gift", label = "MYSTERY GIFT" }
Gift.BERRIES = { "BERRY", "GOLD_BERRY", "MINT_BERRY", "PRZCUREBERRY", "ICE_BERRY", "BURNT_BERRY",
  "PSNCUREBERRY", "BITTER_BERRY", "MIRACLEBERRY", "MYSTERYBERRY" }

-- 18 glyphs a line; %s = a name.
Gift.TEXT = {
  arrived = "A gift has\narrived!",
  item = "%s received\n%s!",
  toPc = "The PACK is full,\nso %s\nwent to the PC.",
  deco = "%s\nwas sent home!",
  none = "No new gift today.\nSee you tomorrow!",
}

-- The day's gift: { kind = "item", item } or { kind = "deco", deco }.
-- `unowned` is the list of decoration ids not owned yet, in order.
function Gift.draw(day, tid, unowned)
  local roll = Today.roll(10, day, tid, Gift.SALT, "kind")
  if roll == 0 then return { kind = "item", item = "RARE_CANDY" } end
  if roll <= 4 and unowned and #unowned > 0 then
    return { kind = "deco", deco = unowned[Today.roll(#unowned, day, tid, Gift.SALT, "deco") + 1] }
  end
  if Today.roll(2, day, tid, Gift.SALT, "ether") == 0 then return { kind = "item", item = "ETHER" } end
  return { kind = "item", item = Gift.BERRIES[Today.roll(#Gift.BERRIES, day, tid, Gift.SALT, "berry") + 1] }
end

-- The PC's rows with MYSTERY GIFT after MAIL BOX (at the end without one);
-- only the player's own PC (the item PC with DECORATION), others as given.
function Gift.rows(entries)
  local ids = {}
  for _, e in ipairs(entries or {}) do ids[e.id] = true end
  if not (ids.decoration and ids.toss) or ids[Gift.ENTRY.id] then return entries end
  local out, placed = {}, false
  for _, e in ipairs(entries or {}) do
    out[#out + 1] = e
    if e.id == "mailbox" then
      out[#out + 1] = Gift.ENTRY
      placed = true
    end
  end
  if not placed then out[#out + 1] = Gift.ENTRY end
  return out
end

-- Lines into pages of two.
function Gift.pages(text)
  local lines = {}
  for line in (text .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
  local pages = {}
  for i = 1, #lines, 2 do pages[#pages + 1] = { lines[i], lines[i + 1] } end
  return pages
end

-- The decorations the gift may give: every one that sets something up,
-- but the two trophies (prizes of their own).  `attrs` = Decorations.ATTRIBUTES,
-- `skip` = set of ids.
function Gift.giftable(attrs, skip)
  local out = {}
  for id = 1, #attrs do
    local a = attrs[id]
    if a and type(a.action) == "string" and a.action:find("^SET_UP") and not (skip and skip[id]) then
      out[#out + 1] = id
    end
  end
  return out
end

return Gift
