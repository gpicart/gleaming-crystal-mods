-- The save's protection: the first debug change of a session copies the
-- slot's file beside itself (<slot>.lua.pre-debug) before anything is
-- written.  The copy is never overwritten, so it stays the save as it was
-- before the first debug change ever made to it; delete it by hand to
-- start again.
--
-- The slot's file is the one the engine's own save writes
-- (src/core/gen2/Save.lua, Save.filenames), on the filesystem the engine
-- keeps the saves on (SaveData.persistenceFs).  Pure but for Backup.slot.
local Backup = {}

Backup.SUFFIX = ".pre-debug"

-- Copies `path` to path .. ".pre-debug" once: answers "copied", "kept" (the
-- copy was already there) or "none" (no file yet: a game never saved).
-- `fs` answers getInfo, read and write, as love.filesystem does.
function Backup.copyOnce(fs, path)
  if not (fs and path) then return "none" end
  local copy = path .. Backup.SUFFIX
  if fs.getInfo(copy) then return "kept" end
  if not fs.getInfo(path) then return "none" end
  local body = fs.read(path)
  if not body then return "none" end
  fs.write(copy, body)
  return "copied"
end

-- The slot's file and its filesystem, as the engine's save resolves them.
function Backup.slot(save)
  local okS, Save = pcall(require, "src.core.gen2.Save")
  local okD, SaveData = pcall(require, "src.core.SaveData")
  if not (okS and Save.filenames and okD and SaveData.persistenceFs) then return nil end
  return Save.filenames(save and save.version), SaveData.persistenceFs()
end

-- Before a debug change: the copy, once a session.  `state` is the
-- session's own table (state.done is set after the first call); `fs` and
-- `path` stand in for the slot in tests.  Answers what copyOnce did, or
-- "done" for every call after the first.
function Backup.touch(state, save, fs, path)
  if state.done then return "done" end
  if not fs then path, fs = Backup.slot(save) end
  local result = Backup.copyOnce(fs, path)
  state.done = true
  return result
end

return Backup
