-- Platforms of both forces are on their way when the forces merge: the trips still count.
---@diagnostic disable: missing-fields, assign-type-mismatch, need-check-nil, undefined-field
package.path="./?.lua;./?/init.lua;"..package.path
local function check(value,message) if not value then error(message,2) end end
package.loaded["scripts.compatibility.orbital-cannon.catapult_network"]={
  snapshot=function() return {installed=false,enabled=false,entries={}} end
}
package.loaded["lib.galactic_catalog"]={system=function(_name) return nil end}
storage={}
prototypes={entity={}}
local m=require("scripts.projects.great_projects")

local surface={count_entities_filtered=function() return 10 end}
local function flight(force,index)
  return {valid=true,hub={valid=true},index=index,force=force,name="Runner",scheduled_for_deletion=0,
    weight=1000000,surface=surface,completed_trips=0,
    last_visited_space_location={name="asteroid-belt-inner-edge"},
    space_connection={from={name="asteroid-belt-inner-edge"},to={name="asteroid-belt-outer-edge"}}}
end
local function arrive(platform)
  platform.space_connection=nil
  platform.space_location={name="asteroid-belt-outer-edge"}
  platform.completed_trips=1
  return m.observe(platform)
end

for _,case in ipairs({"no merge","home flies","guest flies"}) do
  local merged=case~="no merge"
  storage={}
  local home,guests={index=1,platforms={}},{index=2,platforms={}}
  local platform=flight(home,7)
  home.platforms[1]=platform
  m.observe(platform)
  local guest=flight(guests,9)
  m.observe(guest)
  if merged then
    m.forces_merged{source_index=2,destination=home}
    guest.force=home
  end
  check(arrive(case=="guest flies" and guest or platform),"The arrival must be noticed: "..case)
  check(select(1,m.beltbreaker(home))==1,"The crossing must count, "..case)
end
print("a flight survives a force merge")
