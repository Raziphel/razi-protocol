---@diagnostic disable: lowercase-global
package.path="./?.lua;./?/init.lua;"..package.path

local function check(ok,message)
  if not ok then error(message,2) end
end

rawset(_G,"script",{active_mods={ ["planet-express"]="1.0" }})
local systems=require("scripts.journal.systems")
local fleet=systems.fleet({gui={top={}}})
check(fleet.installed==true and fleet.ready==false,
  "The journal reads the installed Planet Express version from active_mods")
local logged={}
rawset(_G,"log",function(message) logged[#logged+1]=message end)
rawset(_G,"remote",{
  interfaces={ ["nexus-threat"]={get_state=true} },
  call=function() error("nexus-threat read failed") end
})
check(systems.storm().available==false and systems.storm().available==false,
  "a failed source snapshot remains unavailable")
check(#logged==1 and logged[1]:find("nexus-threat",1,true),
  "a failed source snapshot must be logged once")

local calls=0
rawset(_G,"game",{tick=120})
rawset(_G,"remote",{
	interfaces={ ["nexus-threat"]={get_state=true} },
	call=function()
		calls=calls+1
		return {instability=12,shield=50,max_shield=100}
	end
})
systems.storm()
systems.storm()
check(calls==1,"Nexus state should be read once during one game tick")
game.tick=121
systems.storm()
check(calls==2,"Nexus state should be refreshed on the next game tick")
rawset(_G,"game",nil)
systems.storm()
systems.storm()
check(calls==4,"Tests without a game tick must not reuse the cached snapshot")
rawset(_G,"game",{})
systems.storm()
systems.storm()
check(calls==6,"A game without a tick value must not reuse the cached snapshot")

print("Journal source snapshots cache once per tick and log failures once")
