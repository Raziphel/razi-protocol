-- An open Journal asks for the names again when the player changes the language of the game.
---@diagnostic disable: need-check-nil
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end
local redrawn={}
package.loaded["scripts.journal.journal"]={refresh_player_window=function(player) redrawn[#redrawn+1]=player end}
package.loaded["scripts.journal.search_names"]={}
package.loaded["lib.story"]={dispatch={}}
package.loaded["scripts.journal.spoiler_fog"]={}
package.loaded["scripts.story.welcome"]={}
package.loaded["scripts.convergence.victory_guard"]={}
rawset(_G,"defines",{events=setmetatable({},{__index=function(_,name) return name end})})
local player={valid=true,index=3}
rawset(_G,"game",{get_player=function(index) return index==3 and player or nil end})
local handlers={}
rawset(_G, "prototypes", {custom_event = {}})
require("scripts.events.journal").register({
  on_nth_tick=function() end,
  on_event=function(_,id,handler) if type(id)=="string" then handlers[id]=handler end end
})
check(handlers.on_player_locale_changed,"The language change must have a handler")
handlers.on_player_locale_changed{player_index=3,old_locale="en"}
check(redrawn[1]==player,"The open Journal of that player must be refreshed")
print("journal language change ok")
