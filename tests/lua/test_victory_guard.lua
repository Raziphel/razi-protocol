---@diagnostic disable: unnecessary-assert
-- Only Razi Convergence calls set_game_state; all known external
-- endpoints expose opt-out APIs that must be reasserted safely.
package.path="./?.lua;./?/init.lua;"..package.path
local guard=require("scripts.convergence.victory_guard")
local seen={}
local state={}
local failure_logs={}
rawset(_G,"log",function(message) failure_logs[#failure_logs+1]=message end)
rawset(_G,"remote",{interfaces={
  ["space_finish_script"]={set_no_victory=true},
  ["kr-intergalactic-transceiver"]={set_is_victory=true,get_is_victory=true},
  ["skewer_shattered_finish_script"]={set_no_victory=true,get_no_victory=true},
  ["silo_script"]={set_no_victory=true,get_no_victory=true},
  ["unrelated"]={set_no_victory=true}
},call=function(interface,method,value)
  if method=="get_is_victory" then return state[interface]~=false end
  if method=="get_no_victory" then return state[interface] or false end
  assert((method=="set_is_victory" and value==false)
    or (method=="set_no_victory" and value==true),"Victory enable attempted")
  seen[interface]=(seen[interface] or 0)+1
  if method=="set_is_victory" then state[interface]=value
  else state[interface]=true end
end})
assert(guard.enforce()==4,"All four supported victories must be disabled")
assert(guard.enforce()==1,"Already-disabled source APIs should not be reset")
assert(seen.unrelated==nil,"Do not invoke unrelated source interfaces")
assert(state["space_finish_script"] and state["kr-intergalactic-transceiver"]==false
  and state["silo_script"],"Missing mandatory opt-out")
state["skewer_shattered_finish_script"]=false
assert(guard.enforce()==2 and state["skewer_shattered_finish_script"]==true,
  "Skewer's reset no-victory flag must be reasserted after loading")
---@type any
local call=remote.call
remote.call=function(interface,method,...)
  if interface=="silo_script" and method=="get_no_victory" then
    error("source getter failed")
  end
  return call(interface,method,...)
end
guard.inspect()
guard.inspect()
assert(#failure_logs==1 and failure_logs[1]:find("silo_script",1,true),
  "a failed victory-state read must be logged once")
remote.call=call
remote.interfaces["silo_script"]=nil
assert(guard.enforce()==1,"Missing optional endpoint must be harmless")
rawset(_G,"remote",nil)
assert(guard.enforce()==0,"Missing remote API must be harmless")
local console,logged={},{}
rawset(_G,"rcon",{print=function(message) console[#console+1]=message end})
rawset(_G,"log",function(message) logged[#logged+1]=message end)
rawset(_G,"game",{print=function() error("Server-console audit must not broadcast") end})
guard.command({})
assert(#console>0 and #logged==#console,
  "A server-console victory audit must send every line to RCON and the log")
print("Only Convergence win: optional remote opt-out safety passed")
