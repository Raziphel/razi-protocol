-- razi pins aai-loaders-mode to "expensive" (prototypes/compatibility/common/pinned_foreign_settings.lua), and then
-- IridescentIndustry 1.1.10 builds its loader from unlubricated_recipe: five to ten times the normal cost, which the
-- author charges for a loader that needs no power (IridescentIndustry/prototypes/logistics-5.lua:318-341). The kept AAI
-- loaders take Krastorio 2 power here (prototypes/compatibility/aai-loaders/planet_tiers.lua), so the loader gets back the
-- normal recipe of the author. Only the exact expensive recipe is changed. The recycler built
-- aai-iridescent-loader-recycling from the expensive recipe, which would return more mythril than the normal one costs:
-- its results are rebuilt with the recycler's own generator, as prototypes/fixes/common/recycling_sources.lua does.
local M = {}

local expensive = {
	["s6x-iridescent-transport-belt"] = 1,
	["mythril-plate"] = 300,
	["prismite-crystal"] = 50,
	["liquid-prism-r"] = 200,
	["liquid-prism-g"] = 200,
	["liquid-prism-b"] = 200,
}

local normal = {
	{ type = "item", name = "s6x-iridescent-transport-belt", amount = 1 },
	{ type = "item", name = "mythril-plate", amount = 60 },
	{ type = "item", name = "prismite-crystal", amount = 5 },
	{ type = "fluid", name = "liquid-prism-r", amount = 20 },
	{ type = "fluid", name = "liquid-prism-g", amount = 20 },
	{ type = "fluid", name = "liquid-prism-b", amount = 20 },
}

local function is_expensive(recipe)
	local ingredients = recipe.ingredients or {}
	local count = 0
	for _, ingredient in ipairs(ingredients) do
		if expensive[ingredient.name] ~= ingredient.amount then
			return false
		end
		count = count + 1
	end
	return count == 6 and recipe.energy_required == 10
end

-- Rebuilds the results of <name>-recycling from the recipe; the generator overwrites the recycling recipe and appends
-- an unlock to the recycling technology, both put back here.
local function rebuild_recycling(recipe)
	local recipes = data.raw.recipe
	local recycling_name = recipe.name .. "-recycling"
	local current = recipes[recycling_name]
	if not current then
		return
	end
	local technology = data.raw.technology and data.raw.technology.recycling
	local effects = technology and technology.effects
	local effect_count = effects and #effects or 0

	require("__recycler__.recycling").generate_recycling_recipe(recipe)
	local generated = recipes[recycling_name]
	recipes[recycling_name] = current
	if effects then
		for index = #effects, effect_count + 1, -1 do
			effects[index] = nil
		end
	end

	if generated and generated ~= current then
		current.results = generated.results
		current.energy_required = generated.energy_required
		log("razi-protocol: IridescentIndustry: " .. recycling_name .. " rebuilt from the normal recipe")
	end
end

function M.data_final_fixes()
	if not (mods and mods["IridescentIndustry"] and mods["aai-loaders"]) then
		return
	end
	local loader = data.raw["loader-1x1"] and data.raw["loader-1x1"]["aai-iridescent-loader"]
	local recipe = data.raw.recipe and data.raw.recipe["aai-iridescent-loader"]
	-- A loader without an energy source consumes no power, so it must keep its expensive recipe.
	if not (loader and recipe) or loader.hidden or not loader.energy_source or loader.energy_source.type == "void" then
		return
	end
	if not is_expensive(recipe) then
		log("razi-protocol: IridescentIndustry: aai-iridescent-loader recipe is not the expensive one, left as is")
		return
	end

	recipe.ingredients = table.deepcopy(normal)
	recipe.energy_required = 2
	log("razi-protocol: IridescentIndustry: aai-iridescent-loader takes the normal recipe, it uses power")
	rebuild_recycling(recipe)
end

return M
