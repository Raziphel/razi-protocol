-- Difficulty level: the travel length of every space connection, after the
-- last pass that sets a length (route_distance_balance). Kept as they are:
-- routes of 1,000 km or less (moons, portals, stations) and the physical belt
-- crossings, whose length is part of the belt combat. The base lengths go into
-- a mod-data prototype (lib/difficulty/route_length.lua).
local M={}
local route_length=require("lib.difficulty.route_length")
local asteroids=require("lib.difficulty.asteroids")

local function scalable(route)
  return type(route)=="table" and type(route.length)=="number"
    and route.length>route_length.FIXED_UP_TO
    and type(route.from)=="string" and type(route.to)=="string"
    and not asteroids.is_belt(route.from,route.to)
end

function M.data_final_fixes()
  local multiplier=route_length.multiplier()
  if multiplier==1 then return 0 end
  local raw=data.raw
  if (raw["mod-data"] or {})[route_length.MOD_DATA] then return 0 end
  local routes=raw["space-connection"] or {}
  local names={}
  for name in pairs(routes) do names[#names+1]=name end
  table.sort(names)
  local bases={}
  local changed=0
  for _,name in ipairs(names) do
    local route=routes[name]
    local before=route and route.length
    if type(before)=="number" and scalable(route) then
      route.length=math.max(route_length.FIXED_UP_TO+1,
        math.floor(before*multiplier+.5))
      bases[name]=before
      changed=changed+1
    end
  end
  data:extend({{type="mod-data",name=route_length.MOD_DATA,data=bases}})
  if type(log)=="function" then
    log(string.format("[Razi Protocol/route-length] %d routes x%g",
      changed,multiplier))
  end
  return changed
end

return M
