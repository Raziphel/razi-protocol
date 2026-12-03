---@diagnostic disable: assign-type-mismatch
-- Event-driven physical project regression fixture. No Factorio save required.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(v,message) if not v then error(message,2) end end
local lua_object=require("tests.lua.lua_object")
storage={}
local catalog={
  nauvis="calidus",fulgora="vibrant",gleba="nyxaris"
}
local catapult_available=true
package.loaded["lib.galactic_catalog"]={
  system=function(name) return catalog[name] or "unassigned" end
}
package.loaded["scripts.compatibility.orbital-cannon.catapult_network"]={
  snapshot=function()
    return {installed=catapult_available,enabled=catapult_available,entries={{
      id="razi-test-link",source="nauvis",target="fulgora",
      source_researched=true,target_researched=true
    }}}
  end
}
prototypes={entity={["orbital-cannon-launcher"]={type="assembling-machine"},
  ["razi-archive-relay"]={type="radar"}}}
local surface={}
local ark_qualification_queries=0
function surface.count_entities_filtered(q)
  ark_qualification_queries=ark_qualification_queries+1
  if q.type=="thruster" then return 3 end
  if q.type=="ammo-turret" then return 4 end
  if q.type=="assembling-machine" then return 2 end
  return 1
end
local force={index=1,platforms={}}
game={planets={nauvis={surface=surface},fulgora={surface=surface}},surfaces={}}
local m=require("scripts.projects.great_projects")
check(m.ark_weight==1000000,"Ark minimum platform weight remains 1000000 kg")
local userdata_force={index=9,platforms={}}
local userdata_connection=lua_object({
	from=lua_object({name="asteroid-belt-inner-edge"}),
	to=lua_object({name="asteroid-belt-outer-edge"})
})
---@type any
local userdata_departure=lua_object({valid=true,hub={valid=true},index=909,
	force=userdata_force,name="Userdata Route",scheduled_for_deletion=0,
	weight=1000000,surface=surface,completed_trips=0,
	last_visited_space_location=lua_object({name="asteroid-belt-inner-edge"}),
	space_connection=userdata_connection})
check(type(userdata_connection)=="userdata"
	and type(userdata_connection.from)=="userdata"
	and type(userdata_connection.to)=="userdata"
	and type(userdata_departure)=="userdata",
	"Connection, endpoints, and platform stubs must be actual userdata")
check(not m.observe(userdata_departure),
	"A userdata connection departure must remain pending")
local userdata_pending=storage.razi_great_projects[userdata_force.index]
  .pending[userdata_departure.index]
check(userdata_pending and userdata_pending.from=="asteroid-belt-inner-edge"
	and userdata_pending.to=="asteroid-belt-outer-edge",
	"Userdata route endpoints must be saved by their names")
local userdata_arrival=lua_object({valid=true,hub={valid=true},index=909,
	force=userdata_force,name="Userdata Route",scheduled_for_deletion=0,
	completed_trips=1,space_location=lua_object({name="asteroid-belt-outer-edge"})})
check(type(userdata_arrival)=="userdata" and m.observe(userdata_arrival) and
	select(1,m.beltbreaker(userdata_force))==1,
	"A userdata route must count after its trip completes")
ark_qualification_queries=0
local start={valid=true,hub={valid=true},index=101,force=force,name="Beltwright",
  scheduled_for_deletion=0,weight=1000000,surface=surface,
  completed_trips=5,last_visited_space_location={name="asteroid-belt-inner-edge"},
  space_connection={from={name="asteroid-belt-inner-edge"},
    to={name="asteroid-belt-outer-edge"}}}
force.platforms[1]=start
check(not m.observe(start),"Departure must not imply successful crossing")
local captured=ark_qualification_queries
check(captured==3,"New departure must sample the three Ark entity groups")
for _=1,20 do
  check(not m.observe(start),"Same crossing must remain pending")
end
check(ark_qualification_queries==captured,
  "Repeated construction events must not rescan Ark entity groups")
start.space_connection=nil
start.space_location={name="asteroid-belt-outer-edge"}
start.completed_trips=6
check(m.observe(start),"Completed first physical belt crossing should count")
check(select(1,m.beltbreaker(force))==1,"Vibrant crossing recorded")
start.space_connection={from={name="razi-umbra-belt-inner"},
  to={name="razi-umbra-belt-outer"}}
start.last_visited_space_location={name="razi-umbra-belt-inner"}
start.completed_trips=6
m.observe(start)
start.space_connection=nil
start.space_location={name="razi-umbra-belt-outer"}
start.completed_trips=7
check(m.observe(start),"Umbra crossing must be a separate route")
check(select(1,m.beltbreaker(force))==2,"Both belts complete")
start.space_connection={from={name="vesta"},to={name="solar-system-edge"}}
start.last_visited_space_location={name="vesta"}
m.observe(start)
check(select(1,m.ark(force))==0,"A stationary heavy ship is not an Ark victory")
start.space_connection=nil
start.space_location={name="solar-system-edge"}
start.completed_trips=8
check(m.observe(start),"A qualifying deep space arrival should count")
check(select(1,m.ark(force))==1,"Ark should complete after actual expedition")
local false_edge_force={index=3,platforms={}}
local false_edge={valid=true,hub={valid=true},index=303,force=false_edge_force,
  name="False Edge Ark",scheduled_for_deletion=0,weight=1250000,surface=surface,
  completed_trips=1,last_visited_space_location={name="nexus"},
  space_connection={from="nexus",to="razi-deep-space-edge"}}
false_edge_force.platforms[1]=false_edge
m.observe(false_edge)
false_edge.space_connection=nil
false_edge.space_location={name="razi-deep-space-edge"}
false_edge.completed_trips=2
check(not m.observe(false_edge) and select(1,m.ark(false_edge_force))==0,
  "A fabricated deep-space location must not complete the Ark project")
local source={planet={name="nauvis"}}
local destination={planet={name="fulgora"}}
local qty=20
local sealed=0
local inv={
  get_item_count=function(id)
    if id=="processing-unit" then return qty end
    if id=="razi-skybridge-consignment" then return sealed end
    return 0
  end,
  can_insert=function() return true end,
  remove=function(spec)
    if spec.name=="processing-unit" then qty=qty-spec.count
    else sealed=sealed-spec.count end
    return spec.count
  end,
  insert=function(spec) sealed=sealed+spec.count return spec.count end
}
local player={valid=true,character={valid=true},force=force,
  physical_surface=source,get_main_inventory=function() return inv end}
check(select(1,m.skybridge(force))==1,"Real physical endpoints establish one stage")
check(m.sign(player,"nauvis","fulgora"),"Outbound manifest needs installed source pair")
check(qty==0 and sealed==1,"Freight issue must consume real materials")
sealed=0
qty=20
catapult_available=false
local _,_,unavailable=m.skybridge(force)
check(unavailable.missing and #(unavailable.options or {})==0
	and unavailable.chosen and unavailable.chosen.from=="nauvis"
	and unavailable.chosen.to=="fulgora",
  "The saved freight pair must remain available when the network is unavailable")
check(m.sign(player,"nauvis","fulgora") and qty==0 and sealed==1,
  "Lost freight must be reissued for the saved pair at the same price")
qty=20
check(not m.sign(player,"nauvis","gleba") and qty==20 and sealed==1,
  "Reissue must refuse a route other than the saved pair")
local reissue_buttons={}
local reader={add=function(spec)
  reissue_buttons[#reissue_buttons+1]=spec
  return {style={}}
end}
require("scripts.journal.project_readers").great(reader,player,300,"skybridge",
  {2,3,unavailable})
local reissue
for _,spec in ipairs(reissue_buttons) do
  if spec.type=="button" and spec.tags
    and spec.tags.razi_journal_action=="skybridge-sign" then
    reissue=spec
  end
end
check(reissue and reissue.tags.a=="nauvis" and reissue.tags.b=="fulgora",
  "A separate reissue button must use the saved pair without route options")
player.physical_surface=destination
reissue_buttons={}
require("scripts.journal.project_readers").great(reader,player,300,"skybridge",
  {2,3,unavailable})
for _,spec in ipairs(reissue_buttons) do
  check(not (spec.type=="button" and spec.tags
    and spec.tags.razi_journal_action=="skybridge-sign"),
    "The reissue button must only appear on the departure planet")
end
player.physical_surface=destination
check(m.deliver(player),"Destination confirmation consumes the transported receipt")
check(sealed==0 and select(1,m.skybridge(force))==3,"Physical freight handoff completes")
sealed=1
check(not m.deliver(player) and sealed==1,
  "A duplicate consignment must not deliver an already completed project")
local function relay(name,power)
  return {planet={name=name},find_entities_filtered=function()
    return {{valid=true,energy=power}}
  end}
end
game.surfaces={relay("nauvis",100),relay("fulgora",100),relay("gleba",100)}
check(select(1,m.array(force))==3 and m.recovered(force)==3,
  "Three powered systems unlock all three archive messages")
-- With the storyline off the relay does not exist: nothing is asked, the
-- recovered records stay.
local relay_prototype=prototypes.entity["razi-archive-relay"]
prototypes.entity["razi-archive-relay"]=nil
check(select(1,m.array({index=2,platforms={},get_entity_count=function()
  error("Unknown entity name")
end}))==0,"The Archive Array must not ask about a relay that does not exist")
check(m.recovered(force)==3,"Recovered records must survive")
prototypes.entity["razi-archive-relay"]=relay_prototype
game.surfaces={}
check(m.recovered(force)==3,"Recovered stories survive relay removal")
local destination_force={index=2,platforms={}}
m.forces_merged{source_index=1,destination=destination_force}
check(select(1,m.ark(destination_force))==1
  and select(1,m.beltbreaker(destination_force))==2
  and m.recovered(destination_force)==3,
  "Merging forces must preserve all permanent achievements")

local captions={}
local parent={add=function(spec)
  captions[#captions+1]=spec.caption
  return {style={}}
end}
require("scripts.journal.project_readers").great(parent,nil,300,"ark",{0,0})
local ark_requirements
for _,caption in ipairs(captions) do
  if type(caption)=="table" and caption[1]=="journal-ui.project-ark-requirements" then
    ark_requirements=caption
  end
end
check(ark_requirements and ark_requirements[2]=="1000",
  "The Ark journal should display the 1000000 kg threshold as 1000 tonnes")
local function locale_value(path,key)
  local file=assert(io.open(path,"r"))
  local contents=file:read("*a")
  file:close()
  for line in contents:gmatch("[^\r\n]+") do
    local found,value=line:match("^([^=]+)=(.*)$")
    if found==key then return value end
  end
end
local english=assert(locale_value("locale/en/razi_journal_interface.cfg",
  "project-ark-requirements"))
local russian=assert(locale_value("locale/ru/razi_journal_interface.cfg",
  "project-ark-requirements"))
check(english:find("__1__ t",1,true) and russian:find("__1__ т",1,true),
  "Ark threshold locales should label the displayed value in tonnes")
check(not english:find("Deep Space Edge",1,true)
  and not russian:find("Краю глубокого космоса",1,true),
  "Ark guidance must list only destinations accepted by the code")
print("Great Projects: catapult evidence, belt routes, Ark and archive passed")
