-- Nexus registers omega as a default module category in data-updates.lua:50-51. Keep it for machines,
-- but exclude it from ordinary recipes processed by Module Category Defaults.
local omega_recipes = {}

local OMEGA = "omega"
local wrapped_defaults

---@param values table|nil
---@param wanted string
local function contains(values, wanted)
	for _, value in pairs(values or {}) do
		if value == wanted then return true end
	end
	return false
end

---@param values table
---@param category string
---@return number
local function remove_category(values, category)
	local removed = 0
	for index = #values, 1, -1 do
		if values[index] == category then
			table.remove(values, index)
			removed = removed + 1
		end
	end
	return removed
end

---@param categories table|nil
---@param mask table
---@return boolean
local function has_only_default_categories(categories, mask)
	local has_default = false
	for _, category in pairs(categories or {}) do
		if category ~= OMEGA then
			if not mask[category] then return false end
			has_default = true
		end
	end
	return has_default
end

---@param categories table|nil
---@return table
local function copy_with_omega(categories)
	local result = {}
	for _, category in ipairs(categories or {}) do
		if category ~= OMEGA and not contains(result, category) then
			result[#result + 1] = category
		end
	end
	result[#result + 1] = OMEGA
	return result
end

---@param left table
---@param right table
---@return boolean
local function same_categories(left, right)
	if #left ~= #right then return false end
	for index, category in ipairs(left) do
		if right[index] ~= category then return false end
	end
	return true
end

function omega_recipes.data_updates()
	local defaults = rawget(_G, "ModuleCategoryDefaults")
	if not (mods and mods.Nexus and mods["module-category-defaults"] and data and data.raw
		and data.raw["module-category"] and data.raw["module-category"][OMEGA]
		and type(defaults) == "table" and type(defaults.process_recipe_prototypes) == "function"
		and type(defaults.restricted_categories) == "table") then
		return
	end
	if wrapped_defaults == defaults then return end

	local original = defaults.process_recipe_prototypes
	defaults.process_recipe_prototypes = function(...)
		local recipe_defaults = defaults.recipe_default_categories
		if type(recipe_defaults) ~= "table" then
			return original(...)
		end

		local removed = remove_category(recipe_defaults, OMEGA)
		if removed > 0 then
			log("razi-protocol: removed omega from Module Category Defaults recipe categories")
		end
		if not contains(defaults.restricted_categories, OMEGA) then
			defaults.restricted_categories[#defaults.restricted_categories + 1] = OMEGA
			log("razi-protocol: restricted omega from Module Category Defaults recipe detection")
		end

		local dynamic = settings and settings.startup and settings.startup["module-category-defaults-dynamic"]
			and settings.startup["module-category-defaults-dynamic"].value
		local pending = {}
		if dynamic then
			local processed = defaults.processed_prototypes and defaults.processed_prototypes.recipe or {}
			local excluded = defaults.excluded_prototypes and defaults.excluded_prototypes.recipe or {}
			for name, recipe in pairs(data.raw.recipe or {}) do
				if contains(recipe.allowed_module_categories, OMEGA) and not processed[name] and not excluded[name] then
					pending[name] = true
				end
			end
		end

		original(...)

		if dynamic then
			local mask = defaults.default_module_category_mask and defaults.default_module_category_mask.recipe or {}
			if next(mask) then
				for name in pairs(pending) do
					local recipe = (data.raw.recipe or {})[name]
					if recipe and has_only_default_categories(recipe.allowed_module_categories, mask) then
						local wanted = copy_with_omega(recipe_defaults)
						if not same_categories(recipe.allowed_module_categories or {}, wanted) then
							recipe.allowed_module_categories = wanted
							log("razi-protocol: kept omega on recipe " .. name .. " with its authored module categories")
						end
					end
				end
			end
		end
	end
	wrapped_defaults = defaults
end

return omega_recipes
