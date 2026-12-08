-- UNLIMITED TMS: a TM stays in the bag after it teaches its move, as HMs
-- always do in Crystal.
--
-- Crystal takes a TM from the bag in one place only: the PACK's TM/HM pocket,
-- after a Pokemon learned the move (engine/items/tmhm.asm, the port's
-- PackMenu:openTeachParty calling Game2:consumeItem).  No other item that
-- Game2:consumeItem takes is a TM, and selling or tossing one goes through the
-- bag's own count, so skipping a TM there keeps it and nothing else.
local UnlimitedTms = {}

-- The other author's mod that does this (bastinjul's Infinite TMs).  With it
-- installed the row stays OFF.
UnlimitedTms.OTHERS = { "infinite_tms" }

-- A TM's item id: Crystal's TM_*, and the ones a mod adds the same way
-- (Gleaming Moveset's TM_<MOVE>).
function UnlimitedTms.isTm(itemId)
  return type(itemId) == "string" and itemId:sub(1, 3) == "TM_"
end

return UnlimitedTms
