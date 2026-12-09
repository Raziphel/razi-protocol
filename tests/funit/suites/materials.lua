-- Materials that two mods make under one name are one prototype in the loaded game
-- (prototypes/compatibility/common/merges/definitions.lua, prototypes/compatibility/common/merges/init.lua).
local definitions = require("__razi-protocol__.prototypes.compatibility.common.merges.definitions")

-- Retired prototype -> the one that replaces it, and the mod of the retired one.
local fluids = {
	{old = "fu_hydrogen", new = "kr-hydrogen", mod = "248k-Redux"},
	{old = "fu_oxygen", new = "kr-oxygen", mod = "248k-Redux"},
	{old = "ei-hydrogen-gas", new = "kr-hydrogen", mod = "exotic-space-industries-razi"},
	{old = "ei-oxygen-gas", new = "kr-oxygen", mod = "exotic-space-industries-razi"},
	{old = "ei-nitrogen-gas", new = "nitrogen", mod = "exotic-space-industries-razi"},
	{old = "ei-ammonia-gas", new = "kr-ammonia", mod = "exotic-space-industries-razi"},
	{old = "ei-nitric-acid", new = "nitric-acid", mod = "exotic-space-industries-razi"},
	{old = "ei-uranium-hexafluorite", new = "uranium-hexafluoride", mod = "exotic-space-industries-razi"},
}
local items = {
	{old = "el_ceramic", new = "ceramic", mod = "248k-Redux"},
	{old = "fi_crushed_stone", new = "stone-crushed", mod = "248k-Redux"},
	{old = "ske_graphite", new = "graphite", mod = "skewer_shattered_planet"},
	{old = "graphit", new = "graphite", mod = "Nexus"},
	{old = "platin-ore", new = "platinum-ore", mod = "Nexus"},
	{old = "platin-plate", new = "platinum-plate", mod = "Nexus"},
	{old = "steel-gear-wheel", new = "kr-steel-gear-wheel", mod = "heavy_gun_turret"},
	{old = "ei-sand", new = "kr-sand", mod = "exotic-space-industries-razi"},
	{old = "ei-glass", new = "kr-glass", mod = "exotic-space-industries-razi"},
	{old = "ei-ceramic", new = "ceramic", mod = "exotic-space-industries-razi"},
}

-- Visible recipes that still take or make the prototype.
local function users(kind, name)
	local found = {}
	for recipe_name, recipe in pairs(prototypes.recipe) do
		if not recipe.hidden and recipe_name:sub(1, #"razi-convert-") ~= "razi-convert-" then
			for _, list in ipairs({recipe.ingredients, recipe.products}) do
				for _, entry in ipairs(list) do
					if entry.type == kind and entry.name == name then
						found[#found + 1] = recipe_name
					end
				end
			end
		end
	end
	table.sort(found)
	return found
end

return function(runner)
	for _, pair in ipairs(fluids) do
		if script.active_mods[pair.mod] then
			runner.test(pair.old .. " is " .. pair.new .. " in every visible recipe", function()
				runner.assert(prototypes.fluid[pair.old].hidden, pair.old .. " is visible")
				runner.assert(not prototypes.fluid[pair.new].hidden, pair.new .. " is hidden")
				local left = users("fluid", pair.old)
				runner.assert(#left == 0, pair.old .. " is still used by " .. table.concat(left, ", "))
			end)
		end
	end

	for _, pair in ipairs(items) do
		if script.active_mods[pair.mod] then
			runner.test(pair.old .. " is " .. pair.new .. " in every visible recipe", function()
				runner.assert(prototypes.item[pair.old].hidden, pair.old .. " is visible")
				runner.assert(not prototypes.item[pair.new].hidden, pair.new .. " is hidden")
				local left = users("item", pair.old)
				runner.assert(#left == 0, pair.old .. " is still used by " .. table.concat(left, ", "))
			end)
		end
	end

	runner.test("crushed coal pairs follow Crushing Industry's setting and loaded mods", function()
		local coal_setting = settings.startup["crushing-industry-coal"]
		runner.assert(coal_setting,
			"Crushing Industry is required for razi: startup setting crushing-industry-coal is missing")

		local crushing_industry_coal = coal_setting.value == true
		local has_esi = script.active_mods["exotic-space-industries-razi"] ~= nil
		local has_248k = script.active_mods["248k-Redux"] ~= nil
		local expected_targets = {}
		if crushing_industry_coal then
			if has_esi then expected_targets["ei-crushed-coal"] = "crushed-coal" end
			if has_248k then expected_targets.fi_crushed_coal = "crushed-coal" end
		elseif has_esi and has_248k then
			expected_targets.fi_crushed_coal = "ei-crushed-coal"
		end

		for _, source in ipairs({
			{ name = "ei-crushed-coal", mod = "exotic-space-industries-razi" },
			{ name = "fi_crushed_coal", mod = "248k-Redux" },
		}) do
			if script.active_mods[source.mod] then
				local prototype = prototypes.item[source.name]
				runner.assert(prototype, "no item " .. source.name .. " from " .. source.mod)
				local target_name = expected_targets[source.name]
				if target_name then
					runner.assert(prototype.hidden, source.name .. " is visible despite an active coal pair")
					local target = prototypes.item[target_name]
					runner.assert(target and not target.hidden, target_name .. " is missing or hidden")
					local left = users("item", source.name)
					runner.assert(#left == 0, source.name .. " is still used by " .. table.concat(left, ", "))
					local transition_name = "razi-convert-" .. source.name:gsub("_", "-")
					local transition = prototypes.recipe[transition_name]
					runner.assert(transition and not transition.hidden,
						"no visible conversion recipe " .. transition_name)
					if not transition then return end
					local player = game.players[1]
					local force = player and player.force
					runner.assert(force, "no player force for checking " .. transition_name)
					if not force then return end
					local recipes = force.recipes
					runner.assert(recipes, "the player's force has no recipe table")
					if not recipes then return end
					local force_transition = recipes[transition_name]
					runner.assert(force_transition and force_transition.enabled,
						transition_name .. " is not enabled for the player's force")
					if not force_transition then return end
					local ingredients = force_transition.ingredients
					runner.assert(#ingredients == 1 and ingredients[1].type == "item"
						and ingredients[1].name == source.name and ingredients[1].amount == 1,
						transition_name .. " does not take exactly one " .. source.name)
					local products = force_transition.products
					runner.assert(#products == 1 and products[1].type == "item"
						and products[1].name == target_name and products[1].amount == 1,
						transition_name .. " does not return exactly one " .. target_name)
					runner.assert(transition.maximum_productivity == 0,
						transition_name .. " has maximum productivity " .. tostring(transition.maximum_productivity))
				else
					runner.assert(not prototype.hidden,
						source.name .. " should remain visible because its pair is inactive for this setting and mod set")
				end
			end
		end
	end)

	runner.test("JSON merge targets exist without optional-mod checks", function()
		for _, pairs in ipairs({definitions.items, definitions.fluids}) do
			for _, pair in ipairs(pairs) do
				if pair.migration then
					local target = prototypes.item[pair.to] or prototypes.fluid[pair.to]
					runner.assert(target, pair.migration .. " targets missing prototype " .. pair.to)
				end
			end
		end
	end)

	runner.test("the heavy gun turret uses K2's steel gear", function()
		local recipe = prototypes.recipe["heavy-gun-turret"]
		runner.assert(recipe, "no heavy-gun-turret recipe")
		local found = false
		for _, ingredient in ipairs(recipe.ingredients) do
			if ingredient.name == "kr-steel-gear-wheel" then
				found = true
			end
		end
		runner.assert(found, "the heavy gun turret does not use kr-steel-gear-wheel")
		local retired = prototypes.recipe["steel-gear-wheel"]
		runner.assert(not retired or retired.hidden, "the duplicate steel gear recipe is visible")
	end)

	if script.active_mods.Nexus then
		runner.test("Nexus graphite and platinum recipes use the merged items", function()
			local graphit = prototypes.recipe.graphit
			runner.assert(graphit and not graphit.hidden, "the Nexus graphit recipe is missing or hidden")
			local graphite_products = graphit and graphit.products or {}
			runner.assert(#graphite_products == 1 and graphite_products[1].type == "item"
				and graphite_products[1].name == "graphite" and graphite_products[1].amount == 1,
				"the Nexus graphit recipe does not make one PlanetAthos graphite")

			local molten = prototypes.recipe["molten-platin"]
			runner.assert(molten and not molten.hidden, "the Nexus molten-platin recipe is missing or hidden")
			local molten_ingredients = molten and molten.ingredients or {}
			local molten_products = molten and molten.products or {}
			runner.assert(#molten_ingredients == 2 and molten_ingredients[1].type == "item"
				and molten_ingredients[1].name == "platinum-ore" and molten_ingredients[1].amount == 20
				and molten_ingredients[2].type == "item" and molten_ingredients[2].name == "calcite"
				and molten_ingredients[2].amount == 1,
				"molten-platin does not take 20 Corrundum platinum ore and one calcite")
			runner.assert(#molten_products == 1 and molten_products[1].type == "fluid"
				and molten_products[1].name == "molten-platin" and molten_products[1].amount == 50,
				"molten-platin does not make 50 molten platinum")

			local plate = prototypes.recipe["platin-plate"]
			runner.assert(plate and not plate.hidden, "the Nexus platin-plate recipe is missing or hidden")
			local plate_ingredients = plate and plate.ingredients or {}
			local plate_products = plate and plate.products or {}
			runner.assert(#plate_ingredients == 1 and plate_ingredients[1].type == "fluid"
				and plate_ingredients[1].name == "molten-platin" and plate_ingredients[1].amount == 10,
				"platin-plate does not take 10 molten platinum")
			runner.assert(#plate_products == 1 and plate_products[1].type == "item"
				and plate_products[1].name == "platinum-plate" and plate_products[1].amount == 1,
				"platin-plate does not make one Corrundum platinum plate")
		end)
	end

	if script.active_mods["exotic-space-industries-razi"] then
		runner.test("ESI's ammonia liquefaction recipe is removed", function()
			runner.assert(prototypes.recipe["ei-liquid-ammonia"] == nil,
				"ei-liquid-ammonia should not exist after the merge")
		end)

		runner.test("ESI uranium separation uses shared hexafluoride", function()
			local recipe = prototypes.recipe["ei-seperate-uranium"]
			runner.assert(recipe, "ei-seperate-uranium is missing")
			if not recipe then return end
			local ingredients = recipe.ingredients or {}
			runner.assert(#ingredients == 1 and ingredients[1].type == "fluid"
				and ingredients[1].name == "uranium-hexafluoride" and ingredients[1].amount == 10,
				"ei-seperate-uranium does not take 10 uranium-hexafluoride")
			runner.assert(recipe.maximum_productivity == 0.1,
				"ei-seperate-uranium has maximum_productivity " .. tostring(recipe.maximum_productivity))
			local products = recipe.products or {}
			runner.assert(#products == 2 and products[1].always_fresh == true and products[2].always_fresh == true,
				"ei-seperate-uranium isotope products should keep always_fresh")
		end)

		runner.test("ESI fills are disabled and its existing barrels still empty into shared fluids", function()
			local barrels = {}
			for _, pair in ipairs(fluids) do
				if pair.mod == "exotic-space-industries-razi" then
					local fill_name = pair.old .. "-barrel"
					local empty_name = "empty-" .. pair.old .. "-barrel"
					local fill = prototypes.recipe[fill_name]
					local empty = prototypes.recipe[empty_name]
					runner.assert(fill and fill.hidden and fill.enabled == false,
						fill_name .. " is visible or enabled")
					runner.assert(empty and not empty.hidden, empty_name .. " is hidden")
					local found = false
					for _, product in ipairs(empty.products or {}) do
						if product.type == "fluid" and product.name == pair.new then
							found = true
						end
					end
					runner.assert(found, empty_name .. " does not empty into " .. pair.new)
					for _, technology in pairs(prototypes.technology) do
						for _, effect in ipairs(technology.effects or {}) do
							runner.assert(not (effect.type == "unlock-recipe" and effect.recipe == fill_name),
								fill_name .. " still has a technology unlock")
						end
					end
					barrels[pair.old .. "-barrel"] = true
					barrels[pair.old .. "-titanium-barrel"] = true
				end
			end
			local suffix = "-fluid-recovery"
			for name, recipe in pairs(prototypes.recipe) do
				if name:sub(-#suffix) == suffix then
					for _, ingredient in ipairs(recipe.ingredients or {}) do
						runner.assert(not barrels[ingredient.name], name .. " still recovers a retired fluid")
					end
				end
			end
		end)

		runner.test("ESI's steam age ceramic remains available and stacks by 100", function()
			local recipe = prototypes.recipe["ei-ceramic-steam-assembler"]
			runner.assert(recipe and not recipe.hidden, "the steam assembler ceramic is gone")
			runner.assert(recipe.products[1].name == "ceramic", "the steam assembler makes " .. recipe.products[1].name)
			runner.assert(prototypes.item.ceramic.stack_size == 100,
				"ceramic stacks by " .. prototypes.item.ceramic.stack_size)
		end)

		runner.test("ESI glass research unlocks K2 glass", function()
			local technology = prototypes.technology["ei-glass"]
			runner.assert(technology, "no ei-glass technology")
			local found = false
			for _, effect in ipairs(technology.effects or {}) do
				if effect.type == "unlock-recipe" and effect.recipe == "kr-glass" then
					found = true
				end
			end
			runner.assert(found, "ei-glass does not unlock kr-glass")
		end)
	end

	if script.active_mods["248k-Redux"] then
		-- With K2 the electrolysis of 248k makes K2's gases (248k scripts/krastorio2/data-final-fixes.lua), so its output
		-- pipes have to let them out.
		runner.test("the output pipes of the 248k boiler and charger let out K2's hydrogen and oxygen", function()
			for _, name in ipairs({"fu_boiler", "el_charger"}) do
				local entity = prototypes.entity[name]
				runner.assert(entity, "no entity " .. name)
				local filters = {}
				for _, box in ipairs(entity.fluidbox_prototypes) do
					if box.filter then
						filters[box.filter.name] = true
					end
				end
				runner.assert(filters["kr-hydrogen"] and filters["kr-oxygen"], name .. " does not let out K2's gases")
				runner.assert(not filters.fu_hydrogen and not filters.fu_oxygen, name .. " still filters 248k's gases")
			end
		end)
	end

	runner.test("kr-glass has one recycling recipe and it returns kr-sand", function()
		local matching = {}
		for name, recipe in pairs(prototypes.recipe) do
			for _, category in ipairs(recipe.categories or {}) do
				if category == "recycling" then
					local ingredients = recipe.ingredients or {}
					if #ingredients == 1 and ingredients[1].type == "item"
						and ingredients[1].name == "kr-glass" and ingredients[1].amount == 1 then
						matching[#matching + 1] = {name = name, recipe = recipe}
					end
					break
				end
			end
		end
		table.sort(matching, function(a, b) return a.name < b.name end)
		runner.assert(#matching == 1, "kr-glass has recycling recipes: " .. table.concat((function()
			local names = {}
			for _, entry in ipairs(matching) do names[#names + 1] = entry.name end
			return names
		end)(), ", "))
		runner.assert(matching[1].name == "kr-glass-recycling", "The only kr-glass recycler is not K2's recipe")
		local products = matching[1].recipe.products or {}
		runner.assert(#products == 1, "kr-glass-recycling has " .. #products .. " products")
		local sand = products[1]
		runner.assert(sand.type == "item" and sand.name == "kr-sand" and sand.amount == 0
			and sand.extra_count_fraction == 0.5,
			"kr-glass-recycling must return only 0.5 kr-sand on average")
		local old_recycling = prototypes.recipe["glass-recycling"]
		runner.assert(not old_recycling or old_recycling.hidden,
			"glass-recycling remains visible alongside kr-glass-recycling")
	end)
end
