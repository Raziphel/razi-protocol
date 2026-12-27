-- The arrival event must reach the Deep Space record for a hub passenger, without waiting for the 300-tick poll.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end
local refreshed=0
package.preload["scripts.journal.journal"]=function() return {refresh_open=function() refreshed=refreshed+1 end} end
local quiet=function() return {observe=function() return false end,flush_pending=function() return false end} end
package.preload["scripts.projects.platform_projects"]=quiet
package.preload["scripts.projects.great_projects"]=quiet
rawset(_G,"storage",{})
rawset(_G,"defines",{controllers={remote=9},inventory={hub_main=1},events={
  on_space_platform_built_entity=1,on_space_platform_built_tile=2,on_space_platform_changed_state=3,
  on_player_changed_surface=4,on_player_controller_changed=5}})
rawset(_G,"prototypes",{space_location={["solar-system-edge"]={},nexus={}},
  space_connection={edge_nexus={from="solar-system-edge",to="nexus"}}})
local force={index=1}
local platform={valid=true,name="Ark",force=force,hub={valid=true},completed_trips=1,space_location={name="nexus"}}
local passenger={valid=true,name="Passenger",force=force,controller_type=9,get_main_inventory=function() return nil end,
  hub={valid=true,surface={platform=platform},get_inventory=function() return {valid=true} end}}
local other_force={index=2}
local other_platform={valid=true,name="Other Ark",force=other_force,hub={valid=true},completed_trips=1,
  space_location={name="solar-system-edge"}}
local other={valid=true,name="Other Passenger",force=other_force,controller_type=9,
  hub={valid=true,surface={platform=other_platform},get_inventory=function() return {valid=true} end}}
rawset(_G,"game",{tick=5,forces={force,other_force},connected_players={passenger,other},get_player=function() return passenger end})
local handlers={}
local events={on_nth_tick=function() end}
function events.on_event(_,ids,handler)
  for _,id in ipairs(type(ids)=="table" and ids or {ids}) do handlers[id]=handler end
end
require("scripts.events.platforms").register(events)
local arrival=handlers[defines.events.on_space_platform_changed_state]
check(arrival~=nil,"The arrival event must have a handler")
arrival{platform=platform}
local visits=storage.razi_deep_space_visits
check(visits and visits[1] and visits[1].nexus and visits[1].nexus.by=="Passenger",
  "The arrival event must record the visit of a hub passenger")
check(storage.razi_deep_space_visits[2]==nil,
  "An arrival on one platform must not record a connected passenger on another")
check(refreshed==1,"A new visit must redraw the open journal once")
arrival{platform=platform}
check(refreshed==1,"A repeated arrival must not redraw the journal")
print("Platform visit events passed")
