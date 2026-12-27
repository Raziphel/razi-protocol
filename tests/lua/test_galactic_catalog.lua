-- Canonical location IDs must map to one Atlas system only.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end
local catalog=require("lib.galactic_catalog")

local expected={
  eneas="calidus",
  ["asteroid-0"]="nyxaris",
  ["gargante-black-hole"]="nyxaris",
  ["nuclear-steps-white-hole"]="nyxaris",
  ["planet-dea-dia"]="nyxaris",
  Gaia="vibrant",
  ferrum="beetlejuice",
  ["rabbasca-underground"]="vespera",
  ["bellicos-orbit"]="aegis",
  ["black-hole-approach"]="deep-space",
  sol="deep-space",
  skewer_shattered_planet="deep-space",
  skewer_lost_beyond="deep-space"
}
for name,group in pairs(expected) do
  check(catalog.system(name)==group,
    name.." should belong to "..group..", got "..catalog.system(name))
end
for _,name in ipairs({"dea-dia","planet-ferrum","near-bellicos-orbit",
  "bellicos-near-orbit","near_bellicos_orbit"}) do
  check(catalog.system(name)=="unassigned",
    name.." is not a canonical space location")
end

-- The Atlas, route cleanup and progression roster own different lists. Check
-- their shared IDs and record the intentional holes instead of merging them.
package.loaded["prototypes.world.asteroids.asteroid_profiles"]={}
package.loaded["prototypes.world.routes.route_icons"]={}
package.loaded["prototypes.world.starmap.galaxy_layout"]={}
local routes=require("prototypes.world.routes.route_reconcile")
local roster=require("prototypes.world.systems.world_roster")

local belt_edges={
  ["asteroid-belt-inner-edge"]="vibrant",
  ["asteroid-belt-outer-edge"]="vibrant"
}
for name,system in pairs(routes.membership) do
  if belt_edges[name] then
    check(system=="mid-outer-belt",name.." must remain in the physical belt system")
    check(catalog.system(name)==belt_edges[name],name.." must remain in the Atlas's Vibrant group")
  else
    check(catalog.system(name)==system,
      name.." route system "..system.." disagrees with Atlas "..catalog.system(name))
  end
end

local missing_route_membership={
  nulla="vespera",carna="umbra",arcanyx="umbra",["planet-dea-dia"]="nyxaris"
}
local roster_membership={}
for system,worlds in pairs(roster.systems) do
  for _,name in ipairs(worlds) do
    check(not roster_membership[name],name.." appears twice in the progression roster")
    roster_membership[name]=system
    check(catalog.system(name)==system,
      name.." roster system "..system.." disagrees with Atlas "..catalog.system(name))
    local route_system=routes.membership[name]
    if route_system then
      check(route_system==system,
        name.." route system "..route_system.." disagrees with roster "..system)
    else
      check(missing_route_membership[name]==system,
        name.." is missing from route membership without an exception")
    end
  end
end
for name,system in pairs(missing_route_membership) do
  check(roster_membership[name]==system and routes.membership[name]==nil,
    name.." is no longer the documented route-membership exception")
end
check(catalog.system("abacayba")=="umbra"
  and routes.membership.abacayba=="umbra" and not roster_membership.abacayba,
  "Abacayba stays in the Atlas and route cleanup, outside the progression roster")

local function unlock(location)
  return {{type="unlock-space-location",space_location=location}}
end
local dyson_technologies={
  ["planet-discovery-sunorbit"]={effects=unlock("slp-solar-system-sun")},
  ["slp-solar-system-sun2"]={effects=unlock("slp-solar-system-sun2")}
}
rawset(_G,"data",{raw={technology=dyson_technologies}})
rawset(_G,"prototypes",nil)
rawset(_G,"game",nil)
package.loaded["lib.galactic_catalog"]=nil
local data_catalog=require("lib.galactic_catalog")
for _,name in ipairs({"slp-solar-system-sun","slp-solar-system-sun2"}) do
  check(data_catalog.system(name)=="calidus",
    "Data-stage Dyson location should belong to Calidus: "..name)
end

rawset(_G,"data",nil)
rawset(_G,"prototypes",{technology=dyson_technologies})
package.loaded["lib.galactic_catalog"]=nil
local control_catalog=require("lib.galactic_catalog")
for _,name in ipairs({"slp-solar-system-sun","slp-solar-system-sun2"}) do
  check(control_catalog.system(name)=="calidus",
    "Control-stage Dyson location should belong to Calidus: "..name)
end
rawset(_G,"prototypes",nil)

print("Galactic catalog canonical location IDs passed")
