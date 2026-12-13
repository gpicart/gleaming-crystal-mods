-- Gleaming Agenda PR 5 (docs/dev/events-plan.md): the neighbour next door
-- (src/Neighbour.lua).  Pure Lua, no ROM; the real house, the number and
-- the call are the driver's (tests/drivers/neighbour.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Neighbour = require("mods.gleaming_agenda.src.Neighbour")

-- Who: the protagonist the player did not choose.
do
  T.eq(Neighbour.who("male").name, "KRIS", "a boy: Kris next door")
  T.eq(Neighbour.who("male").sprite, "SPRITE_KRIS", "with Kris's sprite")
  T.eq(Neighbour.who("female").name, "CHRIS", "a girl: Chris next door")
  T.eq(Neighbour.who("female").sprite, "SPRITE_CHRIS", "with Chris's sprite")
  T.eq(Neighbour.who(nil).name, "KRIS", "no gender: the boy's game")
end

-- The line follows the badges.
do
  T.eq(Neighbour.tier(0, 0, false), "start", "no badge")
  T.eq(Neighbour.tier(1, 0, false), "start", "one badge")
  T.eq(Neighbour.tier(2, 0, false), "goldenrod", "two badges")
  T.eq(Neighbour.tier(4, 0, false), "ecruteak", "four")
  T.eq(Neighbour.tier(6, 0, false), "rage", "six")
  T.eq(Neighbour.tier(8, 0, false), "league", "eight")
  T.eq(Neighbour.tier(8, 0, true), "champion", "the Champion")
  T.eq(Neighbour.tier(8, 3, true), "champion", "the Champion with a few of Kanto's")
  T.eq(Neighbour.tier(8, 8, true), "silver", "all sixteen")
  for _, name in ipairs(Neighbour.TIERS) do
    T.check(type(Neighbour.TEXT[name]) == "string", "a line for " .. name)
  end
end

-- The phone contact.
do
  local c = Neighbour.contact("female")
  T.eq(c.index, Neighbour.PHONE_INDEX, "the contact's index")
  T.eq(c.name, "CHRIS", "the contact's name follows the player")
  T.eq(c.calleeKey, Neighbour.KEY .. ":callee", "calling runs the callee script")
  T.eq(c.callerTime, 0, "no calls of its own yet")
  T.eq(c.map, "PLAYERS_NEIGHBORS_HOUSE", "at home")
end

-- The scripts: every jump has a target, every text exists after apply.
do
  local s = Neighbour.scripts(Neighbour.PHONE_INDEX)
  local house, callee = s[Neighbour.KEY], s[Neighbour.KEY .. ":callee"]
  T.check(house and callee, "the house's script and the phone's")
  local jumps, texts = 0, {}
  for key, rows in pairs(s) do
    for _, r in ipairs(rows) do
      if r.script then
        jumps = jumps + 1
        T.check(s[r.script] ~= nil, key .. " jumps to " .. r.script)
      end
      if r.text then texts[r.text] = true end
    end
  end
  T.check(jumps > #Neighbour.TIERS * 2, "a jump for each line")
  local asked = false
  for _, r in ipairs(s[Neighbour.KEY .. ":intro"]) do
    if r.op == "askforphonenumber" then asked = r.args[1] == Neighbour.PHONE_INDEX end
  end
  T.check(asked, "the introduction asks for the number")

  local data = { gen2Maps = { PLAYERS_NEIGHBORS_HOUSE = { objects = {
    { sprite = "SPRITE_COOLTRAINER_F", x = 2, y = 3 }, { sprite = "SPRITE_POKEFAN_F", x = 5, y = 3 } } } } }
  T.check(Neighbour.apply(data, "male"), "apply puts the neighbour in")
  for key in pairs(texts) do T.check(data.gen2Text[key] ~= nil, "the text " .. key) end
  T.check(data.gen2Text[Neighbour.KEY .. ":registered"]:find("KRIS", 1, true) ~= nil, "the name in the lines")
  local objects = data.gen2Maps.PLAYERS_NEIGHBORS_HOUSE.objects
  T.eq(#objects, 3, "one object more")
  local o = objects[3]
  T.check(o.x == Neighbour.X and o.y == Neighbour.Y and o.scriptKey == Neighbour.KEY, "by the stools, with the script")
  T.eq(o.sprite, "SPRITE_KRIS", "Kris's sprite")
  Neighbour.apply(data, "female")
  T.eq(#objects, 3, "applied again: still one")
  T.eq(o.sprite, "SPRITE_CHRIS", "the sprite follows the player")
  T.check(data.gen2Text[Neighbour.KEY .. ":registered"]:find("CHRIS", 1, true) ~= nil, "and the name")
  T.check(not Neighbour.apply({ gen2Maps = {} }, "male"), "no house: nothing")
end

T.finish("gleaming_agenda neighbour")
