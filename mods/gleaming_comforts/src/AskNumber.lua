-- ASK NUMBER: the trainers with a phone number ask for yours as soon as you
-- beat them, not the next time you talk to them.
--
-- Crystal's 28 phone trainers (Joey, Wade, Liz, Jack, Beverly...) share one
-- after-battle script shape (maps/Route30.asm TrainerYoungsterJoey):
--
--     loadvar VAR_CALLERID, PHONE_YOUNGSTER_JOEY   ; Crystal only
--     endifjustbattled
--     opentext
--     checkflag ENGINE_JOEY_READY_FOR_REMATCH ... checkcellnum PHONE_... ...
--
-- The trainer engine runs that script right after the battle
-- (scripttalkafter), and `endifjustbattled` ends it there, so the number is
-- only asked on the next talk.  Gold and Silver have the same script without
-- the loadvar.  With the row on, the `endifjustbattled` of a script that
-- holds a `checkcellnum` is skipped: the talk goes on into the question.
-- A "no" leaves Crystal's own .AskAgain for the next talk; a rematch
-- (talking again with the rematch flag up) runs its own battle and ends
-- there, so nothing else changes.  The only scripts in Crystal with both
-- commands are those 28 (Bill's and Buena's `checkcellnum` scripts have no
-- battle).
local AskNumber = {}

-- Whether the script `list` asks for a phone number (holds a checkcellnum).
function AskNumber.asksNumber(list)
  if type(list) ~= "table" then return false end
  for _, row in ipairs(list) do
    if type(row) == "table" and row.op == "checkcellnum" then return true end
  end
  return false
end

-- Whether the command `op`, run from `list`, is skipped with the row `on`.
function AskNumber.skips(on, op, list)
  return on == true and op == "endifjustbattled" and AskNumber.asksNumber(list)
end

-- Wraps the public script.command hook; `on()` answers the row's value.
function AskNumber.install(hooks, on)
  hooks:wrap("script.command", function(nextFn, ctx, op, args, cmd)
    local vm = ctx and ctx.vm
    if vm and vm.justBattled and AskNumber.skips(on(), op, vm.cmdList) then
      return nil
    end
    return nextFn(ctx, op, args, cmd)
  end)
end

return AskNumber
