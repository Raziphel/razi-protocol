local bioluminescent_copies = {}

-- These are the only copied machine bases whose generated bioinfusion recipes stay available.
local KEEP = {
	["transport-belt"] = true,
	["fast-transport-belt"] = true,
	["express-transport-belt"] = true,
	["turbo-transport-belt"] = true,
	["cargo-wagon"] = true,
	["fluid-wagon"] = true,
	["locomotive"] = true,
	["constant-combinator"] = true,
	["arithmetic-combinator"] = true,
	["decider-combinator"] = true,
	["selector-combinator"] = true,
	["inserter"] = true,
	["fast-inserter"] = true,
	["long-handed-inserter"] = true,
	["bulk-inserter"] = true,
	["stack-inserter"] = true,
	["burner-mining-drill"] = true,
	["electric-mining-drill"] = true,
	["big-mining-drill"] = true,
	["pumpjack"] = true,
	["assembling-machine-1"] = true,
	["assembling-machine-2"] = true,
	["assembling-machine-3"] = true,
	["chemical-plant"] = true,
	["oil-refinery"] = true,
	["centrifuge"] = true,
	["electric-furnace"] = true,
	["foundry"] = true,
	["electromagnetic-plant"] = true,
	["cryogenic-plant"] = true,
	["biochamber"] = true,
	["agricultural-tower"] = true,
	["recycler"] = true,
	["roboport"] = true,
	["rocket-silo"] = true,
	["kr-superior-transport-belt"] = true,
	["kr-superior-inserter"] = true,
	["kr-superior-long-inserter"] = true,
	["kr-electric-mining-drill-mk2"] = true,
	["kr-quarry-drill"] = true,
	["kr-advanced-assembling-machine"] = true,
	["kr-advanced-chemical-plant"] = true,
	["kr-advanced-furnace"] = true,
	["kr-atmospheric-condenser"] = true,
	["kr-electrolysis-plant"] = true,
	["kr-filtration-plant"] = true,
	["kr-fuel-refinery"] = true,
	["kr-research-server"] = true,
	["kr-air-purifier"] = true,
	["kr-crusher"] = true,
	["kr-flare-stack"] = true,
	["kr-big-roboport"] = true,
	["kr-small-roboport"] = true,
}
local ITEM_TYPES = { "item", "item-with-entity-data" }
local BENEFICIAL_NUMBER_FIELDS = { "stack_size_bonus", "max_belt_stack_size" }

-- Tenebris Prime makes a bioluminescent copy of each machine (prototypes/bioluminescent.lua): no energy needed,
-- pressure exactly 3000, so it works on Tenebris only. The copies are made in its data stage and fall behind the
-- later changes of other mods. Tenebris repairs the two faults below itself in
-- prototypes/bioluminescent-final-fixes.lua, but that runs before the data-final-fixes of the mods that load after
-- it, so copies of machines changed there are still wrong. This pass runs after every other pass of this mod.
--
-- 1. A copy keeps the crafting categories its base had when it was copied. The bioluminescent chemical plant misses
--    vulcanization and the Muluna greenhouse, the advanced furnace metallurgy, the quantum computer and research
--    server the K2 tech cards (and keep the t2/t3 categories K2SO took away). Every copy takes the categories of its
--    base.
--
-- 2. A copy runs at the pressure of Tenebris even when its base is bound to another place: the K2 quantum computer
--    (pressure 800000, the Maraxsis trench), the K2 bio lab (1000), the greenhouse (1000..2525), the fungicultural
--    tower (gravity 8..9), the Moshine scanner (space). Their copies took those machines to Tenebris anyway. The
--    bioinfusion recipe of a copy whose base no surface condition lets onto Tenebris is hidden and loses its unlock, so
--    the copy can no longer be had. Recipes Tenebris wrote by hand for a copy stay: bio-agricultural-tower, the tower
--    that grows the plants of Tenebris, is meant to be. The item and the entity stay: deleting them would break the
--    recycling, crushing and crate recipes that name the item, and the game refuses a hidden item as the mining result
--    of an entity in an upgrade chain. A copy built before keeps working as it did.
--
-- 3. Tenebris also copies machines whose item another mod hides and stops making: K2SO's renames leave Flare Stack's
--    flare-stack, and the hidden kr-electric-mining-drill-mk3, kr-advanced-transport-belt and
--    planetaris-assembling-machine-4 have no recipe either. Their bioinfusion recipes ask for an item nothing makes,
--    so they are hidden and lose their unlock the same way.
--
-- 4. A copy keeps the fluid boxes and mirroring its base had when it was copied. K2 lets its machines mirror in
--    data-updates, Muluna the assembling machines 3 and 4 in data-final-fixes, where it also adds their data ports and
--    the fluid box of the rocket silo: the copies of those machines could not be mirrored, and the bioluminescent
--    rocket silo could not make the rocket parts that take a fluid. Every copy takes both from its base.
--
-- 5. Tenebris copies machines from every mod (Tenebris Prime/prototypes/bioluminescent.lua:127-137). Generated
--    bioinfusion recipes for bases in KEEP stay available; other copies keep their item and entity for existing saves
--    and recycling, but their recipe and Factoriopedia entries are hidden. Hand-written recipes stay as they are.
--
-- 6. A copy that no visible recipe makes also hides its item, so the ~480 copies leave the filter, signal and
--    logistic request pickers (and Renai Transportation's throwers of them follow, see
--    RenaiTransportation/thrower_hidden_base.lua). The game refuses a hidden item only as the item that builds the
--    target of a next_upgrade; mining into a hidden item is allowed. So such a copy loses its next_upgrade, and
--    nothing upgrades into it any more. Built copies keep working, and their items stay in chests and recipes.

local function property_value(tenebris, property)
	local own = tenebris.surface_properties and tenebris.surface_properties[property]
	if own ~= nil then
		return own
	end

	local prototype = data.raw["surface-property"] and data.raw["surface-property"][property]
	return prototype and prototype.default_value or 0
end

local function allowed_on_tenebris(tenebris, conditions)
	for _, condition in pairs(conditions or {}) do
		local value = property_value(tenebris, condition.property)
		if (condition.min and value < condition.min) or (condition.max and value > condition.max) then
			return false
		end
	end

	return true
end

local function same_list(left, right)
	if #left ~= #right then
		return false
	end
	for index, value in ipairs(left) do
		if right[index] ~= value then
			return false
		end
	end

	return true
end

-- Deep comparison of two prototype values (tables of tables, strings, numbers, booleans).
local function same_value(left, right)
	if type(left) ~= "table" or type(right) ~= "table" then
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

-- Item -> the recipes that make it, fluids aside. One pass over the recipes in place of one for each hidden
-- ingredient, about 50 ms each in a pack of 60k recipes.
local function item_makers()
	local makers = {}
	for name, recipe in pairs(data.raw.recipe) do
		for _, result in pairs(recipe.results or {}) do
			if result.name ~= nil and result.type ~= "fluid" then
				local list = makers[result.name]
				if not list then
					list = {}
					makers[result.name] = list
				end
				list[#list + 1] = name
			end
		end
	end
	return makers
end

-- A hidden item counts as obtainable only when a recipe that is not hidden makes it. Whether a maker is hidden is
-- read now: the repairs below hide recipes.
local function made_by_a_recipe(item_name, makers)
	for _, name in ipairs(makers[item_name] or {}) do
		if not data.raw.recipe[name].hidden then
			return true
		end
	end

	return false
end

-- The first ingredient item of the recipe that is hidden and that no visible recipe makes, or nil.
-- get_makers gives the index of item_makers.
local function unobtainable_ingredient(recipe, get_makers)
	for _, ingredient in pairs(recipe.ingredients or {}) do
		if ingredient.type ~= "fluid" then
			local item = data.raw.item and data.raw.item[ingredient.name]
			if item and item.hidden and not made_by_a_recipe(ingredient.name, get_makers()) then
				return ingredient.name
			end
		end
	end

	return nil
end

local function sync_beneficial_fields(type_name, name, copy, base, base_name)
	-- Tenebris copies in data stage, before K2 adds the superior inserter stack fields and train equipment grids.
	-- K2 spaced out 2.0.19 prototypes/updates/base/entities.lua:118-123 adds the inserter fields.
	for _, property in ipairs(BENEFICIAL_NUMBER_FIELDS) do
		local base_value = base[property]
		if type(base_value) == "number" and (copy[property] == nil or copy[property] < base_value) then
			copy[property] = base_value
			log("razi-protocol: " .. type_name .. "/" .. name .. " takes " .. property .. " from " .. base_name)
		end
	end

	if base.equipment_grid ~= nil and copy.equipment_grid == nil then
		copy.equipment_grid = type(base.equipment_grid) == "table" and table.deepcopy(base.equipment_grid)
			or base.equipment_grid
		log("razi-protocol: " .. type_name .. "/" .. name .. " takes equipment_grid from " .. base_name)
	end
end

function bioluminescent_copies.data_final_fixes()
	local tenebris = data.raw.planet and data.raw.planet.tenebris
	if not tenebris then
		return
	end

	local hidden_recipes = {}
	-- Made when the first hidden ingredient needs it. The loop below hides recipes and changes no result, and no
	-- recipe comes or goes, so the index holds for the whole loop.
	local makers
	local function get_makers()
		makers = makers or item_makers()
		return makers
	end

	for type_name, entries in pairs(data.raw) do
		for name, copy in pairs(entries) do
			local base_name = type(copy) == "table" and copy.bioluminescent and name:match("^bioluminescent%-(.+)$")
			local base = base_name and entries[base_name]

			if base then
				if base.crafting_categories and copy.crafting_categories
					and not same_list(copy.crafting_categories, base.crafting_categories) then
					copy.crafting_categories = table.deepcopy(base.crafting_categories)
					log("razi-protocol: " .. type_name .. "/" .. name .. " takes the crafting categories of " .. base_name)
				end

				if not same_value(copy.fluid_boxes, base.fluid_boxes) then
					copy.fluid_boxes = table.deepcopy(base.fluid_boxes)
					log("razi-protocol: " .. type_name .. "/" .. name .. " takes the fluid boxes of " .. base_name)
				end

				if (copy.use_mirroring == true) ~= (base.use_mirroring == true) then
					copy.use_mirroring = base.use_mirroring
					log("razi-protocol: " .. type_name .. "/" .. name .. " mirrors like " .. base_name .. ": "
						.. tostring(base.use_mirroring == true))
				end

				-- Only the bioinfusion recipe, which has the name of the copy: a recipe Tenebris wrote by hand for a copy
				-- (bio-agricultural-tower, the tower that grows the plants of Tenebris) is meant to be.
				local recipe = data.raw.recipe and data.raw.recipe[name]
				local bioinfusion = false
				for _, category in pairs(recipe and recipe.categories or {}) do
					bioinfusion = bioinfusion or category == "bioinfusion"
				end
				if bioinfusion and not recipe.hidden and not allowed_on_tenebris(tenebris, base.surface_conditions) then
					recipe.hidden = true
					recipe.enabled = false
					hidden_recipes[name] = true
					log("razi-protocol: " .. type_name .. "/" .. name .. " can no longer be made: its base cannot work on Tenebris")
				end
				local missing = bioinfusion and not recipe.hidden and unobtainable_ingredient(recipe, get_makers)
				if missing then
					recipe.hidden = true
					recipe.enabled = false
					hidden_recipes[name] = true
					log("razi-protocol: " .. type_name .. "/" .. name .. " can no longer be made: its ingredient " .. missing
						.. " is hidden and no recipe makes it")
				end
				if KEEP[base_name] and bioinfusion and recipe and not recipe.hidden then
					sync_beneficial_fields(type_name, name, copy, base, base_name)
				end
			end
		end
	end

	local kept_recipes = 0
	local hidden_copy_recipes = 0
	local selection_changed = false
	for type_name, entries in pairs(data.raw) do
		for name, copy in pairs(entries) do
			local base_name = type(copy) == "table" and copy.bioluminescent
				and name:match("^bioluminescent%-(.+)$")
			if base_name then
				local recipe = data.raw.recipe and data.raw.recipe[name]
				local bioinfusion = false
				for _, category in pairs(recipe and recipe.categories or {}) do
					bioinfusion = bioinfusion or category == "bioinfusion"
				end

				if KEEP[base_name] then
					if bioinfusion then
						kept_recipes = kept_recipes + 1
					end
				else
					local changed = false
					if bioinfusion then
						hidden_copy_recipes = hidden_copy_recipes + 1
						hidden_recipes[name] = true
						if recipe.hidden ~= true or recipe.enabled ~= false then
							recipe.hidden = true
							recipe.enabled = false
							changed = true
						end
					end

					if copy.hidden_in_factoriopedia ~= true then
						copy.hidden_in_factoriopedia = true
						changed = true
					end
					for _, item_type in ipairs(ITEM_TYPES) do
						local item = data.raw[item_type] and data.raw[item_type][name]
						if item and item.place_result == name and item.hidden_in_factoriopedia ~= true then
							item.hidden_in_factoriopedia = true
							changed = true
						end
					end

					if changed then
						selection_changed = true
						log("razi-protocol: " .. type_name .. "/" .. name .. " is hidden because its base is not in KEEP")
					end
				end
			end
		end
	end

	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects or {}
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect and effect.type == "unlock-recipe" and hidden_recipes[effect.recipe] then
				table.remove(effects, index)
			end
		end
	end

	-- Copies outside KEEP and copies that cannot be made on Tenebris lose their recipes, but visible copies can still
	-- lead to them in the upgrade planner.
	for type_name, entries in pairs(data.raw) do
		for name, copy in pairs(entries) do
			if type(copy) == "table" and copy.bioluminescent and not hidden_recipes[name]
				and copy.next_upgrade and hidden_recipes[copy.next_upgrade] then
				local old_upgrade = copy.next_upgrade
				local next_upgrade = old_upgrade
				local visited = {[name] = true}

				while next_upgrade do
					if visited[next_upgrade] then
						next_upgrade = nil
						break
					end
					visited[next_upgrade] = true

					if not hidden_recipes[next_upgrade] then
						break
					end

					local hidden_copy = entries[next_upgrade]
					next_upgrade = hidden_copy and hidden_copy.next_upgrade or nil
				end

				copy.next_upgrade = next_upgrade
				log("razi-protocol: " .. type_name .. "/" .. name .. " upgrades to " .. (next_upgrade or "nothing")
					.. " instead of " .. old_upgrade)
			end
		end
	end

	if selection_changed then
		log("razi-protocol: bioluminescent copy recipes: " .. kept_recipes .. " kept, " .. hidden_copy_recipes .. " hidden")
	end

	bioluminescent_copies.hide_unmade_items()
end

-- Items that a visible recipe makes, recycling included: recycling gives back what the player already had. A visible
-- recipe with the name of the item counts too.
local function items_made_by_visible_recipes()
	local made = {}
	for recipe_name, recipe in pairs(data.raw.recipe or {}) do
		if not recipe.hidden then
			made[recipe_name] = true
			for _, result in pairs(recipe.results or {}) do
				if result.type ~= "fluid" and result.name then
					made[result.name] = true
				end
			end
		end
	end
	return made
end

-- Point 6: the item of a copy that no visible recipe makes is hidden; the copy and everything that upgraded into it
-- lose that next_upgrade, which the game would refuse.
function bioluminescent_copies.hide_unmade_items()
	local made = items_made_by_visible_recipes()
	local hidden_items = {}
	local count = 0

	-- hide the placing item of every copy that cannot be made
	for _, entries in pairs(data.raw) do
		for name, copy in pairs(entries) do
			if type(copy) == "table" and copy.bioluminescent and name:match("^bioluminescent%-") and not made[name] then
				for _, item_type in ipairs(ITEM_TYPES) do
					local item = data.raw[item_type] and data.raw[item_type][name]
					if item and item.place_result == name and item.hidden ~= true then
						item.hidden = true
						item.hidden_in_factoriopedia = true
						hidden_items[name] = true
						count = count + 1
					end
				end
			end
		end
	end
	if count == 0 then
		return
	end

	-- the game needs a visible item for every next_upgrade target, and a hidden copy should not be an upgrade either
	local cleared = 0
	for type_name, entries in pairs(data.raw) do
		for name, prototype in pairs(entries) do
			if type(prototype) == "table" and prototype.next_upgrade
				and (hidden_items[prototype.next_upgrade] or hidden_items[name]) then
				log("razi-protocol: " .. type_name .. "/" .. name .. " no longer upgrades to " .. prototype.next_upgrade)
				prototype.next_upgrade = nil
				cleared = cleared + 1
			end
		end
	end
	log("razi-protocol: " .. count .. " items of bioluminescent copies that nothing makes are hidden, "
		.. cleared .. " upgrades removed")
end

return bioluminescent_copies
