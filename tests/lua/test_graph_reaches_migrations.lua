---@diagnostic disable: undefined-field
package.path="./?.lua;./?/init.lua;"..package.path

local function check(ok,message)
  if not ok then error(message,2) end
end

local Graph=require("__razi_lib__/lib/technology_graph")
local technologies={
  start={prerequisites={"middle"}},
  middle={prerequisites={"root","branch"}},
  branch={prerequisites={"middle"}},
  root={prerequisites={"missing"}}
}
check(Graph.reaches(technologies,"start","root"),
  "the shared traversal must find a transitive prerequisite")
check(Graph.reaches(technologies,"start","start"),
  "a technology reaches itself")
check(not Graph.reaches(technologies,"start","absent"),
  "a missing target is unreachable")
check(not Graph.reaches(technologies,nil,"root"),
  "a missing start is unreachable")

local migrated={
  "prototypes/technology/gates/seven_system_gates.lua",
  "prototypes/technology/gates/campaign_weave.lua",
  "prototypes/technology/gates/regional_research_bridges.lua",
  "prototypes/compatibility/248k-Redux/chapter_gates.lua",
  "prototypes/compatibility/slp-dyson-sphere-reworked-fork/calidus_dyson.lua",
  "prototypes/technology/endgame/deep_space_arrival.lua",
  "prototypes/world/systems/optional_planets.lua",
  "prototypes/fixes/common/hidden_prerequisites.lua",
  "prototypes/industry/cards/deep_space_nexus_gate.lua",
  "prototypes/world/systems/community_expansions.lua",
  "prototypes/world/systems/abacayba_integration.lua",
  "prototypes/compatibility/aai-signal-transmission/aai_signal_partnerships.lua",
  "prototypes/technology/gates/aquilo_breakthroughs.lua",
  "prototypes/technology/gates/planet_arrival_pacing.lua",
  "prototypes/compatibility/248k-Redux/white_hole.lua",
  "prototypes/compatibility/bzcarbon/graphite_from_coke.lua",
  "prototypes/industry/components/network_components.lua",
  "prototypes/technology/gates/galactic_mod_research.lua",
  "prototypes/technology/gates/distributed_industry.lua"
}
for _,path in ipairs(migrated) do
  local file=assert(io.open(path,"r"))
  local source=file:read("*a")
  file:close()
  check(source:find("Graph%.reaches%s*%(") or source:find("Graph%.add_prerequisite%s*%("),
    path.." must use the shared technology graph")
  for _,helper in ipairs({"reaches","depends_on","ancestor","add_gate",
    "add_prerequisite","depends","reachable","has_prerequisite","needs"}) do
    check(not source:find("local function "..helper.."(",1,true),
      path.." still defines a local "..helper.." traversal")
    check(not source:find("if "..helper.."(",1,true),
      path.." still has a recursive "..helper.." traversal")
  end
end

print("Technology graph reaches migrations passed")
