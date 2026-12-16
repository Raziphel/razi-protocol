-- Eneas keeps its Nauvis route but uses Razi's level-one starter profile.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end

local source_definitions={
  {asteroid="small-metallic-asteroid",spawn_points={{
    distance=.5,probability=.01,speed=.02}}},
  {asteroid="medium-carbonic-asteroid",spawn_points={{
    distance=.5,probability=.01,speed=.02}}}
}
package.loaded["__space-age__.prototypes.planet.asteroid-spawn-definitions"]={
  nauvis_fulgora={},
  spawn_definitions=function() return source_definitions end
}
package.loaded["util"]={}
package.loaded["prototypes.world.asteroids.asteroid_profiles"]=nil
local raw={
  planet={nauvis={},eneas={}},
  ["space-location"]={},
  ["space-connection"]={
    ["source-nauvis-eneas"]={from="nauvis",to="eneas",length=1000}
  },
  asteroid={},["asteroid-chunk"]={}
}
rawset(_G,"data",{raw=raw,extend=function(_,prototypes)
  for _,prototype in ipairs(prototypes) do
    raw[prototype.type][prototype.name]=prototype
  end
end})
rawset(_G,"mods",{["moon-eneas"]="1.0.10"})
rawset(_G,"PlanetsLib",{update=function() end})
rawset(_G,"deleteRoutesBetween",function(a,b)
  for name,route in pairs(raw["space-connection"]) do
    if (route.from==a and route.to==b) or (route.from==b and route.to==a) then
      raw["space-connection"][name]=nil
    end
  end
end)
package.loaded["prototypes.world.systems.eneas"]=nil
require("prototypes.world.systems.eneas")

---@type any
local route=assert(raw["space-connection"]["nauvis-eneas"],
	"Eneas should keep its Nauvis route and length")
check(route.from=="nauvis" and route.to=="eneas" and route.length==8000,
  "Eneas should keep its Nauvis route and length")
---@type table<string, number>
local peak={small=0,medium=0,big=0,huge=0}
---@type {asteroid: string, spawn_points: {probability: number}[] }[]
local definitions=route.asteroid_spawn_definitions or {}
for _,definition in ipairs(definitions) do
	local size=definition.asteroid:match("^(%w+)%-")
  if size then
    for _,point in ipairs(definition.spawn_points or {}) do
      ---@type number
      local probability=point.probability or 0
      peak[size]=math.max(peak[size] or 0,probability)
    end
  end
end
check(peak.small>0 and peak.medium==0 and peak.big==0 and peak.huge==0,
  "The level-one Eneas route should use the starter asteroid profile")

print("test_eneas_route_profile: ok")
