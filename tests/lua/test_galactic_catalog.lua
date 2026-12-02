-- Canonical location IDs must map to one Atlas system only.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end
local catalog=require("lib.galactic_catalog")

local expected={
  ["planet-dea-dia"]="nyxaris",
  Gaia="vibrant",
  ferrum="beetlejuice",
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
