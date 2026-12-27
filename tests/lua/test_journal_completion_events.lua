-- Journal completion events record force progress immediately and redraw only
-- the affected force. Run through RaziLib's real event registry.
package.path="./?.lua;./?/init.lua;"..package.path

local function check(value,message)
 if not value then error(message,2) end
end

-- The tracker itself is not under test: count its redraws per player instead.
local tracker_redraws={}
package.preload["scripts.journal.tracker"]=function(...)
 assert(loadfile("scripts/journal/tracker.lua"))(...)
 return function(p) tracker_redraws[p.index]=(tracker_redraws[p.index] or 0)+1 end
end

local W=require("tests.lua.journal_window")
local ctx=W.setup()
local journal=ctx.journal
local force,player=ctx.force,ctx.player
local convergence_defs=require("prototypes.technology.endgame.convergence")
local timing=require("scripts.journal.chapter_timing")
local convergence=require("scripts.convergence.convergence")
local defeated={[force.name]={}}

rawset(_G,"defines",{controllers={remote=9},events={
 on_runtime_mod_setting_changed=1,on_gui_click=2,on_gui_text_changed=3,
 on_string_translated=4,on_gui_selection_state_changed=5,on_gui_elem_changed=6,
 on_gui_closed=7,on_player_display_resolution_changed=8,
 on_player_display_scale_changed=9
}})
rawset(_G,"remote",{interfaces={["nexus-bosses"]={get_state=true}},
 call=function(_,method)
  check(method=="get_state","Only the Nexus state should be read")
  return {defeated=defeated}
 end})

-- get_state is force-name keyed, exactly as the source mod's public API.
local function set_defeated(name,ids)
 defeated[name]={}
 for _,id in ipairs(ids) do defeated[name][id]=true end
end

local teammate={valid=true,index=2,force=force,name="Teammate",locale="en",
 request_translations=function() return {} end,
 get_main_inventory=function() return {valid=true,get_item_count=function() return 0 end} end,
 display_resolution={width=1920,height=1080},display_scale=1,
 gui={screen={},left={},top={}},print=function() end}
local other_force={name="other",index=2,technologies={},connected_players={}}
local other={valid=true,index=3,force=other_force,name="Other",locale="en",
 request_translations=function() return {} end,
 get_main_inventory=function() return {valid=true,get_item_count=function() return 0 end} end,
 display_resolution={width=1920,height=1080},display_scale=1,
 gui={screen={},left={},top={}},print=function() end}
local function add_window(p)
 local frame=W.node({}, {type="frame",name=journal.FRAME})
 local clear=frame.clear
 frame.clear_count=0
 frame.clear=function()
  frame.clear_count=frame.clear_count+1
  clear()
 end
 p.gui.screen[journal.FRAME]=frame
 local state=journal.preferences(p.index)
 state.view="projects";state.project="convergence"
 journal.draw(p)
 return frame
end
local root_clear=ctx.root.clear
ctx.root.clear_count=0
ctx.root.clear=function()
 ctx.root.clear_count=ctx.root.clear_count+1
 root_clear()
end
local teammate_frame=add_window(teammate)
local other_frame=add_window(other)
player.print=function() end
force.connected_players={player,teammate}
other_force.connected_players={other}
---@diagnostic disable-next-line: assign-type-mismatch
game.connected_players={player,teammate,other}
game.forces={[force.name]=force,[force.index]=force,
 [other_force.name]=other_force,[other_force.index]=other_force}

local function redraws(frame) return frame.clear_count or 0 end
local function reset_counts()
 for _,frame in ipairs({ctx.root,teammate_frame,other_frame}) do frame.clear_count=0 end
 for index in pairs(tracker_redraws) do tracker_redraws[index]=nil end
end
local function set_project_views()
 for _,p in ipairs({player,teammate,other}) do
  local state=journal.preferences(p.index)
  state.view="projects";state.project="convergence"
 end
end
local function completion(id)
 return timing.get(force,"milestones",id)
end

-- Establish the ordinary pass before the event. It must not see a victory.
set_defeated(force.name,{})
game.tick=100
storage={}
set_project_views()
journal.record_chapter_completions(force,false)
check(completion("nexus-arachnid-queen")==nil,
 "The initial pass must leave an undefeated boss unrecorded")

-- An older nexus-bosses has no such event, and the game rejects an unknown event name.
prototypes.custom_event={}
local old_bosses=require("__razi_lib__/runtime/events").new()
require("scripts.events.journal").register(old_bosses)
local old_handlers={}
old_bosses:install({on_event=function(id,handler) old_handlers[id]=handler end,
 on_nth_tick=function() end})
check(old_handlers["razi-journal-toggle"] and not old_handlers["nexus-bosses-boss-defeated"],
 "Without the boss event the journal registers everything else")
---@diagnostic disable-next-line: missing-fields
prototypes.custom_event={["nexus-bosses-boss-defeated"]={}}

local event_handlers,nth={},{}
local events=require("__razi_lib__/runtime/events").new()
-- Register the production modules in the real RaziLib registry, then install
-- the exact handler tables through a Factorio script mock.
require("scripts.events.journal").register(events)
require("scripts.events.convergence").register(events)
events:install({on_event=function(id,handler) event_handlers[id]=handler end,
 on_nth_tick=function(interval,handler) nth[interval]=handler end})

local boss_event=event_handlers["nexus-bosses-boss-defeated"]
check(boss_event,"The boss victory event must be registered")
local record_calls=0
local original_record=journal.record_chapter_completions
journal.record_chapter_completions=function(...)
 record_calls=record_calls+1
 check(select(2,...)==false,
  "Event-triggered completion passes must be nonhistorical")
 return original_record(...)
end

set_defeated(force.name,{"arachnid-queen"})
game.tick=200
reset_counts()
boss_event({force_index=force.index,boss_id="arachnid-queen"})
check(completion("nexus-arachnid-queen")==200,
 "A boss victory must be recorded on the event tick")
check(record_calls==1,"One boss event must run one completion pass")
check(redraws(ctx.root)==1 and redraws(teammate_frame)==1
 and redraws(other_frame)==0,
 "A boss event must redraw the force and leave other forces alone")

game.tick=300
reset_counts()
boss_event({force_index=force.index,boss_id="arachnid-queen"})
check(completion("nexus-arachnid-queen")==200,
 "A repeated victory must preserve its first completion tick")
check(record_calls==2,"A repeated event still performs exactly one completion pass")
check(journal.refresh_completions(force)==false,
 "A completion pass with no new records must report false")
check(redraws(ctx.root)==0 and redraws(teammate_frame)==0
 and redraws(other_frame)==0,"A repeated victory must not redraw")
local ok,err=pcall(boss_event,{force_index=999,boss_id="arachnid-queen"})
check(ok,"An event for a missing force must be ignored: "..tostring(err))

-- The event names its force: a victory of another force is recorded there only.
other_force.technologies=force.technologies
set_defeated(other_force.name,{"watcher"})
game.tick=310
reset_counts()
boss_event({force_index=other_force.index,boss_id="watcher"})
check(timing.get(other_force,"milestones","nexus-watcher")==310
 and completion("nexus-watcher")==nil,
 "A victory must be recorded for the force of the event only")
check(redraws(other_frame)==1 and redraws(ctx.root)==0
 and redraws(teammate_frame)==0,
 "A victory must redraw the windows of the force of the event only")

-- A player who only pinned the tracker has no Journal window to redraw.
teammate.gui.screen[journal.FRAME]=nil
journal.preferences(teammate.index).tracker=true
journal.preferences(other.index).tracker=true
set_defeated(force.name,{"arachnid-queen","colossus"})
game.tick=320
reset_counts()
boss_event({force_index=force.index,boss_id="colossus"})
check(tracker_redraws[teammate.index]==1 and not tracker_redraws[other.index],
 "A victory must redraw the pinned trackers of its force once")
teammate.gui.screen[journal.FRAME]=teammate_frame

-- The research of the circle reward records all three boss clears and chorus.
-- The event of the third boss on the same tick finds nothing new, so only the
-- burst flush redraws.
storage={}
set_project_views()
force.technologies["nexus-chorus"].researched=false
set_defeated(force.name,{})
game.tick=100
journal.record_chapter_completions(force,false)
set_defeated(force.name,{"arachnid-queen","watcher","rogue-spidertron"})
force.technologies["nexus-chorus"].researched=true
game.tick=200
reset_counts()
local chorus=force.technologies["nexus-chorus"]
chorus.force=force
journal.on_research({research=chorus})
boss_event({force_index=force.index,boss_id="rogue-spidertron"})
check(completion("nexus-rogue-spidertron")==200
 and completion("nexus-chorus")==200,
 "The third boss and chorus must be recorded on the research tick")
check(redraws(ctx.root)==0 and redraws(teammate_frame)==0,
 "Research and its following victory event must not redraw before flush")
journal.flush_research_refreshes()
check(redraws(ctx.root)==1 and redraws(teammate_frame)==1,
 "The research burst must redraw each open force window exactly once: "
  ..redraws(ctx.root).."/"..redraws(teammate_frame).." pending="
  ..tostring(storage.razi_journal_pending_forces and storage.razi_journal_pending_forces[force.name]))

-- Native delivery that finishes a stage does a full force refresh. A partial
-- delivery keeps its original local-only redraw.
storage={}
set_project_views()
force.technologies["nexus-chorus"].researched=true
set_defeated(force.name,{})
game.tick=100
journal.record_chapter_completions(force,false)
local original_deliver=convergence.deliver
convergence.deliver=function(p,id)
 local saved=convergence.record(p.force)
 saved.delivered[id]=convergence.stages[1].count
 return "convergence-delivered",convergence.stages[1].count
end
game.tick=200
reset_counts()
journal.gui_click({player_index=player.index,element={valid=true,tags={
 razi_ops_action="convergence-deliver",value="stellar"}}})
check(completion("convergence-stellar")==200,
 "A finished native stage must be recorded on the click tick")
check(redraws(ctx.root)==1 and redraws(teammate_frame)==1,
 "A finished stage must redraw the full force once")

storage={}
set_project_views()
game.tick=100
journal.record_chapter_completions(force,false)
convergence.deliver=function(p)
 convergence.record(p.force).materials={stellar={iron=1}}
 return "convergence-delivered",1
end
game.tick=300
reset_counts()
journal.gui_click({player_index=player.index,element={valid=true,tags={
 razi_ops_action="convergence-deliver",value="stellar"}}})
check(completion("convergence-stellar")==nil,
 "A partial delivery must not finish a stage")
check(redraws(ctx.root)==1 and redraws(teammate_frame)==1,
 "A partial delivery must redraw the open finale windows of the whole force")
convergence.deliver=function() return "convergence-empty",0 end
reset_counts()
journal.gui_click({player_index=player.index,element={valid=true,tags={
  razi_ops_action="convergence-deliver",value="stellar"}}})
check(redraws(ctx.root)==1 and redraws(teammate_frame)==0,
 "A refused delivery must redraw only the clicking player's window")
convergence.deliver=original_deliver

-- A returned force with victory gets the full scan, including the implicit
-- ignition research mission, and avoids the Convergence-only refresh.
storage={}
set_project_views()
force.technologies[convergence_defs.commission].researched=true
force.technologies[convergence_defs.authorization].researched=true
force.technologies[convergence_defs.ignition].researched=false
game.tick=100
journal.record_chapter_completions(force,false)
local original_advance=convergence.advance
local refresh_convergence_calls=0
local original_refresh_convergence=journal.refresh_convergence
journal.refresh_convergence=function() refresh_convergence_calls=refresh_convergence_calls+1 end
convergence.advance=function()
 convergence.record(force).victory=true
 return {force.index}
end
game.tick=200
reset_counts()
nth[60]({tick=game.tick})
check(completion("convergence-victory")==200
 and completion("convergence-ignition-research")==200,
 "A Convergence victory must record victory and implicit ignition research")
check(refresh_convergence_calls==0,
 "A victory must use the full completion refresh instead of the Convergence-only refresh")
check(redraws(ctx.root)==1 and redraws(teammate_frame)==1,
 "A Convergence victory must redraw the force once")
convergence.advance=original_advance
journal.refresh_convergence=original_refresh_convergence

-- A changed transmission without a victory keeps the lightweight refresh.
local force_other={name="transmitting",index=4,technologies=force.technologies,
 connected_players={}}
game.forces[force_other.index]=force_other
game.tick=100
journal.record_chapter_completions(force_other,false)
local original_refresh=journal.refresh_convergence
local refreshed=nil
journal.refresh_convergence=function(f) refreshed=f end
convergence.advance=function() return {force_other.index} end
game.tick=240
local before_milestones=storage.razi_chapter_completion_times[force_other.index].milestones
local milestone_snapshot={}
local milestone_count=0
for id,tick in pairs(before_milestones) do
 milestone_snapshot[id]=tick
 milestone_count=milestone_count+1
end
nth[60]({tick=240})
check(refreshed==force_other,
 "A transmission beat without completion must refresh Convergence")
local after_milestones=storage.razi_chapter_completion_times[force_other.index].milestones
local after_count=0
for id,tick in pairs(after_milestones) do
 check(milestone_snapshot[id]==tick,
  "A transmission beat without victory must not change milestone times")
 after_count=after_count+1
end
check(after_count==milestone_count,
 "A transmission beat without victory must not add or remove milestones")
check(timing.get(force_other,"milestones","convergence-victory")==nil,
 "A transmission beat without victory must not record Convergence victory")
convergence.advance=original_advance
journal.refresh_convergence=original_refresh

-- The old expensive reconciliation must be absent from the 600-tick handler.
record_calls=0
nth[600]({tick=600})
check(record_calls==0,"The 600-tick handler must not scan chapter completions")
check(event_handlers["nexus-bosses-boss-defeated"],
 "The boss event registration remains active")

print("Journal completion events: boss, delivery, transmission, and timer")
