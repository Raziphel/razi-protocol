---@diagnostic disable: missing-fields, assign-type-mismatch
package.path="./?.lua;./?/init.lua;"..package.path

local function check(ok,message)
  if not ok then error(message,2) end
end

storage={}
prototypes={space_location={},space_connection={}}
local names={
  "solar-system-edge","nexus","skewer_shattered_planet",
  "skewer_lost_beyond","oort-cloud","sol"
}
for _,name in ipairs(names) do
  prototypes.space_location[name]={name=name,hidden=false,
    localised_name={"",name}}
end
prototypes.space_connection={
  edge_nexus={from="solar-system-edge",to="nexus"},
  edge_skewer={from="solar-system-edge",to="skewer_shattered_planet"},
  skewer_lost={from="skewer_shattered_planet",to="skewer_lost_beyond"},
  nexus_oort={from="nexus",to="oort-cloud"},
  oort_sol={from="oort-cloud",to="sol"}
}

local expedition=require("scripts.convergence.deep_space_expedition")
local targets,available=expedition.targets()
check(available,"The connected Deep Space chart should be available")
local included={}
for _,target in ipairs(targets) do included[target.id]=true end
for _,name in ipairs({"oort-cloud","sol","skewer_lost_beyond"}) do
  check(prototypes.space_location[name] and not included[name],
    "An excluded location must not become a required target: "..name)
end
check(included["skewer_shattered_planet"],
  "The connected optional Skewer destination should remain a target")

print("Deep Space expedition targets: excluded far arms are not required")
