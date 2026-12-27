-- Research that needs promethium science waits for the way to make it. Before the edge of the system the science comes from
-- the Foliax promethium research and the Krastorio 2 quantum computer, so both are prerequisites. Beyond the edge
-- the promethium-science-pack technology is enough.
-- Technologies with fewer ancestors go first, so a child that inherits the path from its parent gets no links of its own.
local helpers = require("prototypes.fixes.common.sanity_helpers")
local technology_has_ingredient = helpers.technology_has_ingredient
local Graph = require("__razi_lib__/lib/technology_graph")

local promethium_prerequisites = {}
local promethium_pack = "promethium-science-pack"
local foliax_source = "foliax-promethium-five"
local quantum_computer = "kr-quantum-computer"

local function technologies()
	return data.raw.technology or {}
end

local function ancestor_count(technology_set, name)
	local seen, pending = {}, {}
	for _, prerequisite in ipairs(technology_set[name].prerequisites or {}) do
		pending[#pending + 1] = prerequisite
	end
	while #pending > 0 do
		local ancestor = pending[#pending]
		pending[#pending] = nil
		if not seen[ancestor] then
			seen[ancestor] = true
			for _, prerequisite in ipairs(technology_set[ancestor] and technology_set[ancestor].prerequisites or {}) do
				pending[#pending + 1] = prerequisite
			end
		end
	end
	local count = 0
	for _ in pairs(seen) do count = count + 1 end
	return count
end

local function has_promethium_path(technology_set, name)
	return Graph.reaches(technology_set, name, promethium_pack)
		or (Graph.reaches(technology_set, name, foliax_source)
			and Graph.reaches(technology_set, name, quantum_computer))
end

local function visible(technology_set, name)
	local technology = technology_set[name]
	return technology and not technology.hidden and technology.enabled ~= false
end

local function needs_promethium(name, technology)
	if technology_has_ingredient(name, promethium_pack) then return true end
	local trigger = technology.research_trigger
	local item = trigger and (type(trigger.item) == "table" and trigger.item.name or trigger.item)
	return item == promethium_pack
end

local function add_prerequisite(technology_set, name, prerequisite, science_name)
	if Graph.reaches(technology_set, name, prerequisite) then return end
	if Graph.reaches(technology_set, prerequisite, name) then
		log("razi-protocol: " .. name .. " costs " .. science_name .. ", but " .. prerequisite .. " would make a cycle")
		return
	end
	if Graph.add_prerequisite(technology_set, name, prerequisite) then
		log("razi-protocol: " .. name .. " now needs " .. prerequisite)
	end
end

local function add_galvanization(technology_set)
	if not visible(technology_set, "galvanization-science-pack") then
		log("razi-protocol: galvanization-science-pack is not available, antimatter research keeps its prerequisites")
		return
	end

	for _, name in ipairs({"kr-antimatter-reactor", "kr-antimatter-ammo", "kr-antimatter-reactor-equipment"}) do
		if technology_has_ingredient(name, "galvanization-science-pack") then
			add_prerequisite(technology_set, name, "galvanization-science-pack", "galvanization science")
		end
	end
end

local function add_promethium_sources(technology_set)
	for _, name in ipairs({foliax_source, quantum_computer}) do
		if not visible(technology_set, name) then
			log("razi-protocol: " .. name .. " is not available, promethium science prerequisites are unchanged")
			return
		end
	end

	local candidates = {}
	for name in pairs(technology_set) do
		if name ~= promethium_pack and visible(technology_set, name)
			and needs_promethium(name, technology_set[name]) then
			candidates[#candidates + 1] = {name = name, ancestor_count = ancestor_count(technology_set, name)}
		end
	end
	table.sort(candidates, function(left, right)
		if left.ancestor_count ~= right.ancestor_count then return left.ancestor_count < right.ancestor_count end
		return left.name < right.name
	end)

	for _, candidate in ipairs(candidates) do
		local name = candidate.name
		if not has_promethium_path(technology_set, name) then
			add_prerequisite(technology_set, name, foliax_source, "promethium science")
			add_prerequisite(technology_set, name, quantum_computer, "promethium science")
		end
	end
end

function promethium_prerequisites.data_final_fixes()
	local technology_set = technologies()
	add_galvanization(technology_set)
	add_promethium_sources(technology_set)
end

return promethium_prerequisites
