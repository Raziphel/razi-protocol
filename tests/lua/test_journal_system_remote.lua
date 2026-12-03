---@diagnostic disable: lowercase-global
package.path="./?.lua;./?/init.lua;"..package.path

local function check(ok,message)
  if not ok then error(message,2) end
end

local systems=require("scripts.journal.systems")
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

print("Journal source remote failure logging passed")
