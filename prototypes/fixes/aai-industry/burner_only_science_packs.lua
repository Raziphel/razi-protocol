-- AAI Industry 0.7.5 removes "crafting" from every recipe with "science-pack" in its name and leaves "burner-crafting"
-- when nothing else is left (data-final-fixes.lua:61-71), so that packs are not crafted by hand. Bellicos and Aegis
-- 0.4.12 gives space-logistic-science-pack only "crafting" and gravity <= 0.1 (prototypes/recipes/
-- recipes-science-pack.lua:7), and Muluna 2.9.16 needs oxygen >= 1 for burner machines (data-final-fixes.lua:335-337),
-- so no machine can make the pack anywhere. A pack that no burner-crafting machine can make on any surface where the
-- recipe works gets "advanced-crafting" next to "burner-crafting": assemblers, still not hands.
local burner_only_science_packs = {}

local BURNER_CATEGORY = "burner-crafting"
local ADDED_CATEGORY = "advanced-crafting"
local MACHINE_TYPES = {"assembling-machine", "furnace"}

local function property_values(properties)
	local values = {}
	for name, property in pairs(data.raw["surface-property"] or {}) do
		values[name] = property.default_value or 0
	end
	for name, value in pairs(properties or {}) do
		values[name] = value
	end
	return values
end

local function surfaces()
	local list = {}
	for _, kind in ipairs({"planet", "surface"}) do
		for _, prototype in pairs(data.raw[kind] or {}) do
			list[#list + 1] = property_values(prototype.surface_properties)
		end
	end
	return list
end

local function allows(conditions, values)
	for _, condition in ipairs(conditions or {}) do
		local value = values[condition.property] or 0
		if (condition.min and value < condition.min) or (condition.max and value > condition.max) then
			return false
		end
	end
	return true
end

local function burner_machines()
	local machines = {}
	for _, machine_type in ipairs(MACHINE_TYPES) do
		for _, machine in pairs(data.raw[machine_type] or {}) do
			for _, category in ipairs(machine.crafting_categories or {}) do
				if category == BURNER_CATEGORY then
					machines[#machines + 1] = machine
					break
				end
			end
		end
	end
	return machines
end

local function can_be_made(recipe, all_surfaces, machines)
	for _, values in ipairs(all_surfaces) do
		if allows(recipe.surface_conditions, values) then
			for _, machine in ipairs(machines) do
				if allows(machine.surface_conditions, values) then
					return true
				end
			end
		end
	end
	return false
end

function burner_only_science_packs.data_final_fixes()
	if not (mods and mods["aai-industry"]) then
		return
	end

	local all_surfaces = surfaces()
	local machines = burner_machines()
	for name, recipe in pairs(data.raw.recipe or {}) do
		local categories = recipe.categories
		if name:find("science-pack", 1, true) and type(categories) == "table" and #categories == 1
			and categories[1] == BURNER_CATEGORY and not can_be_made(recipe, all_surfaces, machines) then
			recipe.categories = {BURNER_CATEGORY, ADDED_CATEGORY}
			log("razi-protocol: " .. name .. " gets " .. ADDED_CATEGORY .. ": no " .. BURNER_CATEGORY
				.. " machine can make it where the recipe works")
		end
	end
end

return burner_only_science_packs
