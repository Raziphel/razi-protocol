-- One fluid per substance. Some mods add separate prototypes for the same substance, so their fluids do not mix and
-- separate production chains can leave duplicate materials. This pass rewrites fluid references and hides retired
-- fluids. A save keeps old fluids in its pipes through JSON migrations.
--
-- If nothing else makes a retired fluid, its generated service recipes and barrels are hidden too: flaring, outlets,
-- voiding, burning, filling, emptying, crushing and recycling.
local fluids = {}
local k2so_materials = require("prototypes.compatibility.Krastorio2-spaced-out.k2so_materials")

-- The per-fluid recipes other mods generate, "%s" is the fluid.
local service_recipes = {
	"%s-flaring",
	"%s-outlet",
	"maraxsis-fluid-void-%s",
	"kr-burn-%s",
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

local function rename_entries(entries, renamed)
	local changed = false
	for _, entry in pairs(entries or {}) do
		if entry.type == "fluid" and renamed[entry.name] then
			entry.name = renamed[entry.name]
			changed = true
		end
	end
	return changed
end

local function rename_fluid_box(box, renamed)
	if type(box) == "table" and box.filter and renamed[box.filter] then
		box.filter = renamed[box.filter]
		return true
	end
	return false
end

-- Every place a prototype names a fluid that the game reads in this set of mods.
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

	for _, turret in pairs(data.raw["fluid-turret"] or {}) do
		local attack = turret.attack_parameters
		for _, ammo in pairs(attack and attack.fluids or {}) do
			if renamed[ammo.type] then
				ammo.type = renamed[ammo.type]
				others = others + 1
			end
		end
	end

	for _, prototypes in pairs(data.raw) do
		for _, prototype in pairs(prototypes) do
			if type(prototype) == "table" then
				for _, key in ipairs({"fluid_box", "input_fluid_box", "output_fluid_box"}) do
					if rename_fluid_box(prototype[key], renamed) then
						others = others + 1
					end
				end
				for _, box in pairs(type(prototype.fluid_boxes) == "table" and prototype.fluid_boxes or {}) do
					if rename_fluid_box(box, renamed) then
						others = others + 1
					end
				end
				if type(prototype.energy_source) == "table" and rename_fluid_box(prototype.energy_source.fluid_box, renamed) then
					others = others + 1
				end
			end
		end
	end

	for _, tile in pairs(data.raw.tile or {}) do
		if tile.fluid and renamed[tile.fluid] then
			tile.fluid = renamed[tile.fluid]
			others = others + 1
		end
	end

	for _, resource in pairs(data.raw.resource or {}) do
		local minable = resource.minable
		if minable then
			if minable.required_fluid and renamed[minable.required_fluid] then
				minable.required_fluid = renamed[minable.required_fluid]
				others = others + 1
			end
			if rename_entries(minable.results, renamed) then
				others = others + 1
			end
		end
	end

	for _, technology in pairs(data.raw.technology or {}) do
		local trigger = technology.research_trigger
		if trigger and trigger.fluid and renamed[trigger.fluid] then
			trigger.fluid = renamed[trigger.fluid]
			others = others + 1
		end
	end

	return recipes, others
end

-- Items named after the fluid that are made of it: hydrogen-chloride-barrel, hydrogen-chloride-titanium-barrel.
local function barrel_items(fluid)
	local items = {}
	for name in pairs(data.raw.item or {}) do
		if name == fluid .. "-barrel" or name == fluid .. "-titanium-barrel" then
			items[name] = true
		end
	end
	return items
end

-- Barrel recipes and fluid makers are indexed together before and after fluid renaming. The caller chooses
-- the names that matter, so an empty index does not scan all recipes.
local function recipe_indexes(barrels, fluid_names)
	local barrel_recipes, fluid_makers = {}, {}
	if not next(barrels) and not next(fluid_names) then
		return {barrels = barrel_recipes, fluids = fluid_makers}
	end

	local function append(index, key, recipe_name)
		local recipes = index[key]
		if not recipes then
			recipes = {}
			index[key] = recipes
		end
		recipes[#recipes + 1] = recipe_name
	end

	for name, recipe in pairs(data.raw.recipe or {}) do
		local seen_barrels, seen_fluids = {}, {}
		for _, ingredient in pairs(recipe.ingredients or {}) do
			local item = ingredient.name
			if barrels[item] then
				seen_barrels[item] = true
			end
		end
		for _, result in pairs(recipe.results or {}) do
			local item = result.name
			if barrels[item] then
				seen_barrels[item] = true
			end
			if result.type == "fluid" and fluid_names[item] then
				seen_fluids[item] = true
			end
		end
		for item in pairs(seen_barrels) do
			append(barrel_recipes, item, name)
		end
		for fluid in pairs(seen_fluids) do
			append(fluid_makers, fluid, name)
		end
	end
	return {barrels = barrel_recipes, fluids = fluid_makers}
end

-- The recipes that only exist for the retired fluid: the per-fluid service recipes and every recipe with its
-- barrels as an ingredient or a result.
local function retired_recipes(fluid, barrels, barrel_recipes)
	local recipes = {}
	for _, pattern in ipairs(service_recipes) do
		local name = string.format(pattern, fluid)
		if data.raw.recipe and data.raw.recipe[name] then
			recipes[name] = true
		end
	end
	if next(barrels) then
		for barrel in pairs(barrels) do
			for _, name in ipairs(barrel_recipes[barrel] or {}) do
				recipes[name] = true
			end
		end
	end
	return recipes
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

-- Nothing but the retired recipes makes the fluid, so nothing else needs them.
local function made_elsewhere(fluid, retired, fluid_makers)
	for _, name in ipairs(fluid_makers[fluid] or {}) do
		local recipe = data.raw.recipe[name]
		-- Earlier retirements can hide a recipe that was indexed as a producer.
		if recipe and not retired[name] and visible(recipe) then
			return name
		end
	end
	return nil
end

local function retire(fluid, barrels, indexes)
	local recipes = retired_recipes(fluid, barrels, indexes.barrels)
	local maker = made_elsewhere(fluid, recipes, indexes.fluids)
	if maker then
		log("razi-protocol: " .. fluid .. " is still made by " .. maker .. ", its flaring, voiding and barrels stay")
		return
	end
	local hidden = 0
	for name in pairs(recipes) do
		if hide(data.raw.recipe[name]) then
			hidden = hidden + 1
		end
	end
	for name in pairs(barrels) do
		if hide(data.raw.item[name]) then
			hidden = hidden + 1
		end
	end
	local unlocks = remove_unlocks(recipes)
	if hidden > 0 or unlocks > 0 then
		log("razi-protocol: retired fluid " .. fluid .. ": hid " .. hidden .. " recipes and barrels, removed " .. unlocks
			.. " unlocks")
	end
end

function fluids.data_final_fixes(list)
	local fluid_prototypes = data.raw.fluid or {}
	local renamed = {}
	for _, pair in ipairs(list) do
		if visible(fluid_prototypes[pair.from]) and visible(fluid_prototypes[pair.to]) then
			renamed[pair.from] = pair.to
		end
	end

	-- The retired fluid's own barrel and service recipes are hidden below, not renamed: renamed, they would be
	-- second barrels and flare recipes of the K2 fluid.
	local barrels_by_fluid, barrels_to_skip = {}, {}
	for old in pairs(renamed) do
		local barrels = barrel_items(old)
		barrels_by_fluid[old] = barrels
		for barrel in pairs(barrels) do
			barrels_to_skip[barrel] = true
		end
	end
	-- This pre-rename index must include barrel items in results too, including fill recipes that only return a barrel.
	local rename_indexes = recipe_indexes(barrels_to_skip, {})
	local skipped = {}
	for old in pairs(renamed) do
		for name in pairs(retired_recipes(old, barrels_by_fluid[old], rename_indexes.barrels)) do
			skipped[name] = true
		end
	end

	if next(renamed) then
		local recipes, others = rename_everywhere(renamed, skipped)
		for old, new in pairs(renamed) do
			hide(fluid_prototypes[old])
			log("razi-protocol: " .. old .. " is " .. new .. " now: " .. recipes .. " recipes and " .. others
				.. " other prototypes changed")
		end
	end

	if not mods["Krastorio2-spaced-out"] then
		return
	end
	local retired = {}
	for old in pairs(renamed) do
		retired[#retired + 1] = old
	end
	for _, material in ipairs(k2so_materials.retired(fluid_prototypes)) do
		retired[#retired + 1] = material
	end
	table.sort(retired)
	local retired_fluids, retired_barrels = {}, {}
	for _, fluid in ipairs(retired) do
		retired_fluids[fluid] = true
		local barrels = barrel_items(fluid)
		barrels_by_fluid[fluid] = barrels
		for barrel in pairs(barrels) do
			retired_barrels[barrel] = true
		end
	end
	-- Build this index after rename_everywhere; recipe visibility is checked live as retire hides earlier fluids.
	local retire_indexes = recipe_indexes(retired_barrels, retired_fluids)
	for _, fluid in ipairs(retired) do
		retire(fluid, barrels_by_fluid[fluid], retire_indexes)
	end
end

return fluids
