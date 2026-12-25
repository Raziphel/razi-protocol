-- Joining refreshes translated search names before the in-place reader update.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end

local ctx=require("tests.lua.journal_window").setup()
local journal,defs,player=ctx.journal,ctx.defs,ctx.player
local search_names=require("scripts.journal.search_names")
local p=journal.preferences(player.index)
p.view="quests"
p.chapter="calidus"
local unrelated=defs.quests[#defs.quests].id
if unrelated=="first-signal" then unrelated=defs.quests[#defs.quests-1].id end
p.selected=unrelated
p.chapter_cover=false
p.query="первая связь"
journal.draw(player)
local frame=assert(player.gui.screen[journal.FRAME])
local body=assert(frame["razi_journal_content"])
local navigation=body["razi_journal_navigation_panel"]
check(navigation and navigation.valid,
	"The test needs a complete quest navigator before the join refresh")

local requested=0
local next_id=500
player.connected=true
player.locale="ru"
function player.request_translations(strings)
	requested=requested+1
	local ids={}
	for index=1,#strings do next_id=next_id+1;ids[index]=next_id end
	return ids
end
search_names.reset()
journal.sync=function() end
package.loaded["scripts.commands.safe_cheat"]={on_player_removed=function() end}
package.loaded["scripts.story.welcome"]={
	on_player_joined=function() end,on_player_created=function() end,
	on_cutscene_ended=function() end,on_player_removed=function() end
}
package.loaded["scripts.cargo.orders"]={cleanup=function() end}
package.loaded["scripts.compatibility.Krastorio2.transceiver_window"]={is_needed=function() return false end}
rawset(_G,"defines",{events={
	on_player_removed="removed",on_player_joined_game="joined",
	on_player_created="created",on_cutscene_finished="cutscene-finished",
	on_cutscene_cancelled="cutscene-cancelled",
	on_player_changed_force="changed-force",
	on_cutscene_waypoint_reached="waypoint-reached"
}})
local handlers={}
local events={on_event=function(_,id,handler) handlers[id]=handler end}
require("scripts.events.players").register(events)
handlers.joined({player_index=player.index})
check(requested==1,
	"Joining with an open quest journal must request missing search translations")
check(player.gui.screen[journal.FRAME]["razi_journal_content"]
	["razi_journal_navigation_panel"]==navigation,
	"Joining must retain the existing quest navigator and use the partial refresh")
check(p.selected~="first-signal",
	"The Russian result should wait for its translation response")

local pending={}
for id,quest_id in pairs(storage.razi_journal_search_names[player.index].pending) do
	pending[#pending+1]={id=id,quest=quest_id}
end
local finished
for _,item in ipairs(pending) do
	finished=search_names.on_string_translated({player_index=player.index,
		id=item.id,result=item.quest=="first-signal" and "Первая связь" or ""})
	if finished then journal.search_names_ready(player.index) end
end
check(journal.preferences(player.index).selected=="first-signal",
	"The Russian query must find its quest after the translation response")
print("Journal join refresh requests translated search names")
