-- Journal windows refresh on join and force changes without game state.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end

local player={valid=true,index=7}
local calls={sync=0,window=0,full=0}
package.loaded["scripts.journal.journal"]={
  sync=function(value) check(value==player,"sync received another player")
    calls.sync=calls.sync+1 end,
  refresh_player_window=function(value,full) check(value==player,
    "window refresh received another player") calls.window=calls.window+1
    if full then calls.full=calls.full+1 end end,
  on_removed=function() end
}
package.loaded["scripts.commands.safe_cheat"]={on_player_removed=function() end}
package.loaded["lib.story"]={on_removed=function() end}
package.loaded["scripts.story.welcome"]={
  on_player_joined=function() end,on_player_created=function() end,
  on_cutscene_ended=function() end,on_player_removed=function() end
}
package.loaded["scripts.cargo.orders"]={cleanup=function() end}
local transceiver_window={is_needed=function() return false end}
package.loaded["scripts.compatibility.Krastorio2.transceiver_window"]=transceiver_window
rawset(_G,"defines",{events={
  on_player_removed="removed",on_player_joined_game="joined",
  on_player_created="created",on_cutscene_finished="cutscene-finished",
  on_cutscene_cancelled="cutscene-cancelled",
  on_player_changed_force="changed-force",
  on_cutscene_waypoint_reached="waypoint-reached"
}})
rawset(_G,"game",{get_player=function(index)
  if index==player.index then return player end
end})
local handlers={}
local events={on_event=function(_,id,handler) handlers[id]=handler end}
require("scripts.events.players").register(events)

handlers.joined{player_index=player.index}
check(calls.sync==1 and calls.window==1 and calls.full==0,
  "Joining must synchronize the tracker and refresh an open Journal")
handlers[defines.events.on_player_changed_force]{player_index=player.index}
check(calls.sync==2 and calls.window==2 and calls.full==1,
  "Changing force must synchronize the tracker and redraw the Journal: rows of the old force may not exist")

local players=require("scripts.events.players")
local events_without_workaround={}
players.register({on_event=function(_,id,handler) events_without_workaround[id]=handler end})
check(events_without_workaround[defines.events.on_cutscene_waypoint_reached]==nil,
  "the waypoint handler must not register when the workaround is unnecessary")

local forwarded
transceiver_window.is_needed=function() return true end
transceiver_window.on_cutscene_waypoint_reached=function(event) forwarded=event end
local events_with_workaround={}
players.register({on_event=function(_,id,handler) events_with_workaround[id]=handler end})
local waypoint_event={player_index=player.index,waypoint_index=2}
check(events_with_workaround[defines.events.on_cutscene_waypoint_reached],
  "the waypoint handler must register when the workaround is needed")
events_with_workaround[defines.events.on_cutscene_waypoint_reached](waypoint_event)
check(forwarded==waypoint_event, "the waypoint handler did not forward the original event")
print("Player events: join and force changes refresh the Journal")
