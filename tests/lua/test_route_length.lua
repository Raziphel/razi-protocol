-- Route length lever: the level scales the travel length of the routes, keeps
-- moons, portals and belt crossings, and danger, freight class and icons keep
-- reading the length before the scaling.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,msg) if not ok then error(msg,2) end end

local function world(level,manual)
  local startup={["razi-difficulty-preset"]={value=level},
    ["razi-route-length"]={value=manual or "standard"}}
  rawset(_G,"settings",{startup=startup})
  local raw={["space-connection"]={
    cross={name="cross",from="sye-calidus",to="sye-nyxaris",length=65000},
    home={name="home",from="nauvis",to="sye-calidus",length=25000},
    edge={name="edge",from="vesta",to="solar-system-edge",length=185000},
    near={name="near",from="sye-solaris",to="vulcanus",length=14000},
    moon={name="moon",from="nauvis",to="muluna",length=1000},
    belt={name="belt",from="asteroid-belt-inner-edge",
      to="asteroid-belt-outer-edge",length=5000},
    odd={name="odd",from="nauvis",to="sye-calidus"},
  }}
  rawset(_G,"data",{raw=raw,extend=function(_,items)
    for _,item in ipairs(items) do
      raw[item.type]=raw[item.type] or {}
      raw[item.type][item.name]=item
    end
  end})
  rawset(_G,"log",function() end)
  return raw["space-connection"]
end

local pass=require("prototypes.difficulty.route_length")
local L=require("lib.difficulty.route_length")
local asteroids=require("lib.difficulty.asteroids")

-- Normal: nothing changes and no mod-data is made.
local routes=world("normal")
check(L.multiplier()==1,"Normal must keep the lengths")
check(pass.data_final_fixes()==0,"Normal must not touch a route")
check(routes.cross.length==65000,"Normal changed a route")
check(data.raw["mod-data"]==nil,"Normal must not add mod-data")

-- Levels pick their step.
for level,expected in pairs({easy=.75,hard=1,nightmare=1.25}) do
  world(level)
  check(L.multiplier()==expected,level.." multiplier is "..L.multiplier())
end
-- A step picked by hand wins over the level.
world("nightmare","short")
check(L.multiplier()==.5,"A manual step must win over the level")
world("custom","extended")
check(L.multiplier()==1.5,"Custom must use the saved step")

-- Nightmare: x1.25 on long routes, fixed ones kept.
routes=world("nightmare")
local before={}
for name,route in pairs(routes) do
  before[name]=asteroids.route_level(route,.5)
end
check(pass.data_final_fixes()==4,"Expected four scaled routes")
check(routes.cross.length==81250,"Cross-system route: "..routes.cross.length)
check(routes.home.length==31250,"Home route: "..routes.home.length)
check(routes.edge.length==231250,"Deep space route: "..routes.edge.length)
check(routes.moon.length==1000,"A moon of 1,000 km must keep its length")
check(routes.belt.length==5000,"The belt crossing must keep its length")
check(routes.odd.length==nil,"A route without length must stay without one")
check(pass.data_final_fixes()==0,"The pass must run once")
check(routes.cross.length==81250,"A second run scaled again")

-- Base lengths for danger, freight class and icons.
check(L.base_length(routes.cross)==65000,"Base length of a scaled route")
check(L.base_length(routes.moon)==1000,"Base length of a kept route")
check(L.base_length({name="unknown",length=7})==7,"Unlisted route keeps its length")
check(L.base_length(nil)==nil,"No route, no length")
-- 14,000 km x1.25 crosses the 15,000 km step of the danger ladder: without the
-- base length the danger would rise.
check(routes.near.length==17500,"Near route: "..routes.near.length)
local plain=asteroids.route_level({from="sye-solaris",to="vulcanus",length=17500},.5)
local kept=asteroids.route_level(routes.near,.5)
check(plain>kept,"The test route must cross a danger step")
for name,route in pairs(routes) do
  check(asteroids.route_level(route,.5)==before[name],
    "Asteroid danger changed on "..name)
end

-- The game forbids require() in events, and the quality asteroids ask for the
-- level of the route in one.
local original_require=require
rawset(_G,"require",function(name) error("require of "..name.." in an event",2) end)
local ran,problem=pcall(asteroids.route_level,routes.near,.5)
local counted,reason=pcall(L.multiplier)
rawset(_G,"require",original_require)
check(ran,problem)
check(counted,reason)

-- Short steps keep scaled routes above the fixed range.
routes=world("normal","short")
routes.small={name="small",from="nauvis",to="lignumis",length=1200}
pass.data_final_fixes()
check(routes.small.length==1001,"A scaled route must stay above 1,000 km")
check(routes.cross.length==32500,"Short step: "..routes.cross.length)

print("Route length lever passed")
