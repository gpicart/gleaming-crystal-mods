-- Gleaming Rivals PR 6 (docs/dev/rivals-plan.md): the debug tab's texts
-- and rows (src/Debug.lua), on a stand-in for gleaming_debug's API.  The
-- real tab is the driver's (tests/drivers/debug.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Debug = require("mods.gleaming_rivals.src.Debug")
local Meetings = require("mods.gleaming_rivals.src.Meetings")

T.eq(Debug.labText({}), "waiting", "lab: waiting")
T.eq(Debug.labText({ met = true }), "in the lab", "lab: met")
T.eq(Debug.labText({ met = true, done = true }), "done", "lab: done")

local holding, doneSet = { [2] = true, [3] = true }, { [3] = true }
local function holds(n) return holding[n] == true end
local function done(n) return doneSet[n] == true end
local function due(n) return Meetings.due(n, holds, done) end
T.eq(Debug.meetingText(2, holds, done, due), "missed", "2: its moment passed")
T.eq(Debug.meetingText(3, holds, done, due), "done", "3: done")
T.eq(Debug.meetingText(4, holds, done, due), "later", "4: later")
holding[4] = true
T.eq(Debug.meetingText(4, holds, done, due), "due", "4: due")

-- The page, on a stand-in API.
local page, listed, started, again
local api = {
  addPage = function(p) page = p return true end,
  list = function(opts) listed = opts end,
  battle = function() return true end,
}
Debug.register(api, {
  Meetings = Meetings, holds = holds, done = done, due = due,
  who = function() return "CHRIS" end, hasNumber = function() return true end,
  labState = function() return { met = true, done = true } end,
  start = function(n) started = n return true end,
  member = function(n) return { class = 241, member = n } end,
  again = function() again = true end,
})
T.eq(page.id, "gleaming_rivals", "the tab's id")
local rows = page.rows()
local byLabel = {}
for _, r in ipairs(rows) do byLabel[r.label] = r end
T.eq(#rows, 7, "seven rows")
T.eq(byLabel.Kris.value(), "CHRIS", "Kris")
T.eq(byLabel.Number.value(), "held", "the number")
T.eq(byLabel.Lab.value(), "done", "the lab")
T.eq(byLabel["Next meeting"].value(), "4 ECRUTEAK_CITY", "the next meeting")
local said
local ctx = { touch = function() end, say = function(s) said = s end }
byLabel.Meetings.action(ctx)
T.eq(#listed.rows(), 7, "seven meetings listed")
listed.onPick(listed.rows()[5], ctx)
T.eq(started, 6, "A on the fifth row starts meeting 6")
byLabel.Teams.action(ctx)
T.eq(#listed.rows(), 8, "eight teams listed")
byLabel["Meetings again"].action(ctx)
T.check(again and said ~= nil, "meetings again")

T.finish("gleaming_rivals debug")
