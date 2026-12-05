package.path="./?.lua;./?/init.lua;"..package.path
local Graph=require("__razi_lib__/lib/technology_graph")
local function check(ok,why) if not ok then error(why,2) end end
local function node(prereqs,effects)
 return {prerequisites=prereqs or {},effects=effects or {},unit={count=8000,time=60,
  ingredients={{"promethium-science-pack",2},{"kr-singularity-tech-card",1}}}}
end
local function setup(late,cyclic_part)
 local techs={
  ["razi-outer-frontier-mastery"]=node(),
  ["razi-singularity-theory"]=node({
    "kr-intergalactic-transceiver","razi-outer-frontier-mastery"}),
  ["razi-singularity-test-fire"]=node({"razi-singularity-theory"}),
  ["razi-stable-intergalactic-singularity"]=node({
    "razi-singularity-test-fire"}),
  ["razi-intergalactic-transceiver-signal"]=node({
    "razi-stable-intergalactic-singularity"}),
  ["stellar-discovery-solar-system-edge"]=node({
    "razi-outer-frontier-mastery"}),
  ["kr-intergalactic-transceiver"]=node(),
  ["reactor-research"]=node(nil,{{type="unlock-recipe",recipe="kr-antimatter-reactor"}}),
  ["storage-research"]=node(nil,{{type="unlock-recipe",recipe="kr-energy-storage"}}),
  ["computer-research"]=node(nil,{{type="unlock-recipe",recipe="kr-quantum-computer"}}),
  ["foundation-research"]=node(nil,{{type="unlock-recipe",recipe="foundation-recipe"}}),
  ["foliax-promethium-five"]=node(nil,{{type="unlock-recipe",recipe="foliax-promethium-five"}}),
  ["a-scrap-research"]=node(nil,{{type="unlock-recipe",recipe="a-scrap-recycling"}}),
  ["post-edge-promethium"]=node({"stellar-discovery-solar-system-edge"},
    {{type="unlock-recipe",recipe="promethium-asteroid-chunk"}})
 }
 if cyclic_part then
  techs["foundation-research"].prerequisites={
   "razi-intergalactic-transceiver-signal"}
 end
 if late then
  techs["razi-stable-intergalactic-singularity"].prerequisites={
   "razi-singularity-test-fire","stellar-discovery-solar-system-edge"}
 end
 local tools={}
 for _,name in ipairs({"calidus-tech-card","solaris-tech-card",
  "nyxaris-tech-card","vibrant-tech-card","vespera-tech-card",
  "beetlejuice-tech-card","umbra-tech-card"}) do tools[name]={} end
 rawset(_G,"data",{raw={technology=techs,tool=tools,recipe={
  ["kr-intergalactic-transceiver"]={ingredients={
   {type="item",name="promethium-asteroid-chunk"},
   {type="item",name="kr-antimatter-reactor"},
   {type="item",name="kr-energy-storage"},
   {type="item",name="kr-quantum-computer"},
   {type="item",name="foundation"}
  }},
  ["kr-antimatter-reactor"]={enabled=false,results={{type="item",name="kr-antimatter-reactor"}}},
  ["kr-energy-storage"]={enabled=false,results={{type="item",name="kr-energy-storage"}}},
  ["kr-quantum-computer"]={enabled=false,results={{type="item",name="kr-quantum-computer"}}},
  ["foundation-recipe"]={enabled=false,results={{type="item",name="foundation"}}},
  ["foliax-promethium-five"]={enabled=false,results={{type="item",name="promethium-asteroid-chunk"}}},
  ["promethium-asteroid-chunk"]={enabled=false,results={{type="item",name="promethium-asteroid-chunk"}}},
  -- Recycling returns chunks (Cerys' nuclear scrap) but is no way to make them; sorted before Foliax on purpose.
  ["a-scrap-recycling"]={enabled=false,categories={"recycling"},
   results={{type="item",name="promethium-asteroid-chunk"}}},
  -- Foliax arcane infusion: enabled from the start, takes the part and returns it one quality higher.
  ["kr-quantum-computer-arcane-infusion-normal"]={enabled=true,hidden=true,categories={"foliax-recycling"},
   ingredients={{type="item",name="kr-quantum-computer",amount=1}},
   results={{type="item",name="kr-quantum-computer",amount=1}}}
 }}})
 package.loaded["prototypes.technology.endgame.deep_space_arrival"]=nil
 return techs,require("prototypes.technology.endgame.deep_space_arrival")
end
local function has(tech,name)
 for _,item in ipairs(tech.prerequisites or {}) do
  if item==name then return true end
 end
 return false
end
local techs,m=setup()
local recipe_pairs=0
setmetatable(data.raw.recipe,{__pairs=function(recipes)
 recipe_pairs=recipe_pairs+1
 return next,recipes,nil
end})
m.data_final_fixes()
check(recipe_pairs==1,"Several transceiver parts share one recipe-index pass")
check(has(techs["stellar-discovery-solar-system-edge"],
  "razi-intergalactic-transceiver-signal"),
  "Activated source transceiver must open Deep Space")
check(not has(techs["razi-singularity-theory"],
  "kr-intergalactic-transceiver"),
  "Source K2SO late research must not block construction")
for _,name in ipairs({"reactor-research","storage-research",
 "computer-research","foundation-research","foliax-promethium-five"}) do
 check(Graph.reaches(techs,"razi-intergalactic-transceiver-signal",name),
  "Transceiver signal must require the technology that unlocks its parts: "..name)
end
check(not Graph.reaches(techs,"razi-intergalactic-transceiver-signal",
 "post-edge-promethium"),
 "Promethium chunks must use a source available before the system edge")
check(Graph.reaches(techs,"razi-intergalactic-transceiver-signal","computer-research"),
 "A recipe that takes the part to make it is no source of a transceiver part")
check(not Graph.reaches(techs,"razi-intergalactic-transceiver-signal","a-scrap-research"),
 "A recycling recipe is no source of a transceiver part")
check(Graph.find_cycle(techs)==nil,
 "Transceiver part prerequisites must not create a technology cycle")
for _,id in ipairs({"razi-singularity-theory",
 "razi-singularity-test-fire",
 "razi-stable-intergalactic-singularity"}) do
 local t=techs[id]
 check(t.unit.count<=2100 and #t.unit.ingredients==7,
  "The opening transceiver research needs only the earlier seven stars")
 for _,part in ipairs(t.unit.ingredients) do
  check(part[1]~="promethium-science-pack",
   "Post-edge Promethium cannot unlock the edge")
 end
end
local prior=#techs["stellar-discovery-solar-system-edge"].prerequisites
m.data_final_fixes()
check(#techs["stellar-discovery-solar-system-edge"].prerequisites==prior,
 "Repeated data stages duplicated the signal gate")
local blocked,b=setup(true)
b.data_final_fixes()
check(not has(blocked["stellar-discovery-solar-system-edge"],
  "razi-intergalactic-transceiver-signal"),
  "Future-locked transceiver must not create a research loop")
local cyclic,c=setup(false,true)
c.data_final_fixes()
check(not has(cyclic["razi-intergalactic-transceiver-signal"],"foundation-research"),
 "A cyclic transceiver part prerequisite must be skipped")
check(Graph.find_cycle(cyclic)==nil,
 "Skipping a cyclic part prerequisite must keep the graph acyclic")
print("Transceiver arrival: research, physical activation, cycles passed")
