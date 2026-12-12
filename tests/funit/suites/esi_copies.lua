-- The ESI fork drops its empty Fluid tank research.
-- Razi hides the ESI burner assembler next to AAI Industry (prototypes/compatibility/common/redundant_progression.lua).
-- Every test needs the fork loaded.

return function(runner)
	if script.active_mods["exotic-space-industries-razi"] then
		runner.test("the empty Fluid tank research is gone", function()
			runner.assert(prototypes.technology["ei-tank"] == nil,
				"ei-tank technology should not exist")

			local electricity_age = prototypes.technology["ei-electricity-age"]
			runner.assert(electricity_age, "ei-electricity-age is missing")
			for _, name in ipairs({"ei-electricity-age", "ei-steam-advanced-train"}) do
				local technology = prototypes.technology[name]
				if technology then
					local prerequisites = technology.prerequisites or {}
					runner.assert(prerequisites["fluid-handling"] ~= nil,
						name .. " does not require fluid-handling")
					runner.assert(prerequisites["ei-tank"] == nil,
						name .. " still requires ei-tank")
				end
			end
		end)

		if prototypes.recipe["burner-assembling-machine"]
			and settings.startup["razi-hide-redundant-assembler-tiers"].value then
			runner.test("razi hides the ESI burner assembler next to AAI Industry", function()
				local recipe = prototypes.recipe["ei-burner-assembler"]
				runner.assert(recipe and recipe.hidden,
					"ei-burner-assembler recipe is missing or visible")
				local item = prototypes.item["ei-burner-assembler"]
				runner.assert(item and item.hidden,
					"ei-burner-assembler item is missing or visible")
				local entity = prototypes.entity["ei-burner-assembler"]
				runner.assert(entity and entity.next_upgrade == nil,
					"ei-burner-assembler entity still has a next upgrade")

				local technology = prototypes.technology["ei-burner-assembler"]
				runner.assert(technology, "ei-burner-assembler technology is missing")
				if not technology then return end

				local unlocks = {}
				for _, effect in pairs(technology.effects or {}) do
					if effect.type == "unlock-recipe" then
						unlocks[effect.recipe] = true
					end
				end
				runner.assert(not unlocks["ei-burner-assembler"],
					"ei-burner-assembler technology still unlocks its recipe")
				runner.assert(unlocks["ei-burner-quarry"],
					"ei-burner-assembler technology does not unlock ei-burner-quarry")

				local visible_recipes = {}
				for name, candidate in pairs(prototypes.recipe) do
					if not candidate.hidden then
						for _, product in pairs(candidate.products or {}) do
							if product.type == "item" and product.name == "ei-burner-assembler" then
								visible_recipes[#visible_recipes + 1] = name
								break
							end
						end
					end
				end
				table.sort(visible_recipes)
				runner.assert(#visible_recipes == 0,
					"visible recipes make ei-burner-assembler: " .. table.concat(visible_recipes, ", "))
			end)
		end
	end
end
