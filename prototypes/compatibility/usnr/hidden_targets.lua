-- USNR creates a synthesis recipe for every non-hidden item in data-final-fixes.lua:293-320 (`not item.hidden`).
-- Razi loads after USNR; its recommended Abacayba dependency itself requires `usnr`.
-- Later-hidden AAI loaders, extra assembling-machine-4 buildings, and Tenebris copies outside KEEP therefore still get
-- USNR recipes, including copies whose item stays visible while Razi hides only their own recipe.
-- Remove targets when the item is hidden, or when its own recipe is hidden or locked and no other recipe makes it.
-- Items without a same-named recipe, such as ores, mined resources, or script-created items, remain synthesizable,
-- except for service items that Aperture Control must not make.
local M = {}

local prefix = "usnr_aperture_control_"
local category = "usnr_aperture_control_category"

-- Items that no recipe of their mods makes (2026-12-03 dump): infinity-glyph is an infinity pipe of Khemia
-- (glyphs/infinity-glyph-script.lua); transfer-zone, lex-railgun and flying-saucer-laser-ammo have no recipe either.
-- Only Aperture Control made them; it must not.
local SERVICE_ITEMS = {
	["infinity-glyph"] = true,
	["transfer-zone"] = true,
	["lex-railgun"] = true,
	["flying-saucer-laser-ammo"] = true,
}

local function note(message)
	if log then
		log("razi-protocol: usnr: " .. message)
	end
end

local function has_prefix(value, wanted)
	return value:sub(1, #wanted) == wanted
end

local function has_category(recipe)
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

local function item_prototype(name)
	local item_types = defines and defines.prototypes and defines.prototypes.item or {}
	for type_name in pairs(item_types) do
		local prototypes = data.raw[type_name]
		local prototype = prototypes and prototypes[name]
		if prototype then
			return prototype
		end
	end
end

local function same_value(left, right)
	if type(left) ~= type(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not same_value(value, right[key]) then
			return false
		end
	end
	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end
	return true
end

local function product_of(recipe)
	if type(recipe.main_product) == "string" then
		return recipe.main_product
	end
	local results = recipe.results or {}
	if #results == 1 then
		return results[1].name or results[1].result
	end
	if #results == 0 and type(recipe.result) == "string" then
		return recipe.result
	end
	return nil
end

local function unlocks_for(recipe_name)
	local technologies = {}
	for technology_name, technology in pairs(data.raw.technology or {}) do
		for _, effect in ipairs(technology.effects or {}) do
			if effect.type == "unlock-recipe" and effect.recipe == recipe_name then
				technologies[#technologies + 1] = technology_name
			end
		end
	end
	table.sort(technologies)
	return technologies
end

local function equivalent_recipes(left, right, left_unlocks, right_unlocks)
	return same_value(left.ingredients or {}, right.ingredients or {})
		and same_value(left.results or {}, right.results or {})
		and left.energy_required == right.energy_required
		and same_value(left_unlocks, right_unlocks)
end

local function remove_duplicate_recipes(recipes, names)
	local removed = {}
	for _, name in ipairs(names) do
		if recipes[name] then
			recipes[name] = nil
			removed[name] = true
		end
	end
	local removed_effects = 0
	local fixed_recipes = 0
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects or {}
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect and removed[effect.recipe]
				and (effect.type == "unlock-recipe" or effect.type == "change-recipe-productivity") then
				table.remove(effects, index)
				removed_effects = removed_effects + 1
			end
		end
	end
	for kind, prototypes in pairs(data.raw) do
		if kind ~= "recipe" then
			for _, prototype in pairs(prototypes) do
				if type(prototype) == "table" and removed[prototype.fixed_recipe] then
					prototype.fixed_recipe = nil
					fixed_recipes = fixed_recipes + 1
				end
			end
		end
	end
	return removed_effects, fixed_recipes
end

local function remove_duplicate_groups(recipes)
	-- USNR's data-final-fixes.lua:340-386 names generated recipes from recipe_prefix .. item_name and gives them the item
	-- as main_product. After a merge, equivalent recipes for the old and kept names compete for the same product.
	local groups = {}
	for name, recipe in pairs(recipes) do
		if has_prefix(name, prefix) and has_category(recipe) then
			local product = product_of(recipe)
			if product then
				groups[product] = groups[product] or {}
				groups[product][#groups[product] + 1] = name
			end
		end
	end

	local removed_count = 0
	local warning_count = 0
	local products = {}
	for product in pairs(groups) do
		products[#products + 1] = product
	end
	table.sort(products)
	for _, product in ipairs(products) do
		local names = groups[product] or {}
		if #names > 1 then
			table.sort(names)
			local preferred = prefix .. product
			local kept = recipes[preferred] and preferred or names[1]
			if kept then
				local kept_recipe = recipes[kept]
				local kept_unlocks = unlocks_for(kept)
				local identical = true
				for _, name in ipairs(names) do
					if name ~= kept then
						if not equivalent_recipes(kept_recipe, recipes[name], kept_unlocks, unlocks_for(name)) then
							identical = false
							break
						end
					end
				end
				if identical then
					local duplicates = {}
					for _, name in ipairs(names) do
						if name ~= kept then
							duplicates[#duplicates + 1] = name
						end
					end
					local effects, fixed = remove_duplicate_recipes(recipes, duplicates)
					removed_count = removed_count + #duplicates
					note("removed " .. #duplicates .. " duplicate recipes for " .. product .. "; removed " .. effects
						.. " effects and " .. fixed .. " fixed recipes")
				else
					warning_count = warning_count + 1
					if log then
						log("razi-protocol: warning: usnr recipes for " .. product .. " differ: " .. table.concat(names, ", "))
					end
				end
			end
		end
	end
	return removed_count, warning_count
end

function M.data_final_fixes()
	if not (mods and mods["usnr"] and data and data.raw and data.raw.recipe) then
		return
	end

	local recipes = data.raw.recipe
	local unlocked = {}
	for _, technology in pairs(data.raw.technology or {}) do
		for _, effect in ipairs(technology.effects or {}) do
			if effect.type == "unlock-recipe" and type(effect.recipe) == "string" then
				unlocked[effect.recipe] = true
			end
		end
	end

	local function available(name)
		local recipe = recipes[name]
		return recipe ~= nil and recipe.hidden ~= true and (recipe.enabled ~= false or unlocked[name])
	end

	local makers = {}
	for name, recipe in pairs(recipes) do
		if not has_prefix(name, prefix) then
			for _, result in ipairs(recipe.results or {}) do
				local result_name = result.name or result.result
				if (result.type == nil or result.type == "item") and type(result_name) == "string" then
					makers[result_name] = makers[result_name] or {}
					makers[result_name][#makers[result_name] + 1] = name
				end
			end
		end
	end

	local target_names = {}
	for name, recipe in pairs(recipes) do
		if has_prefix(name, prefix) and has_category(recipe) and type(recipe.main_product) == "string" then
			target_names[#target_names + 1] = name
		end
	end
	table.sort(target_names)

	local removed = {}
	local hidden_items = 0
	local unavailable_targets = 0
	local service_items = 0
	for _, name in ipairs(target_names) do
		local item_name = recipes[name].main_product
		local item = item_prototype(item_name)
		if SERVICE_ITEMS[item_name] then
			removed[name] = "item " .. item_name .. " is a service item"
			service_items = service_items + 1
		elseif item and item.hidden == true then
			removed[name] = "item " .. item_name .. " is hidden"
			hidden_items = hidden_items + 1
		elseif recipes[item_name] and not available(item_name) then
			local has_available_maker = false
			for _, maker in ipairs(makers[item_name] or {}) do
				if available(maker) then
					has_available_maker = true
					break
				end
			end
			if not has_available_maker then
				removed[name] = "the recipe " .. item_name .. " is hidden or locked and no other recipe makes it"
				unavailable_targets = unavailable_targets + 1
			end
		end
	end

	for _, name in ipairs(target_names) do
		local reason = removed[name]
		if reason then
			recipes[name] = nil
			note("removed " .. name .. ": " .. reason)
		end
	end

	local removed_effects = 0
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects or {}
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect and effect.type == "unlock-recipe" and removed[effect.recipe] then
				table.remove(effects, index)
				removed_effects = removed_effects + 1
			end
		end
	end

	local duplicate_recipes, differing_groups = remove_duplicate_groups(recipes)
	note("removed " .. hidden_items .. " targets for hidden items and " .. unavailable_targets
		.. " targets with unavailable recipes and no other maker; removed " .. service_items .. " targets for service items"
		.. "; removed " .. duplicate_recipes .. " duplicate recipes in " .. differing_groups
		.. " differing groups; removed " .. removed_effects .. " technology effects")
end

return M
