-- Krastorio 2 provides the standard loader tiers (Krastorio2/prototypes/buildings/loader.lua:31-50). Keep the AAI
-- tiers it does not have from Obsidiax, Foliax, IridescentIndustry and biological-machines-promethium-belts, and give
-- them power from the K2 loader of the same speed.
local M = {}

local duplicate_pairs = {
	{ "aai-wood-loader", "kr-loader" },
	{ "aai-loader", "kr-loader" },
	{ "aai-fast-loader", "kr-fast-loader" },
	{ "aai-express-loader", "kr-express-loader" },
	{ "aai-turbo-loader", "kr-advanced-loader" },
	{ "aai-kr-advanced-loader", "kr-advanced-loader" },
	{ "aai-hyper-loader", "kr-hyper-loader" },
	{ "aai-kr-superior-loader", "kr-superior-loader" },
}

local duplicate_names = {}
local k2_for = {}
for _, pair in ipairs(duplicate_pairs) do
	duplicate_names[pair[1]] = true
	k2_for[pair[1]] = pair[2]
end

local function set_hidden(prototype)
	if not prototype then
		return false
	end

	prototype.hidden = true
	prototype.hidden_in_factoriopedia = true
	return true
end

local function ingredient_is_item(ingredient)
	return ingredient.type == "item"
end

local function is_recycling(recipe)
	for _, category in ipairs(recipe.categories or {}) do
		if category == "recycling" then
			return true
		end
	end
	return false
end

local function copy_if_present(value)
	if value == nil then
		return nil
	end
	return table.deepcopy(value)
end

local function replace_ingredient(ingredients, index, replacement)
	local ingredient = ingredients[index]
	local existing
	for _, candidate in ipairs(ingredients) do
		if candidate ~= ingredient and ingredient_is_item(candidate) and candidate.name == replacement then
			existing = candidate
			break
		end
	end

	if existing then
		existing.amount = existing.amount + ingredient.amount
		table.remove(ingredients, index)
	else
		ingredient.name = replacement
	end
end

function M.data_final_fixes()
	local mode_setting = settings.startup and settings.startup["aai-loaders-mode"]
	if not mods["aai-loaders"] or not mode_setting or mode_setting.value ~= "expensive" then
		return
	end

	local loaders = data.raw["loader-1x1"] or {}
	local processed = {}
	for _, pair in ipairs(duplicate_pairs) do
		local name = pair[1]
		if loaders[name] and loaders[pair[2]] then
			processed[name] = true
			local loader = loaders[name]
			loader.next_upgrade = nil
			if set_hidden(loader) then
				log("razi-protocol: aai-loaders: hide loader-1x1 " .. name)
			end
			for _, type_name in ipairs({ "item", "recipe", "technology" }) do
				local prototype = data.raw[type_name] and data.raw[type_name][name]
				if set_hidden(prototype) then
					log("razi-protocol: aai-loaders: hide " .. type_name .. " " .. name)
				end
			end
		end
	end

	-- AAI and planet mods set upgrade links to these tiers (aai-loaders/prototypes/loader-sets/krastorio2.lua:39-40,81;
	-- lignumis/prototypes/compatibility/aai-loaders.lua:40; biological-machines-promethium-belts/prototypes/aai-compatibility.lua:35).
	for name, loader in pairs(loaders) do
		if not processed[name] and loader.next_upgrade and processed[loader.next_upgrade] then
			local old_upgrade = loader.next_upgrade
			loader.next_upgrade = nil
			log("razi-protocol: aai-loaders: " .. name .. " next_upgrade " .. old_upgrade .. " -> nil")
		end
	end

	-- These planet technologies require AAI's turbo loader, which is hidden with the standard tiers
	-- (IridescentIndustry/prototypes/logistics-5.lua:316; biological-machines-promethium-belts/prototypes/aai-compatibility.lua:8).
	for name, technology in pairs(data.raw.technology or {}) do
		local changed_effects = false
		if technology.effects then
			for index = #technology.effects, 1, -1 do
				local effect = technology.effects[index]
				if effect.type == "unlock-recipe" and processed[effect.recipe] then
					table.remove(technology.effects, index)
					changed_effects = true
				end
			end
		end
		if changed_effects then
			log("razi-protocol: aai-loaders: remove hidden loader unlocks from technology " .. name)
		end

		local changed_prerequisites = false
		if technology.prerequisites and not duplicate_names[name] then
			for index = #technology.prerequisites, 1, -1 do
				if processed[technology.prerequisites[index]] then
					table.remove(technology.prerequisites, index)
					changed_prerequisites = true
				end
			end
		end
		if changed_prerequisites then
			log("razi-protocol: aai-loaders: remove hidden loader prerequisites from technology " .. name)
		end
	end

	-- Promethium's recipe uses aai-turbo-loader; replace it with the advanced K2 loader and merge duplicate inputs
	-- (biological-machines-promethium-belts/prototypes/aai-compatibility.lua:15).
	for name, recipe in pairs(data.raw.recipe or {}) do
		if not duplicate_names[name] and not recipe.hidden and recipe.ingredients then
			for index = #recipe.ingredients, 1, -1 do
				local ingredient = recipe.ingredients[index]
				local replacement = ingredient_is_item(ingredient) and k2_for[ingredient.name]
				if replacement and processed[ingredient.name] and data.raw.item and data.raw.item[replacement] then
					local duplicate = ingredient.name
					replace_ingredient(recipe.ingredients, index, replacement)
					log("razi-protocol: aai-loaders: " .. name .. " uses " .. replacement .. " instead of " .. duplicate)
				end
			end
		end
	end

	-- Quality builds recycling recipes in data-updates, before this runs, so recycling a kept planet loader would return
	-- the hidden AAI tier it was made from (quality/data-updates.lua; aai-promethium-loader-recycling returns
	-- aai-turbo-loader). Return the K2 loader instead.
	for name, recipe in pairs(data.raw.recipe or {}) do
		local recycled = recipe.ingredients and recipe.ingredients[1]
		if is_recycling(recipe) and recipe.results and recycled and not processed[recycled.name] then
			for index = #recipe.results, 1, -1 do
				local result = recipe.results[index]
				local replacement = ingredient_is_item(result) and processed[result.name] and k2_for[result.name]
				if replacement and data.raw.item and data.raw.item[replacement] then
					local duplicate = result.name
					local existing
					for _, candidate in ipairs(recipe.results) do
						if candidate ~= result and ingredient_is_item(candidate) and candidate.name == replacement then
							existing = candidate
							break
						end
					end
					if existing then
						existing.amount = (existing.amount or 0) + (result.amount or 0)
						existing.extra_count_fraction = (existing.extra_count_fraction or 0) + (result.extra_count_fraction or 0)
						table.remove(recipe.results, index)
					else
						result.name = replacement
					end
					log("razi-protocol: aai-loaders: " .. name .. " returns " .. replacement .. " instead of " .. duplicate)
				end
			end
		end
	end

	-- AAI creates an optional heating field on its loaders; K2 defines the matching electrical values
	-- (aai-loaders/prototypes/phase-1/combined/loaders.lua:96; Krastorio2/prototypes/buildings/loader.lua:44-50).
	local k2_by_speed = {}
	local fastest_k2
	for _, name in ipairs({
		"kr-loader",
		"kr-fast-loader",
		"kr-express-loader",
		"kr-advanced-loader",
		"kr-hyper-loader",
		"kr-superior-loader",
	}) do
		local loader = loaders[name]
		if loader then
			k2_by_speed[loader.speed] = loader
			if not fastest_k2 or loader.speed > fastest_k2.speed then
				fastest_k2 = loader
			end
		end
	end

	for name, loader in pairs(loaders) do
		if name:find("^aai%-") and not loader.hidden then
			local twin = k2_by_speed[loader.speed]
			-- A tier faster than every K2 loader (Promethium Belts at the speed Razi pins, pinned_foreign_settings.lua)
			-- takes power from the fastest one.
			if not twin and fastest_k2 and loader.speed and loader.speed > fastest_k2.speed then
				twin = fastest_k2
			end
			if twin then
				loader.energy_source = copy_if_present(twin.energy_source)
				loader.energy_per_item = copy_if_present(twin.energy_per_item)
				loader.heating_energy = copy_if_present(twin.heating_energy)
				log("razi-protocol: aai-loaders: " .. name .. " takes power from " .. twin.name)
			else
				log("razi-protocol: aai-loaders: no Krastorio 2 loader of speed " .. tostring(loader.speed) .. " for " .. name)
			end
		end
	end
end

return M
