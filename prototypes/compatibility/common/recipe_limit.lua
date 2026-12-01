local M = {}

local function note(message)
	if log then
		log("razi-protocol: recipe limit: " .. message)
	end
end

local function has_category(recipe, category)
	if recipe.category == category then
		return true
	end
	for _, value in ipairs(recipe.categories or {}) do
		if value == category then
			return true
		end
	end
	return false
end

local function source_ingredient(recipe)
	local source_name
	local source_index
	for index, ingredient in ipairs(recipe.ingredients or {}) do
		if ingredient.type == nil or ingredient.type == "item" then
			local name = ingredient.name or ingredient.ingredient
			if not name or source_name then
				return nil
			end
			source_name = name
			source_index = index
		end
	end
	return source_name, source_index
end

local function item_prototype(source)
	local item_types = defines and defines.prototypes and defines.prototypes.item or {}
	for type_name in pairs(item_types) do
		local prototypes = data.raw[type_name]
		local prototype = prototypes and prototypes[source]
		if prototype then
			return prototype
		end
	end
end

local function has_flag(prototype, wanted)
	for _, flag in ipairs(prototype.flags or {}) do
		if flag == wanted then
			return true
		end
	end
	return false
end

local function ends_with(value, suffix)
	return value:sub(-#suffix) == suffix
end

local function generator_for(name, recipe, source)
	if has_category(recipe, "foliax-recycling") and name:find("-arcane-infusion-", 1, true) then
		return "foliax"
	end
	if has_category(recipe, "crapapult") and (not recipe.results or #recipe.results == 0) then
		return "yeet"
	end
	if has_category(recipe, "macerating") and ends_with(name, "-macerating") then
		return "macerating"
	end
	if has_category(recipe, "recycling") and recipe.results and #recipe.results == 1 then
		local result = recipe.results[1]
		if (result.type == nil or result.type == "item") and (result.name or result.result) == source then
			return "recycling"
		end
	end
	if has_category(recipe, "panglia_crushing") then
		return "panglia"
	end
	if has_category(recipe, "kr-void-crushing") then
		return "void_crushing"
	end
	if has_category(recipe, "fu_burner_category") then
		return "fu_burn"
	end
end

local function family_source(source)
	return string.find(source, "^ei%-emt%-fuel_")
		or string.find(source, "^trashsteroid%-shield%-")
		or string.find(source, "^overclocked%-")
end

local function is_duplicate(entry, by_generator)
	if string.find(entry.name, entry.source, 1, true) then
		return false
	end
	for _, other in ipairs(by_generator[entry.generator][entry.source]) do
		if other.name ~= entry.name and string.find(other.name, entry.source, 1, true) then
			return true
		end
	end
	return false
end

local function removal_rule(entry, by_generator)
	if entry.item.parameter == true or entry.source == "item-unknown" then
		return "parameter"
	end
	if has_flag(entry.item, "only-in-cursor") then
		return "cursor"
	end
	if family_source(entry.source) then
		return "families"
	end
	if entry.generator == "foliax" and ends_with(entry.source, "-barrel") then
		local fluid_name = entry.source:sub(1, -#"-barrel" - 1)
		if data.raw.fluid and data.raw.fluid[fluid_name] then
			return "barrels"
		end
	end
	if is_duplicate(entry, by_generator) then
		return "duplicates"
	end
end

local function merge_infusion_groups(generator_recipes, removed, recipes, qualities)
	local groups = {}
	for _, entry in ipairs(generator_recipes) do
		if entry.generator == "foliax" and not removed[entry.name] then
			local group_name, quality_name = entry.name:match("^(.*)%-arcane%-infusion%-(.+)$")
			local quality = quality_name and qualities[quality_name]
			if quality and type(quality.level) == "number" then
				groups[group_name] = groups[group_name] or {}
				groups[group_name][#groups[group_name] + 1] = {
					entry = entry,
					quality = quality_name,
					level = quality.level,
				}
			end
		end
	end

	local merged_recipes = 0
	local merged_groups = 0
	for group_name, group in pairs(groups) do
		if #group > 1 then
			local lowest = group[1]
			local highest = group[1]
			local total_energy = 0
			for _, member in ipairs(group) do
				if member.level < lowest.level then
					lowest = member
				end
				if member.level > highest.level then
					highest = member
				end
				total_energy = total_energy + (member.entry.recipe.energy_required or 0.5)
			end

			local kept_name = group_name .. "-arcane-infusion-" .. lowest.quality
			local kept_recipe = recipes[kept_name]
			if kept_recipe then
				local ingredient = kept_recipe.ingredients[lowest.entry.ingredient_index]
				ingredient.quality_min = lowest.quality
				ingredient.quality_max = highest.quality
				kept_recipe.energy_required = total_energy / #group
				for _, member in ipairs(group) do
					if member.entry.name ~= kept_name then
						removed[member.entry.name] = true
						merged_recipes = merged_recipes + 1
					end
				end
				merged_groups = merged_groups + 1
			end
		end
	end
	return merged_recipes, merged_groups
end

function M.data_final_fixes()
	if not (data and data.raw and data.raw.recipe) then
		return
	end

	local recipes = data.raw.recipe
	local generator_recipes = {}
	local by_generator = {}
	for name, recipe in pairs(recipes) do
		local source, ingredient_index = source_ingredient(recipe)
		if source then
			local generator = generator_for(name, recipe, source)
			local item = generator and item_prototype(source)
			if item then
				local entry = {
					name = name,
					recipe = recipe,
					generator = generator,
					source = source,
					ingredient_index = ingredient_index,
					item = item,
				}
				generator_recipes[#generator_recipes + 1] = entry
				by_generator[generator] = by_generator[generator] or {}
				by_generator[generator][source] = by_generator[generator][source] or {}
				local siblings = by_generator[generator][source]
				siblings[#siblings + 1] = entry
			end
		end
	end

	local removed = {}
	local counts = {parameter = 0, cursor = 0, families = 0, barrels = 0, duplicates = 0}
	for _, entry in ipairs(generator_recipes) do
		local rule = removal_rule(entry, by_generator)
		if rule then
			removed[entry.name] = true
			counts[rule] = counts[rule] + 1
		end
	end

	local descriptions = {
		parameter = "generator recipes of parameter items",
		cursor = "generator recipes of cursor-only items",
		families = "generator recipes of excluded families",
		barrels = "generator recipes from fluid barrels",
		duplicates = "duplicate generator recipes",
	}
	for _, rule in ipairs({"parameter", "cursor", "families", "barrels", "duplicates"}) do
		if counts[rule] > 0 then
			note("removed " .. counts[rule] .. " " .. descriptions[rule])
		end
	end

	local merged_recipes, merged_groups = merge_infusion_groups(
		generator_recipes, removed, recipes, data.raw.quality or {})
	if merged_recipes > 0 then
		note("merged " .. merged_recipes .. " arcane infusion recipes into " .. merged_groups)
	end

	for name in pairs(removed) do
		recipes[name] = nil
	end

	local removed_effects = 0
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects or {}
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect and effect.recipe and removed[effect.recipe] then
				table.remove(effects, index)
				removed_effects = removed_effects + 1
			end
		end
	end
	if removed_effects > 0 then
		note("removed " .. removed_effects .. " technology effects of removed recipes")
	end
end

return M
