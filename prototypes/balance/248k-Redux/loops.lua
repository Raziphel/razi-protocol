local M = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- These returned fluids feed 248k's purification and acid recipes
-- (248k-Redux/prototypes/el_recipes.lua:241-259,1097-1245,1463-1490;
-- 248k-Redux/prototypes/fi_recipes.lua:952-966; 248k-Redux/prototypes/fu_burner_fluid_recipes.lua:56-67;
-- 248k-Redux/prototypes/fu_recipes.lua:1730-1738).
-- The lead-coolant returns are from 248k-Redux 2.1.53 prototypes/fu_recipes.lua:535-628,1303-1317,
-- 1378-1395,1470-1520,1580-1592; prototypes/gr_recipes.lua:828-866.
local products = {
	{ recipe = "el_purify_copper", name = "el_dirty_water", amount = 50 },
	{ recipe = "el_purify_iron", name = "el_dirty_water", amount = 50 },
	{ recipe = "el_purify_stone", name = "el_dirty_water", amount = 100 },
	{ recipe = "el_purify_stone_2", name = "el_dirty_water", amount = 100 },
	{ recipe = "el_purify_stone_acidic", name = "el_dirty_water", amount = 50 },
	{ recipe = "el_purify_uranium_acidic", name = "el_dirty_water", amount = 500 },
	{ recipe = "el_dirty_water_vent", name = "water", amount = 100 },
	{ recipe = "el_dirty_water_vent_2", name = "water", amount = 100 },
	{ recipe = "fu_burn_dirty_water", name = "water", amount = 100 },
	{ recipe = "fi_strong_acid", name = "el_acidic_water", amount = 50 },
	{ recipe = "el_usage_acidic_water", name = "water", amount = 50 },
	{ recipe = "el_usage_acidic_water", name = "sulfuric-acid", amount = 100 },
	{ recipe = "fu_energy_crystal", name = "fu_lead_fluid_hot", amount = 10 },
	{ recipe = "fu_laser_card", name = "fu_lead_fluid_hot", amount = 10 },
	{ recipe = "fu_plasma_card", name = "fu_lead_fluid_hot", amount = 10 },
	{ recipe = "fu_materials_magnet_card", name = "fu_lead_fluid_hot", amount = 10 },
	{ recipe = "gr_magnet", name = "fu_lead_fluid_hot", amount = 10 },
	{ recipe = "gr_plasma_cube", name = "fu_lead_fluid_hot", amount = 10 },
	{ recipe = "fu_materials_magnet", name = "fu_lead_fluid_hot", amount = 20 },
	{ recipe = "fu_exchanger_1", name = "fu_lead_fluid_cold", amount = 50 },
	{ recipe = "fu_exchanger_2", name = "fu_lead_fluid_cold", amount = 100 },
	{ recipe = "fu_exchanger_3", name = "fu_lead_fluid_cold", amount = 100 },
	{ recipe = "fu_exchanger_4", name = "fu_lead_fluid_cold", amount = 100 },
}

local capped_recipes = { "gr_kovarex", "gr_kovarex_2", "fu_heat_lead" }

local function note(message)
	if log then
		log("razi-protocol: 248k: " .. message)
	end
end

local function ignore_productivity(fix)
	local recipe = (data.raw.recipe or {})[fix.recipe]
	if not recipe then
		return
	end

	for _, product in ipairs(recipe.results or {}) do
		local name = product.name or product[1]
		local amount = product.amount or product[2]
		if name == fix.name and amount == fix.amount and product.ignored_by_productivity == nil then
			product.ignored_by_productivity = amount
			note(fix.recipe .. " " .. fix.name .. " ignored_by_productivity = " .. amount)
			return
		end
	end
end

local function merged_fluid_name(name)
	local mod_data = data.raw["mod-data"] and data.raw["mod-data"]["razi-merges"]
	local runtime_pairs = mod_data and mod_data.data and mod_data.data.runtime_pairs
	if type(runtime_pairs) ~= "table" then
		return name
	end
	for _, pair in ipairs(runtime_pairs) do
		if pair.kind == "fluids" and pair.from == name and not pair.holder then
			return pair.to
		end
	end
	return name
end

function M.data_final_fixes()
	if not (mods and mods["248k-Redux"]) then
		return
	end

	for _, fix in ipairs(products) do
		if fix.name == "fu_lead_fluid_cold" then
			ignore_productivity({recipe = fix.recipe, name = merged_fluid_name(fix.name), amount = fix.amount})
		else
			ignore_productivity(fix)
		end
	end

	for _, name in ipairs(capped_recipes) do
		local recipe = (data.raw.recipe or {})[name]
		if recipe and recipe.maximum_productivity == nil then
			recipe.maximum_productivity = 0
			note(name .. " maximum_productivity = 0")
		end
	end

	local crushed_coal = (data.raw.recipe or {}).fi_crushed_coal
	if crushed_coal and crushed_coal.allow_productivity == true and crushed_coal.maximum_productivity == nil then
		if recipe_matches.matches(crushed_coal, {{type = "item", name = "coal", amount = 1}},
			{{type = "item", name = "ei-crushed-coal", amount = 2}}) then
			-- One 6 MJ coal (Krastorio2/prototypes/updates/base/items.lua:41) makes two 2 MJ ESI coal
			-- (exotic-space-industries-razi/prototypes/quantum_age/quantum_prototypes.lua:298). +50% is energy parity;
			-- two 248k level-6 productivity modules provide +50% (248k-Redux/prototypes/fission/fi_modules.lua:165-178).
			-- The recipe shape is in 248k-Redux/prototypes/fi_recipes.lua:578-590.
			crushed_coal.maximum_productivity = 0.5
			note("fi_crushed_coal maximum_productivity = 0.5")
		elseif recipe_matches.matches(crushed_coal, {{type = "item", name = "coal", amount = 2}},
			{{type = "item", name = "crushed-coal", amount = 3}}) then
			-- Two coal contain 12 MJ and three crushed coal contain 9.6 MJ; above 25% productivity the recipe returns more fuel.
			-- 248k-Redux prototypes/fi_recipes.lua:578-590.
			crushed_coal.maximum_productivity = 0.25
			note("fi_crushed_coal maximum_productivity = 0.25")
		end
	end
end

function M.strict_data_final_fixes()
	-- 248k-Redux/prototypes/gr_recipes.lua:211-242 omits allow_quality, whose default enables quality on these loops.
	for _, name in ipairs({ "gr_kovarex", "gr_kovarex_2" }) do
		local recipe = (data.raw.recipe or {})[name]
		if recipe and recipe.allow_quality == nil then
			recipe.allow_quality = false
			note(name .. " disallows quality")
		end
	end
end

return M
