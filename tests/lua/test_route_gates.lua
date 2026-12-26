-- Every location that is reached over one neighbor requires the technology of that neighbor.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local gates = require("prototypes.technology.gates.route_gates")

local function run(technologies)
	logs = {}
	rawset(_G, "data", {raw = {technology = technologies}})
	gates.data_final_fixes()
end

local function prerequisites(technologies, name)
	return table.concat(technologies[name].prerequisites or {}, ",")
end

local technologies = {
	["vibrant-discovery"] = {},
	["space-discovery-asteroid-belt"] = {prerequisites = {"vibrant-discovery"}},
	["planet-discovery-fulgora"] = {prerequisites = {"vibrant-discovery"}},
	["planet-discovery-arig"] = {},
	["planet-discovery-hyarion"] = {},
	["planet-discovery-crucible"] = {},
	["planet-discovery-carna"] = {},
}
run(technologies)
check(prerequisites(technologies, "planet-discovery-fulgora") == "vibrant-discovery,space-discovery-asteroid-belt",
	"Fulgora requires the belt survey and keeps its own prerequisites")
check(prerequisites(technologies, "planet-discovery-hyarion") == "planet-discovery-arig", "Hyarion requires Arig")
check(prerequisites(technologies, "planet-discovery-carna") == "planet-discovery-crucible", "Carna requires Crucible")
check(#logs == 3, "every change is logged")

run(technologies)
check(#logs == 0, "a second run changes nothing")

-- The neighbor behind the location itself would close a loop.
technologies = {
	["planet-discovery-fulgora"] = {},
	["space-discovery-asteroid-belt"] = {prerequisites = {"planet-discovery-fulgora"}},
}
run(technologies)
check(prerequisites(technologies, "planet-discovery-fulgora") == "", "no loop")

-- The same through a third technology.
technologies = {
	["planet-discovery-fulgora"] = {},
	["electromagnetic-science-pack"] = {prerequisites = {"planet-discovery-fulgora"}},
	["space-discovery-asteroid-belt"] = {prerequisites = {"electromagnetic-science-pack"}},
}
run(technologies)
check(prerequisites(technologies, "planet-discovery-fulgora") == "", "no loop through a third technology")

-- Every pair of the list, on its own.
local expected = {
	["planet-discovery-fulgora"] = "space-discovery-asteroid-belt",
	["planet-discovery-ribbonia"] = "planet-discovery-fulgora",
	["planet-discovery-hyarion"] = "planet-discovery-arig",
	["planet-discovery-arcanyx"] = "planet-discovery-tenebris",
	["planet-discovery-carna"] = "planet-discovery-crucible",
	["black-hole-discovery"] = "stellar-discovery-solar-system-edge",
	["planet-discovery-nexus"] = "stellar-discovery-solar-system-edge",
	["planet-discovery-skewer-shattered"] = "bm-planet-discovery-shattered-planet",
}
for goal, neighbor in pairs(expected) do
	technologies = {[goal] = {}, [neighbor] = {}}
	run(technologies)
	check(prerequisites(technologies, goal) == neighbor, goal .. " requires " .. neighbor)
end
check(#gates.gates == 8, "the list has only the checked pairs")

-- Without the optional mod of the neighbor nothing changes.
technologies = {["planet-discovery-carna"] = {}}
run(technologies)
check(prerequisites(technologies, "planet-discovery-carna") == "" and #logs == 0, "no neighbor, no change")
