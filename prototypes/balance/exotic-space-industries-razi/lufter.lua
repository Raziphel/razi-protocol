local lufter = {}

local function matches(recipe, fluid)
	return recipe and recipe.surface_conditions == nil and recipe.energy_required == 1
		and type(recipe.ingredients) == "table" and #recipe.ingredients == 0
		and type(recipe.results) == "table" and #recipe.results == 1
		and recipe.results[1].type == "fluid" and recipe.results[1].name == fluid
		and recipe.results[1].amount == 5
end

function lufter.data_final_fixes()
	local recipes = data.raw.recipe or {}
	local oxygen = recipes["ei-oxygen-gas"]
	if matches(oxygen, "kr-oxygen") then
		-- K2's oxygen condensation is limited by pressure (Krastorio2-spaced-out/prototypes/recipes/atmosphere-condensation.lua:14-19).
		oxygen.surface_conditions = {{property = "pressure", min = 900, max = 2000}}
		log("razi-protocol: ESI lufter oxygen requires 900-2000 hPa")
	end

	local nitrogen = recipes["ei-nitrogen-gas"]
	if matches(nitrogen, "nitrogen") then
		-- ESI's five-unit recipe is in exotic-space-industries-razi/prototypes/computer_age/lufter.lua:131-141. At 4 s it yields 1.25/s, below K2's 1.5/s.
		nitrogen.surface_conditions = {{property = "pressure", min = 300, max = 50000}}
		nitrogen.energy_required = 4
		log("razi-protocol: ESI lufter nitrogen requires 300-50000 hPa and takes 4 seconds")
	end
end

return lufter
