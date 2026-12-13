-- Gleaming Rivals PR 3 (docs/dev/rivals-plan.md): Kris in Elm's lab
-- (src/Lab.lua).  Pure Lua, no ROM: a stand-in lab shaped like Crystal's;
-- the real scene is the driver's (tests/drivers/lab.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Lab = require("mods.gleaming_rivals.src.Lab")

-- A lab like Crystal's: Elm, the aide, three balls, the officer; the
-- intro, the ball scripts' end and the aide's two coord scripts.
local function lab()
  local scripts = {
    intro0 = { { op = "sdefer", script = "intro" }, { op = "end" } },
    intro = { { op = "writetext", text = "t" }, { op = "waitbutton" }, { op = "setscene", scene = 1 },
      { op = "closetext" }, { op = "end" } },
    ball1 = { { op = "disappear", object = 4 }, { op = "sjump", script = "pick" } },
    ball2 = { { op = "sjump", script = "pick" } },
    ball3 = { { op = "sjump", script = "pick" } },
    pick = { { op = "addcellnum", phone = 4 }, { op = "setevent", event = 26 },
      { op = "setscene", scene = 5 }, { op = "end" } },
    aide4 = { { op = "scall", script = "potion" }, { op = "applymovement", object = 3 }, { op = "end" } },
    aide5 = { { op = "scall", script = "potion" }, { op = "applymovement", object = 3 }, { op = "end" } },
    potion = { { op = "verbosegiveitem", item = 18 }, { op = "setscene", scene = 2 }, { op = "end" } },
    elm = { { op = "faceplayer" }, { op = "end" } },
  }
  local function ball(x, key) return { sprite = "SPRITE_POKE_BALL", x = x, y = 3, scriptKey = key, index = x - 3 } end
  local def = {
    objects = {
      { sprite = "SPRITE_ELM", x = 5, y = 2, scriptKey = "elm", index = 1 },
      { sprite = "SPRITE_SCIENTIST", x = 2, y = 9, index = 2 },
      ball(6, "ball1"), ball(7, "ball2"), ball(8, "ball3"),
      { sprite = "SPRITE_OFFICER", x = 5, y = 3, index = 6 },
    },
    sceneScripts = { [0] = { scriptKey = "intro0" } },
    coordEvents = {
      { sceneId = 5, x = 4, y = 8, scriptKey = "aide4" },
      { sceneId = 5, x = 5, y = 8, scriptKey = "aide5" },
    },
  }
  return { gen2Maps = { ELMS_LAB = def }, gen2Scripts = scripts, gen2Text = {} }
end

-- Finding Crystal's scripts by what they do.
do
  local data = lab()
  local found = Lab.find(data)
  T.check(found ~= nil, "the lab is found")
  T.eq(found.intro, "intro", "the intro: the one that ends on choose (scene 1)")
  T.eq(found.pick, "pick", "the ball scripts' end: Elm's number, scene 5")
  T.eq(found.aide[4], "aide4", "the aide at x 4")
  T.eq(found.aide[5], "aide5", "the aide at x 5")
  T.eq(found.balls[1], 4, "Cyndaquil's ball is object 4")
  T.eq(found.balls[3], 6, "Chikorita's object 6")
  local other = lab()
  other.gen2Maps.ELMS_LAB.coordEvents = {}
  T.eq(Lab.find(other), nil, "no aide: no scene")
  T.eq(Lab.find({}), nil, "no lab: nothing")
end

-- Apply: the object, the calls, the texts; twice is once.
do
  local data = lab()
  local who = { name = "KRIS", sprite = "SPRITE_KRIS" }
  local kris = Lab.apply(data, who, { music = 9, phone = 38, heal = 77, state = { met = true } })
  T.eq(kris, 8, "Kris is object 8 (the seventh)")
  local o = data.gen2Maps.ELMS_LAB.objects[7]
  T.eq(o.sprite, "SPRITE_KRIS", "with Kris's sprite")
  T.eq(o.eventFlag, Lab.FLAG_HIDDEN, "hidden by the mod's flag")
  T.eq(o.x * 10 + o.y, Lab.TABLE.x * 10 + Lab.TABLE.y, "walked in, no starter yet: at the table")
  T.check(Lab.has(data.gen2Scripts.intro, { op = "scall", script = Lab.k("enter") }) == 5,
    "the walk-in after Elm's choose, before the end")
  T.check(Lab.has(data.gen2Scripts.pick, { op = "scall", script = Lab.k("pick") }) == 3,
    "the take before setscene 5")
  T.check(Lab.has(data.gen2Scripts.aide4, { op = "scall", script = Lab.k("battle:4") }) ~= nil,
    "battle after the aide (x 4)")
  T.check(Lab.has(data.gen2Scripts.aide5, { op = "scall", script = Lab.k("battle:5") }) ~= nil, "and x 5")
  Lab.apply(data, who, { music = 9, phone = 38, heal = 77, state = { met = true, got = true } })
  local calls = 0
  for _, op in ipairs(data.gen2Scripts.intro) do if op.op == "scall" then calls = calls + 1 end end
  T.eq(calls, 1, "applied again: one call")
  T.eq(#data.gen2Maps.ELMS_LAB.objects, 7, "and one object")
  T.eq(o.x * 10 + o.y, Lab.WAIT.x * 10 + Lab.WAIT.y, "with a starter: by the door")

  local s = data.gen2Scripts
  T.check(Lab.has(s[Lab.k("enter")], { op = "appear", object = 8 }) ~= nil, "Kris appears")
  T.check(Lab.has(s[Lab.k("enter")], { op = "playmusic", id = 9 }) ~= nil, "to Kris's song")
  T.check(Lab.has(s[Lab.k("take:CHIKORITA")], { op = "disappear", object = 6 }) ~= nil,
    "taking Chikorita takes its ball")
  T.check(Lab.has(s[Lab.k("after:4")], { op = "addcellnum", phone = 38 }) ~= nil, "the number")
  T.check(Lab.has(s[Lab.k("after:4")], { op = "verbosegiveitem", item = Lab.POTION }) ~= nil, "a Potion")
  T.check(Lab.has(s[Lab.k("after:5")], { op = "setevent", event = Lab.FLAG_DONE }) ~= nil, "done")
  T.check(Lab.has(s[Lab.k("heal")], { op = "special", id = 77 }) ~= nil, "a loss heals")
  T.check(Lab.has(s[Lab.k("battle:4")], { op = "loadvar" }) ~= nil, "the battle can be lost")
  T.check(s.movements[Lab.k("in")] ~= nil, "the walk in is a movement")
  T.eq(#s.movements[Lab.k("in")], Lab.DOOR.y - Lab.TABLE.y + 1, "steps up and the end")
  T.eq(s.movements[Lab.k("up:4")][2], 0x0c + Lab.DIR.left, "to the player at x 4: up, then left")
  T.eq(#s.movements[Lab.k("up:5")], 3, "at x 5: up and turn")

  local text = data.gen2Text
  T.check(text[Lab.k("take:TOTODILE")]:find("take TOTODILE", 1, true) ~= nil, "texts name the starter")
  T.check(text[Lab.k("nick:CYNDAQUIL")]:find("EMBER", 1, true) ~= nil, "and its nickname")
  T.check(text[Lab.k("hello")]:find("I'm KRIS!", 1, true) ~= nil, "and Kris")
  -- Every line fits Crystal's box: 18 characters, {PLAYER} up to 7.
  local long = {}
  for key, body in pairs(text) do
    for line in (body .. "\n"):gmatch("(.-)[\n\v\f]") do
      local width = #(line:gsub("{PLAYER}", "ABCDEFG"):gsub("\195\169", "e"))
      if width > 18 then long[#long + 1] = key .. ": " .. line end
    end
  end
  T.eq(#long, 0, "every line fits (" .. table.concat(long, "; ") .. ")")
end

-- Where Kris stands; which ball.
do
  T.eq(Lab.place({}), Lab.WAIT, "before: anywhere (hidden)")
  T.eq(Lab.place({ met = true }), Lab.TABLE, "walked in: the table")
  T.eq(Lab.place({ met = true, got = true }), Lab.WAIT, "took a ball: the door")
  T.eq(Lab.ballFor("CHIKORITA"), 3, "Chikorita's ball is the third")
  T.eq(Lab.ballFor("TOTODILE"), 2, "Totodile's the second")
  T.eq(Lab.ballFor(nil), 0, "none: 0 (no branch taken)")
end

T.finish("gleaming_rivals lab")
