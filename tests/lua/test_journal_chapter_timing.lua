-- Completion times: objectives finished before the Journal first saw them have
-- no known time and are stored as false, never as the tick of the update.
package.path="./?.lua;./?/init.lua;"..package.path

local function check(value,message)
 if not value then error(message,2) end
end

local ctx=require("tests.lua.journal_window").setup()
local journal,force=ctx.journal,ctx.force
local timing=require("scripts.journal.chapter_timing")

check(timing.mark(force,"milestones","old",100,true)==true
 and timing.get(force,"milestones","old")==false,
 "A historical completion must be stored as false")
check(timing.mark(force,"milestones","old",200,false)==false
 and timing.get(force,"milestones","old")==false,
 "A later pass must not give a historical completion a time")
check(timing.mark(force,"milestones","new",300,false)==true
 and timing.mark(force,"milestones","new",400,true)==false
 and timing.get(force,"milestones","new")==300,
 "A historical pass must keep a recorded time")

local kinds={"milestones","phases","chapters"}
-- Every record of the force must hold the same value, and there must be some.
local function expect_all(value,message)
 local saved=storage.razi_chapter_completion_times[force.index]
 for _,kind in ipairs(kinds) do
  check(next(saved[kind])~=nil,message..": no "..kind)
  for id,tick in pairs(saved[kind]) do
   check(tick==value,message..": "..kind.." "..id.." is "..tostring(tick))
  end
 end
end

storage={}
game.tick=5000
journal.initialize_chapter_completions()
expect_all(false,"An update of an old save must not invent times")

storage={}
game.tick=0
journal.initialize_chapter_completions()
expect_all(0,"A new game must record its start")

storage={}
game.tick=700
journal.record_chapter_completions(force,false)
game.tick=5000
journal.initialize_chapter_completions()
expect_all(700,"An update must keep the recorded times")

print("Journal chapter timing: historical, new and kept records")
