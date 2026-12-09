-- REMATCH (docs/dev/events-plan.md, gleaming_rematch PR 1): talking to a
-- trainer already beaten offers to battle them again.
--
-- With the row ON, a map trainer whose beat flag is set says their usual
-- line (their own after-battle script, run as a call), then asks "Battle
-- again?".  YES fights the same team again (the struct's own class and
-- member, `loadtemptrainer`); with Gleaming Scaling installed the team is
-- raised by that mod's rule for an ordinary trainer, whatever its LEVEL
-- SCALING row says.  The money is paid as for any trainer battle, every
-- time: no limit and nothing stored.  NO ends the talk: the line is already
-- said.  An after-battle script that fights by itself (the phone's
-- rematches: JOEY2 off JOEY1's object) is not followed by the question.
--
-- Not offered: the bosses (the leaders, the Elite Four, the Champion, Red,
-- the rival, Team Rocket's executives), whose battles are the story's, and
-- the facilities' maps.  Their talk is Crystal's, untouched.
local Rematch = {}

Rematch.ID = "gleaming_rematch"
Rematch.TEXT_ASK = "gleaming_rematch:ask"
Rematch.ASK = "Battle again?"
-- The two rows around the battle: Gleaming Scaling's request reads the
-- first, the second puts it back.
Rematch.BEGIN = "gleaming_rematch:begin"
Rematch.DONE = "gleaming_rematch:done"

-- Other authors' mods that already offer a rematch: with one installed the
-- REMATCH row reads "OFF: OTHER MOD" and does nothing, so two mods never
-- answer the same talk.
Rematch.OTHERS = { "trainer_rematch" }

-- Crystal's trainer classes (constants/trainer_constants.asm) whose battles
-- are the story's.
Rematch.SKIP_CLASSES = {
  FALKNER = true, BUGSY = true, WHITNEY = true, MORTY = true,
  CHUCK = true, JASMINE = true, PRYCE = true, CLAIR = true,
  WILL = true, KOGA = true, BRUNO = true, KAREN = true, CHAMPION = true,
  BROCK = true, MISTY = true, LT_SURGE = true, ERIKA = true,
  JANINE = true, SABRINA = true, BLAINE = true, BLUE = true,
  RED = true, RIVAL1 = true, RIVAL2 = true,
  EXECUTIVEM = true, EXECUTIVEF = true,
}

-- The facilities: their battles are their own.
Rematch.SKIP_MAPS = {
  BATTLE_TOWER_1F = true, BATTLE_TOWER_BATTLE_ROOM = true, BATTLE_TOWER_HALLWAY = true,
  BATTLE_TOWER_ELEVATOR = true, BATTLE_TOWER_OUTSIDE = true,
  TRAINER_HOUSE_1F = true, TRAINER_HOUSE_B1F = true,
  WILLS_ROOM = true, KOGAS_ROOM = true, BRUNOS_ROOM = true, KARENS_ROOM = true, LANCES_ROOM = true,
}

-- Whether REMATCH covers a trainer: `classId` the class's name (JOEY's is
-- YOUNGSTER), `mapId` the map it stands on.  Second value: why not.
function Rematch.covers(classId, mapId)
  if classId == nil then return false, "unknown class" end
  if Rematch.SKIP_CLASSES[tostring(classId)] then return false, "story " .. tostring(classId) end
  if mapId ~= nil and Rematch.SKIP_MAPS[tostring(mapId)] then return false, "facility " .. tostring(mapId) end
  return true
end

-- The name of the class numbered `index` in the roster `trainers`
-- (the game's data.trainers), or nil.
function Rematch.className(trainers, index)
  local classes = type(trainers) == "table" and trainers.classes
  if type(classes) ~= "table" or index == nil then return nil end
  for id, c in pairs(classes) do
    if type(c) == "table" and c.index == index then return id end
  end
  return nil
end

-- The script a talk to a covered, beaten trainer runs instead of Crystal's
-- TalkToTrainerScript.  `after` is the struct's after-battle script key
-- (nil: none).  The battle is the struct's own (`loadtemptrainer`); a
-- whiteout unwinds the list where it happens.
function Rematch.script(after)
  local rows = { { op = "faceplayer" } }
  if after ~= nil then rows[#rows + 1] = { op = "scall", script = after } end
  local tail = {
    -- Their own script fought (a phone rematch): no question after it.
    { op = "checkjustbattled" },
    { op = "iftrue", script = { { op = "end" } } },
    { op = "opentext" },
    { op = "writetext", text = Rematch.TEXT_ASK },
    { op = "yesorno" },
    { op = "closetext" },
    { op = "iffalse", script = { { op = "end" } } },
    { op = "loadtemptrainer" },
    { op = "modcommand", verb = Rematch.BEGIN },
    { op = "startbattle" },
    { op = "modcommand", verb = Rematch.DONE },
    { op = "reloadmapafterbattle" },
    { op = "end" },
  }
  for _, row in ipairs(tail) do rows[#rows + 1] = row end
  return rows
end

return Rematch
