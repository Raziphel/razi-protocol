-- One item per material. Some materials exist twice in this set of mods, under one name in the game, made from the
-- same raw material at the same stage; they do not stack together, so one chain cannot feed the other and the player
-- sees the same thing twice. Here every recipe, research trigger, mining result, loot and spoil result takes the item
-- of one mod instead of the other, and the retired item is hidden. A save keeps the retired item where it lies:
-- migrations/merged-materials.json. The fluids are merged in prototypes/compatibility/Krastorio2-spaced-out/shared_fluids.lua.
--
-- All recipes of both mods stay and now make or use the same item. A furnace (the recycler, the 248k burner) picks its
-- recipe by the input, so a furnace recipe of the retired item next to one of the kept item would make the choice
-- arbitrary: such a recipe is hidden instead (the recycling of the retired item, its 248k burn recipe).
local shared_items = {}

-- Retired item -> the item that replaces it.
local merged = {
	-- 248k-Redux el_ceramic (prototypes/electronic/el_materials.lua:43): stone and steam (el_recipes.lua:1412,
	-- scripts/krastorio2/data-final-fixes.lua:310) or crushed stone (fi_recipes.lua:1616), for el_ALK. Skewer Vesta
	-- ceramic (prototypes/item.lua:246): sand and steam (recipes.lua:506), for the Vesta foundation and mesh.
	["el_ceramic"] = "ceramic",
	-- 248k-Redux fi_crushed_stone (prototypes/fission/fi_crushed.lua:73): one stone to two (fi_recipes.lua:594).
	-- Muluna stone-crushed (prototypes/item/intermediate-items.lua:58): from regolith and two stone to three
	-- (prototypes/recipe/crusher-recipes.lua:158).
	["fi_crushed_stone"] = "stone-crushed",
	-- Skewer Shattered ske_graphite (prototypes/item.lua:341): two coal and two carbon to two (recipes.lua:844), for
	-- the promethium plate and the high density structure. PlanetAthos graphite (prototypes/graphite.lua:5): four
	-- carbon to one, also made by bzcarbon from flake graphite.
	["ske_graphite"] = "graphite",
}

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
local function duplicate_furnace_recipes(renamed)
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
		if new then
			for _, category in pairs(categories_of(recipe)) do
				if furnaces[category] and taken[category .. "\0" .. new] then
					duplicates[name] = true
				end
			end
		end
	end
	return duplicates
end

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
		if type(loot) == "table" and renamed[loot.item] then
			loot.item = renamed[loot.item]
			changed = true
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
			local changed = rename_entries(recipe.ingredients, renamed)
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

function shared_items.data_final_fixes()
	local renamed = {}
	for old, new in pairs(merged) do
		if visible(find_item(old)) and visible(find_item(new)) then
			renamed[old] = new
		end
	end
	if not next(renamed) then
		return
	end

	local skipped = duplicate_furnace_recipes(renamed)
	local recipes, others = rename_everywhere(renamed, skipped)

	local hidden = {}
	for name in pairs(skipped) do
		if hide(data.raw.recipe[name]) then
			hidden[#hidden + 1] = name
		end
	end
	table.sort(hidden)
	local unlocks = remove_unlocks(skipped)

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

return shared_items
