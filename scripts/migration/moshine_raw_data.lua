local M = {}

local recipes = {
	"datacell-raw-data",
	"datacell-remove-raw-data",
}

function M.on_configuration_changed()
	if not (script and script.active_mods and script.active_mods["Moshine"]) then
		return
	end

	for _, force in pairs(game.forces) do
		local extractor = force.technologies["moshine-tech-data-extractor"]
		if extractor and extractor.researched then
			local effects = extractor.prototype and extractor.prototype.effects or {}
			local unlocks = {}
			for _, effect in pairs(effects) do
				if effect.type == "unlock-recipe" then
					unlocks[effect.recipe] = true
				end
			end
			for _, name in ipairs(recipes) do
				local recipe = force.recipes[name]
				if unlocks[name] and recipe and recipe.enabled == false then
					recipe.enabled = true
					log("razi-protocol: " .. name .. " is enabled again for " .. force.name
						.. ", moshine-tech-data-extractor is researched")
				end
			end
		end
	end
end

return M
