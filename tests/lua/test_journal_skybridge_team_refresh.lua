-- A successful Skybridge action refreshes every connected teammate's open project index.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end

local first_force={index=1}
local other_force={index=2}
local first={valid=true,index=1,force=first_force,gui={screen={journal={valid=true}}}}
local teammate={valid=true,index=2,force=first_force,gui={screen={journal={valid=true}}}}
local closed={valid=true,index=3,force=first_force,gui={screen={journal={valid=true}}}}
local other_team={valid=true,index=4,force=other_force,gui={screen={journal={valid=true}}}}
local players={first,teammate,closed,other_team}
local preferences={
	[1]={view="projects",project="skybridge"},
	[2]={view="projects",project="ark"},
	[3]={view="quests"},
	[4]={view="projects",project="skybridge"}
}
local draws={}
local signs,deliveries=0,0

package.loaded["scripts.journal.api"]={}
package.loaded["scripts.journal.data"]={quests={},chapters={},by_id={}}
package.loaded["lib.story"]={visible=function() return false end}
package.loaded["scripts.compatibility.nexus-bosses.trials"]={order={}}
package.loaded["scripts.convergence.convergence"]={stages={}}
package.loaded["scripts.journal.projects"]={}
package.loaded["scripts.journal.systems"]={}
package.loaded["scripts.projects.great_projects"]={
	sign=function() signs=signs+1;return true end,
	deliver=function() deliveries=deliveries+1;return true end
}
package.loaded["scripts.journal.search_names"]={names=function() return {} end}
package.loaded["scripts.journal.widgets"]={FRAME="journal",L=function(key) return key end}
package.loaded["scripts.journal.preferences"]=function(index)
	return preferences[index]
end
package.loaded["scripts.journal.quest_state"]={matches_query=function() return false end}
package.loaded["scripts.journal.tracker"]=function() end
package.loaded["scripts.journal.archive_view"]={}
package.loaded["scripts.journal.window"]={
	draw=function(player) draws[player.index]=(draws[player.index] or 0)+1 end,
	open=function() end,close=function() end
}
package.loaded["scripts.journal.reader_update"]=function() end
package.loaded["scripts.cargo.gui"]={owns=function() return false end}
rawset(_G,"game",{
	connected_players=players,
	get_player=function(index) return players[index] end
})

local journal=require("scripts.journal.api")
require("scripts.journal.gui_events")
local function click(action)
	journal.gui_click({player_index=1,element={valid=true,tags={
		razi_journal_action=action,a="nauvis",b="fulgora"
	}}})
end
local function check_project_refresh(expected_action,count)
	for index in pairs(draws) do draws[index]=nil end
	click(expected_action)
	check(draws[1]==1 and draws[2]==1 and not draws[3] and not draws[4],
		"A successful Skybridge action must redraw only same-team open project journals")
	check(count(),"The Skybridge action handler did not perform its action")
end

check_project_refresh("skybridge-sign",function() return signs==1 end)
check_project_refresh("skybridge-sign",function() return signs==2 end)
check_project_refresh("skybridge-deliver",function() return deliveries==1 end)
print("Skybridge actions refresh same-team project journals")
