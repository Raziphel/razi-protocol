local stromatolite_unlock = {}

function stromatolite_unlock.data_final_fixes()
	local recipe = data.raw.recipe and data.raw.recipe["gold-stromatolite-seed-to-peat"]
	local technology = data.raw.technology and data.raw.technology["gold-fluid-handling"]
	if not recipe or not technology or recipe.enabled == false then
		return
	end

	for _, candidate in pairs(data.raw.technology or {}) do
		for _, effect in pairs(candidate.effects or {}) do
			if effect.type == "unlock-recipe" and effect.recipe == recipe.name then
				return
			end
		end
	end

	recipe.enabled = false
	log("razi-protocol: gold-stromatolite-seed-to-peat is disabled until gold-fluid-handling")
	technology.effects = technology.effects or {}
	technology.effects[#technology.effects + 1] = {type = "unlock-recipe", recipe = recipe.name}
	log("razi-protocol: gold-fluid-handling unlocks gold-stromatolite-seed-to-peat")
end

return stromatolite_unlock
