-- One item per material. Some materials exist twice in this set of mods, under one name in the game, made from the
-- same raw material at the same stage; they do not stack together, so one chain cannot feed the other and the player
-- sees the same thing twice. Here every recipe, research trigger, mining result, loot and spoil result takes the item
-- of one mod instead of the other, and the retired item is hidden. A save keeps the retired item where it lies:
-- migrations/merged-materials.json. The fluids are merged in prototypes/compatibility/common/merges/fluids.lua.
--
-- All recipes of both mods stay and now make or use the same item. A furnace (the recycler, the 248k burner) picks its
-- recipe by the input, so a furnace recipe of the retired item next to one of the kept item would make the choice
-- arbitrary: such a recipe is hidden instead (the recycling of the retired item, its 248k burn recipe).
local items = {}

local function visible(prototype)
	return prototype and not prototype.hidden
end

local function hide(prototype)
	if prototype.hidden and prototype.hidden_in_factoriopedia then
		return false
	end
	prototype.hidden = true
	prototype.hidden_in_factoriopedia = true
	return true
end

-- The prototypes of every item type that the game reads in this set of mods.
local function find_item(name)
	for _, kind in ipairs({"item", "tool", "capsule", "module", "ammo", "item-with-entity-data", "rail-planner",
		"repair-tool", "gun", "armor", "selection-tool"}) do
		local prototype = data.raw[kind] and data.raw[kind][name]
		if prototype then
			return prototype
		end
	end
	return nil
end

local function categories_of(recipe)
	if type(recipe.categories) == "table" then
		return recipe.categories
	end
	return {recipe.category or "crafting"}
end

-- The item a recipe takes when it takes exactly one item and nothing else.
local function single_input(recipe)
	local ingredients = recipe.ingredients or {}
	if #ingredients ~= 1 then
		return nil
	end
	local entry = ingredients[1]
	if entry.type == "item" then
		return entry.name
	end
	return nil
end

local function furnace_categories()
	local categories = {}
	for _, furnace in pairs(data.raw.furnace or {}) do
		for _, category in pairs(furnace.crafting_categories or {}) do
			categories[category] = true
		end
	end
	return categories
end

-- Furnace recipes of a retired item that the kept item already has in the same category.
local function duplicate_furnace_recipes(renamed, protected, skip_rename)
	local furnaces = furnace_categories()
	local taken = {}
	for _, recipe in pairs(data.raw.recipe or {}) do
		local input = single_input(recipe)
		if input then
			for _, category in pairs(categories_of(recipe)) do
				if furnaces[category] then
					taken[category .. "\0" .. input] = true
				end
			end
		end
	end

	local duplicates = {}
	for name, recipe in pairs(data.raw.recipe or {}) do
		local new = renamed[single_input(recipe) or ""]
		if new and not (protected and protected[name]) and not (skip_rename and skip_rename[name]) then
			for _, category in pairs(categories_of(recipe)) do
				if furnaces[category] and taken[category .. "\0" .. new] then
					duplicates[name] = true
				end
			end
		end
	end
	return duplicates
end

items.duplicate_furnace_recipes = duplicate_furnace_recipes

local function rename_entries(entries, renamed)
	local changed = false
	for _, entry in pairs(entries or {}) do
		if type(entry) == "table" and entry.type == "item" and renamed[entry.name] then
			entry.name = renamed[entry.name]
			changed = true
		end
	end
	return changed
end

local function merge_duplicate_items(recipe_name, entries)
	if type(entries) ~= "table" then
		return
	end
	local seen, merged = {}, {}
	local write = 1
	for read = 1, #entries do
		local entry = entries[read]
		if type(entry) == "table" and entry.type == "item" then
			local first = seen[entry.name]
			if first then
				first.amount = (first.amount or 0) + (entry.amount or 0)
				if first.ignored_by_stats ~= nil or entry.ignored_by_stats ~= nil then
					first.ignored_by_stats = (first.ignored_by_stats or 0) + (entry.ignored_by_stats or 0)
				end
				merged[entry.name] = true
				entry = nil
			else
				seen[entry.name] = entry
			end
		end
		if entry ~= nil then
			entries[write] = entry
			write = write + 1
		end
	end
	for i = write, #entries do
		entries[i] = nil
	end
	if next(merged) then
		local names = {}
		for name in pairs(merged) do
			names[#names + 1] = name
		end
		table.sort(names)
		log("razi-protocol: merged duplicate ingredient " .. table.concat(names, ", ") .. " in recipe " .. recipe_name)
	end
end

-- An ItemIDFilter is a name or a table with the name.
local function rename_filter(holder, key, renamed)
	local value = holder[key]
	if type(value) == "string" and renamed[value] then
		holder[key] = renamed[value]
		return true
	end
	if type(value) == "table" and renamed[value.name] then
		value.name = renamed[value.name]
		return true
	end
	return false
end

-- Products of mining that name the item: result, results (entities, tiles, asteroid chunks) and loot.
local function rename_minable(prototype, renamed)
	local changed = false
	local minable = prototype.minable
	if type(minable) == "table" then
		if minable.result and renamed[minable.result] then
			minable.result = renamed[minable.result]
			changed = true
		end
		changed = rename_entries(minable.results, renamed) or changed
	end
	for _, loot in pairs(type(prototype.loot) == "table" and prototype.loot or {}) do
		if type(loot) == "table" then
			if renamed[loot.name] then
				loot.name = renamed[loot.name]
				changed = true
			end
			if renamed[loot.item] then
				loot.item = renamed[loot.item]
				changed = true
			end
		end
	end
	return changed
end

local function rename_item_links(prototype, renamed)
	local changed = false
	for _, key in ipairs({"burnt_result", "spoil_result"}) do
		if type(prototype[key]) == "string" and renamed[prototype[key]] then
			prototype[key] = renamed[prototype[key]]
			changed = true
		end
	end
	changed = rename_entries(prototype.rocket_launch_products, renamed) or changed
	return changed
end

local function rename_everywhere(renamed, skipped)
	local recipes, others = 0, 0
	for name, recipe in pairs(data.raw.recipe or {}) do
		if not skipped[name] then
			local ingredients_changed = rename_entries(recipe.ingredients, renamed)
			if ingredients_changed then
				merge_duplicate_items(name, recipe.ingredients)
			end
			local changed = ingredients_changed
			changed = rename_entries(recipe.results, renamed) or changed
			if recipe.main_product and renamed[recipe.main_product] then
				recipe.main_product = renamed[recipe.main_product]
				changed = true
			end
			if changed then
				recipes = recipes + 1
			end
		end
	end

	for _, technology in pairs(data.raw.technology or {}) do
		local trigger = technology.research_trigger
		if trigger and (trigger.type == "craft-item" or trigger.type == "send-item-to-orbit")
			and rename_filter(trigger, "item", renamed) then
			others = others + 1
		end
		for _, effect in pairs(technology.effects or {}) do
			if effect.type == "give-item" and rename_filter(effect, "item", renamed) then
				others = others + 1
			end
		end
	end

	for kind, prototypes in pairs(data.raw) do
		if kind ~= "recipe" and kind ~= "technology" then
			for _, prototype in pairs(prototypes) do
				if type(prototype) == "table" then
					local changed = rename_minable(prototype, renamed)
					changed = rename_item_links(prototype, renamed) or changed
					if changed then
						others = others + 1
					end
				end
			end
		end
	end

	return recipes, others
end

local function remove_unlocks(recipes)
	local removed = 0
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects
		if effects then
			for index = #effects, 1, -1 do
				local effect = effects[index]
				if effect.type == "unlock-recipe" and recipes[effect.recipe] then
					table.remove(effects, index)
					removed = removed + 1
				end
			end
		end
	end
	return removed
end

function items.data_final_fixes(list, skip_rename, protected)
	local renamed = {}
	for _, pair in ipairs(list) do
		if visible(find_item(pair.from)) and visible(find_item(pair.to)) then
			renamed[pair.from] = pair.to
		end
	end
	if not next(renamed) then
		return
	end

	local duplicates = duplicate_furnace_recipes(renamed, protected, skip_rename)
	local skipped = {}
	for name in pairs(skip_rename or {}) do
		skipped[name] = true
	end
	for name in pairs(duplicates) do
		skipped[name] = true
	end
	local recipes, others = rename_everywhere(renamed, skipped)

	local hidden = {}
	for name in pairs(duplicates) do
		if hide(data.raw.recipe[name]) then
			hidden[#hidden + 1] = name
		end
	end
	table.sort(hidden)
	local unlocks = remove_unlocks(duplicates)

	local olds = {}
	for old in pairs(renamed) do
		olds[#olds + 1] = old
	end
	table.sort(olds)
	for _, old in ipairs(olds) do
		hide(find_item(old))
		log("razi-protocol: " .. old .. " is " .. renamed[old] .. " now")
	end
	log("razi-protocol: merged items: " .. recipes .. " recipes and " .. others .. " other prototypes changed, "
		.. #hidden .. " duplicate furnace recipes hidden (" .. table.concat(hidden, ", ") .. "), " .. unlocks
		.. " unlocks removed")
end

return items
