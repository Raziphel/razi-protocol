local machine_prerequisites = {}

-- Technologies whose every unlocked recipe is made only in the electromagnetic
-- plant or cryogenic plant get that plant's technology as a prerequisite;
-- otherwise their unlock appears before the machine is available. The pass
-- skips the machine's own technology, prerequisite cycles, and technologies
-- that already inherit the machine technology as an ancestor.

local CATEGORY_MACHINES = {
	["electromagnetics"] = "electromagnetic-plant",
	["ferrum-fabrication"] = "electromagnetic-plant",
	["cryogenics"] = "cryogenic-plant",
}

local function recipe_machine(recipe)
	local categories = recipe.categories
	if categories == nil then
		categories = {recipe.category or "crafting"}
	end
	if #categories == 0 then
		return nil
	end

	local machine
	for _, category in ipairs(categories) do
		local category_machine = CATEGORY_MACHINES[category]
		if not category_machine or (machine and machine ~= category_machine) then
			return nil
		end
		machine = category_machine
	end

	return machine
end

local function technology_machine(technology, recipes)
	local machine
	local unlock_count = 0
	for _, effect in ipairs(technology.effects or {}) do
		if effect and effect.type == "unlock-recipe" then
			unlock_count = unlock_count + 1
			local recipe = effect.recipe and recipes[effect.recipe]
			local recipe_machine_name = recipe and recipe_machine(recipe)
			if not recipe_machine_name or (machine and machine ~= recipe_machine_name) then
				return nil
			end
			machine = recipe_machine_name
		end
	end

	if unlock_count == 0 then
		return nil
	end
	return machine
end

local function ancestor_cache_for(technologies)
	local cache = {}

	local function ancestors(technology_name)
		if cache[technology_name] then
			return cache[technology_name]
		end

		local found = {}
		local queue = {}
		local technology = technologies[technology_name]
		for _, prerequisite in ipairs(technology and technology.prerequisites or {}) do
			queue[#queue + 1] = prerequisite
		end

		local cursor = 1
		while cursor <= #queue do
			local prerequisite = queue[cursor]
			cursor = cursor + 1
			if not found[prerequisite] then
				found[prerequisite] = true
				local prerequisite_technology = technologies[prerequisite]
				for _, ancestor in ipairs(prerequisite_technology and prerequisite_technology.prerequisites or {}) do
					if not found[ancestor] then
						queue[#queue + 1] = ancestor
					end
				end
			end
		end

		cache[technology_name] = found
		return found
	end

	return ancestors, function()
		cache = {}
	end
end

function machine_prerequisites.data_final_fixes()
	local technologies = data.raw.technology or {}
	local recipes = data.raw.recipe or {}
	local technology_names = {}
	for name in pairs(technologies) do
		technology_names[#technology_names + 1] = name
	end
	table.sort(technology_names)

	local ancestors, clear_ancestor_cache = ancestor_cache_for(technologies)
	for _, technology_name in ipairs(technology_names) do
		local technology = technologies[technology_name]
		if not technology.hidden then
			local machine = technology_machine(technology, recipes)
			if machine and machine ~= technology_name and technologies[machine] then
				local technology_ancestors = ancestors(technology_name) or {}
				if not technology_ancestors[machine] then
					local machine_ancestors = ancestors(machine) or {}
					if machine_ancestors[technology_name] then
						log("razi-protocol: " .. technology_name .. " not made to require " .. machine .. ": that would create a prerequisite cycle")
					else
						technology.prerequisites = technology.prerequisites or {}
						table.insert(technology.prerequisites, machine)
						log("razi-protocol: " .. technology_name .. " requires " .. machine .. ": its recipes need that machine")
						clear_ancestor_cache()
					end
				end
			end
		end
	end
end

return machine_prerequisites
