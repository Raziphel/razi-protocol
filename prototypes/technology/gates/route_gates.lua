-- A location is open once its technology is researched, but a platform flies there only over open neighbors. These
-- technologies did not require the neighbor that every route to their location passes (route_reconcile.lua), so the
-- player researched a destination and got "no path". Each now requires the technology that opens the neighbor.
local route_gates = {}

local Graph = require("__razi_lib__/lib/technology_graph")

local GATES = {
	-- The inner edge of the Vibrant belt is the only way to Fulgora, Cerys, Ribbonia and Khemia.
	{"planet-discovery-fulgora", "space-discovery-asteroid-belt"},
	-- Planetary Interdependence adds this one too, but it can be switched off.
	{"planet-discovery-ribbonia", "planet-discovery-fulgora"},
	{"planet-discovery-hyarion", "planet-discovery-arig"},
	{"planet-discovery-arcanyx", "planet-discovery-tenebris"},
	{"planet-discovery-carna", "planet-discovery-crucible"},
	{"black-hole-discovery", "stellar-discovery-solar-system-edge"},
	{"planet-discovery-nexus", "stellar-discovery-solar-system-edge"},
	{"planet-discovery-skewer-shattered", "bm-planet-discovery-shattered-planet"},
}

function route_gates.data_final_fixes()
	local technologies = data.raw.technology or {}
	for _, pair in ipairs(GATES) do
		if Graph.add_prerequisite(technologies, pair[1], pair[2]) then
			log("razi-protocol: " .. pair[1] .. " requires " .. pair[2] .. ", the way there passes it")
		end
	end
end

route_gates.gates = GATES

return route_gates
