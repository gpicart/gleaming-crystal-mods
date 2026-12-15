-- Gleaming Rivals PR 1 (docs/dev/rivals-plan.md): Kris at home
-- (src/Kris.lua).  Pure Lua, no ROM; the real house, the number and
-- the call are the driver's (tests/drivers/kris.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Kris = require("mods.gleaming_rivals.src.Kris")

-- Who: the protagonist the player did not choose.
do
  T.eq(Kris.who("male").name, "KRIS", "a boy: Kris next door")
  T.eq(Kris.who("male").sprite, "SPRITE_KRIS", "with Kris's sprite")
  T.eq(Kris.who("female").name, "CHRIS", "a girl: Chris next door")
  T.eq(Kris.who("female").sprite, "SPRITE_CHRIS", "with Chris's sprite")
  T.eq(Kris.who(nil).name, "KRIS", "no gender: the boy's game")
end

-- The line follows the badges.
do
  T.eq(Kris.tier(0, 0, false), "start", "no badge")
  T.eq(Kris.tier(1, 0, false), "start", "one badge")
  T.eq(Kris.tier(2, 0, false), "goldenrod", "two badges")
  T.eq(Kris.tier(4, 0, false), "ecruteak", "four")
  T.eq(Kris.tier(6, 0, false), "rage", "six")
  T.eq(Kris.tier(8, 0, false), "league", "eight")
  T.eq(Kris.tier(8, 0, true), "champion", "the Champion")
  T.eq(Kris.tier(8, 3, true), "champion", "the Champion with a few of Kanto's")
  T.eq(Kris.tier(8, 8, true), "silver", "all sixteen")
  for _, name in ipairs(Kris.TIERS) do
    T.check(type(Kris.TEXT[name]) == "string", "a line for " .. name)
  end
end

-- The phone contact.
do
  local c = Kris.contact("female")
  T.eq(c.index, Kris.PHONE_INDEX, "the contact's index")
  T.eq(c.name, "CHRIS", "the contact's name follows the player")
  T.eq(c.calleeKey, Kris.KEY .. ":callee", "calling runs the callee script")
  T.eq(c.callerTime, 0, "no calls of its own yet")
  T.eq(c.map, "PLAYERS_NEIGHBORS_HOUSE", "at home")
  T.eq(c.sprite, "SPRITE_CHRIS", "the Pokégear shows the sprite Kris walks with")
  T.eq(Kris.contact("male").sprite, "SPRITE_KRIS", "and it follows the player too")
  T.eq(c.trainerClass, "CHRIS", "the card's battle pic: the class Kris battles as")
end

-- The scripts: every jump has a target, every text exists after apply.
do
  local s = Kris.scripts(Kris.PHONE_INDEX)
  local house, callee = s[Kris.KEY], s[Kris.KEY .. ":callee"]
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
  T.check(jumps > #Kris.TIERS * 2, "a jump for each line")
  local asked = false
  for _, r in ipairs(s[Kris.KEY .. ":intro"]) do
    if r.op == "askforphonenumber" then asked = r.args[1] == Kris.PHONE_INDEX end
  end
  T.check(asked, "the introduction asks for the number")

  local data = { gen2Maps = { PLAYERS_NEIGHBORS_HOUSE = { objects = {
    { sprite = "SPRITE_COOLTRAINER_F", x = 2, y = 3 }, { sprite = "SPRITE_POKEFAN_F", x = 5, y = 3 } } } } }
  T.check(Kris.apply(data, "male"), "apply puts the neighbour in")
  for key in pairs(texts) do T.check(data.gen2Text[key] ~= nil, "the text " .. key) end
  T.check(data.gen2Text[Kris.KEY .. ":registered"]:find("KRIS", 1, true) ~= nil, "the name in the lines")
  local objects = data.gen2Maps.PLAYERS_NEIGHBORS_HOUSE.objects
  T.eq(#objects, 3, "one object more")
  local o = objects[3]
  T.check(o.x == Kris.X and o.y == Kris.Y and o.scriptKey == Kris.KEY, "by the stools, with the script")
  T.eq(o.sprite, "SPRITE_KRIS", "Kris's sprite")
  Kris.apply(data, "female")
  T.eq(#objects, 3, "applied again: still one")
  T.eq(o.sprite, "SPRITE_CHRIS", "the sprite follows the player")
  T.check(data.gen2Text[Kris.KEY .. ":registered"]:find("CHRIS", 1, true) ~= nil, "and the name")
  T.check(not Kris.apply({ gen2Maps = {} }, "male"), "no house: nothing")
end

T.finish("gleaming_rivals kris")
