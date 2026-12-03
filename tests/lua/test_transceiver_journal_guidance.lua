package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end

local expansion=require("scripts.journal.expansion")
local by_id={}
for _,quest in ipairs(expansion.quests) do by_id[quest.id]=quest end
package.loaded["scripts.journal.data"]={quests=expansion.quests,by_id=by_id}
package.loaded["scripts.journal.project_api"]={}
package.loaded["scripts.journal.project_state"]={}
package.loaded["scripts.journal.project_style"]={L=function(key) return key end}
package.loaded["scripts.convergence.convergence"]={stages={}}
package.loaded["scripts.compatibility.nexus-bosses.trials"]={order={}}

local project=package.loaded["scripts.journal.project_api"]
require("scripts.journal.project_next")
local signal={name="razi-intergalactic-transceiver-signal",researched=false,
 enabled=true,prerequisites={}}
local action,quest_id=project.next_action({technologies={}},"transceiver",{0,1,signal})
check(action=="project-next-transceiver-build",
 "Before activation the project must ask the player to build and activate the transceiver")
check(quest_id=="transceiver",
 "The transceiver project must link to its own signal technology quest")
check(by_id.transceiver and by_id.transceiver.tech=="razi-intergalactic-transceiver-signal",
 "The transceiver quest ID must target the signal technology")

local function read(path)
 local file=assert(io.open(path,"r"))
 local contents=file:read("*a")
 file:close()
 return contents
end
local en=read("locale/en/razi_journal_interface.cfg")
local ru=read("locale/ru/razi_journal_interface.cfg")
local en_action=en:match("project%-next%-transceiver%-build=([^\r\n]*)")
local ru_action=ru:match("project%-next%-transceiver%-build=([^\r\n]*)")
check(en_action and en_action:find("Build",1,true)
 and en_action:find("charge",1,true),
 "English project guidance must ask the player to build and charge the transceiver")
check(ru_action and ru_action:find("Постройте",1,true)
 and ru_action:find("зарядите",1,true),
 "Russian project guidance must ask the player to build and charge the transceiver")
check(not en:find("project-next-transceiver-research=",1,true)
 and not ru:find("project-next-transceiver-research=",1,true),
 "The unused research-only guidance key must be removed from both locales")

print("Transceiver Journal guidance: build action, quest link and locales passed")
