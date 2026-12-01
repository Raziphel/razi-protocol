-- Materials that two mods make under one name are one prototype in the loaded game
-- (prototypes/compatibility/Krastorio2-spaced-out/shared_fluids.lua, prototypes/compatibility/common/shared_items.lua).

-- Retired prototype -> the one that replaces it, and the mod of the retired one.
local fluids = {
	{old = "fu_hydrogen", new = "kr-hydrogen", mod = "248k-Redux"},
	{old = "fu_oxygen", new = "kr-oxygen", mod = "248k-Redux"},
}
local items = {
	{old = "el_ceramic", new = "ceramic", mod = "248k-Redux"},
	{old = "fi_crushed_stone", new = "stone-crushed", mod = "248k-Redux"},
	{old = "ske_graphite", new = "graphite", mod = "skewer_shattered_planet"},
}

-- Visible recipes that still take or make the prototype.
local function users(kind, name)
	local found = {}
	for recipe_name, recipe in pairs(prototypes.recipe) do
		if not recipe.hidden then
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
end
