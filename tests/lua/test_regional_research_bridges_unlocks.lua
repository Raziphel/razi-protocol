package.path="./?.lua;./?/init.lua;"..package.path
-- A world counts as required by a gateway only when the gateway surely needs its research. Foliax motors
-- unlock copper cable again, which is enabled from the start; a gateway whose packs take copper cable must
-- still get the Foliax discovery as a prerequisite. The same holds for a locked pack with two unlocks.
local function assertok(v,msg) if not v then error(msg,2) end end
local function tech(parents,effects,packs)
 return {prerequisites=parents or {},unit={ingredients=packs or {{"space-science-pack",1}}},
   effects=effects or {}}
end
local function unlock_recipe(name) return {type="unlock-recipe",recipe=name} end

local function world(enabled,unlocks_of_pack)
 local techs={
  ["solaris-discovery"]=tech(),["nyxaris-discovery"]=tech(),
  ["research-foliax"]=tech({"nyxaris-discovery"},{{type="unlock-space-location",space_location="foliax"}}),
  ["foliax-welcome"]=tech({"research-foliax"}),
  ["foliax-motors"]=tech({"foliax-welcome"},{unlock_recipe("copper-cable")}),
  ["ribbonia-maintenance"]=tech({"nyxaris-discovery"},{},{{"copper-cable",1}}),
  ["vibrant-discovery"]=tech({"solaris-discovery","nyxaris-discovery","ribbonia-maintenance"}),
  ["vespera-discovery"]=tech({"solaris-discovery","nyxaris-discovery"}),
 }
 for _,name in ipairs(unlocks_of_pack or {}) do
  techs[name]=tech({"nyxaris-discovery"},{unlock_recipe("copper-cable")})
 end
 rawset(_G,"data",{raw={technology=techs,
  recipe={["copper-cable"]={type="recipe",name="copper-cable",enabled=enabled,
    ingredients={{type="item",name="copper-plate",amount=1}},
    results={{type="item",name="copper-cable",amount=2}}}},
  planet={foliax={}},["space-location"]={}}})
 rawset(_G,"settings",{startup={["razi-planetary-interdependence"]={value="balanced"}}})
 package.loaded["prototypes.technology.gates.regional_research_bridges"]=nil
 package.loaded["prototypes.world.systems.world_roster"]=nil
 package.loaded["prototypes.world.systems.optional_worlds"]=nil
 local module=require("prototypes.technology.gates.regional_research_bridges")
 module.data_final_fixes()
 return techs
end
local function parent(techs,node,want)
 for _,p in ipairs(techs[node].prerequisites or {}) do
  if p==want then return true end
 end
 return false
end

-- copper cable enabled from the start, unlocked again by Foliax motors
local techs=world(true)
assertok(parent(techs,"vibrant-discovery","research-foliax"),
 "An enabled pack recipe made the Foliax discovery look required by Vibrant")

-- copper cable locked, unlocked by Foliax motors and by another early technology
techs=world(false,{"electronics"})
assertok(parent(techs,"vibrant-discovery","research-foliax"),
 "One of two unlocks of a pack recipe made the Foliax discovery look required by Vibrant")

-- copper cable locked, Foliax motors its only unlock: the gateway already needs Foliax, no new link
techs=world(false)
assertok(not parent(techs,"vibrant-discovery","research-foliax"),
 "A world the gateway already needs got a duplicate link")
assertok(parent(techs,"vespera-discovery","research-foliax"),
 "Vespera lost the Foliax discovery")

rawset(_G,"settings",nil)
print("Regional bridges count only the unlocks a gateway surely needs passed")
