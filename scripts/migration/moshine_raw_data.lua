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
			for _, name in ipairs(recipes) do
				local recipe = force.recipes[name]
				if recipe and recipe.enabled == false then
					recipe.enabled = true
					log("razi-protocol: " .. name .. " is enabled again for " .. force.name
						.. ", moshine-tech-data-extractor is researched")
				end
			end
		end
	end
end

return M
